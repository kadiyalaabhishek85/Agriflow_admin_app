import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../../features/auth/domain/entities/auth_exception.dart';
import '../../features/auth/domain/entities/auth_session.dart';
import '../../features/auth/data/datasources/auth_local_data_source.dart';

/// Centralized authenticated HTTP client wrapper for AgriFlow Admin & Manager mobile app.
///
/// Implements:
/// 1. Access-token freshness and automatic 401 interception:
///    - Refreshes JWTs within 30 seconds of expiry before sending a request.
///    - When a request receives 401, attempts a silent token refresh via `POST /api/v1/auth/refresh`.
///    - Mutex/lock ensures only one refresh request runs even if multiple calls fail with 401 concurrently.
///    - On successful refresh: updates stored tokens in `AuthLocalDataSource` and retries original request exactly once.
///    - On refresh failure (or 401 on refresh): clears local storage, triggers `onSessionExpired` callback, and throws `AuthException`.
/// 2. Request deduplication/lock preventing infinite refresh loops.
/// 3. Centralized header management with automatic Bearer token injection.
class ApiClient {
  static const String defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://agriflow-backend-760e.onrender.com',
  );
  static const String apiPrefix = '/api/v1';

  /// Ensures [raw] has no trailing slash or duplicate `/api/v1` suffix so
  /// `/api/v1` appears exactly once in every API request.
  static String normalizeBaseUrl(String raw) {
    var trimmed = raw.trim();
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    if (trimmed.toLowerCase().endsWith(apiPrefix)) {
      trimmed = trimmed.substring(0, trimmed.length - apiPrefix.length);
      while (trimmed.endsWith('/')) {
        trimmed = trimmed.substring(0, trimmed.length - 1);
      }
    }
    return trimmed;
  }

  final String baseUrl;
  final http.Client _httpClient;
  final AuthLocalDataSource localDataSource;
  final void Function()? onSessionExpired;
  final void Function(AuthSession session)? onSessionUpdated;

  // Mutex lock for token refreshing
  Completer<String?>? _refreshCompleter;
  DateTime? _lastRefreshNetworkErrorAt;
  static const Duration _refreshNetworkCooldown = Duration(seconds: 15);

  ApiClient({
    String? baseUrl,
    http.Client? httpClient,
    required this.localDataSource,
    this.onSessionExpired,
    this.onSessionUpdated,
  }) : baseUrl = normalizeBaseUrl(baseUrl ?? defaultBaseUrl),
       _httpClient = httpClient ?? http.Client();

  Uri buildUri(String path, [Map<String, dynamic>? queryParams]) {
    var normalizedPath = path.startsWith('/') ? path : '/$path';
    if (normalizedPath == apiPrefix) {
      normalizedPath = '';
    } else if (normalizedPath.startsWith('$apiPrefix/')) {
      normalizedPath = normalizedPath.substring(apiPrefix.length);
    }
    final base = Uri.parse('$baseUrl$apiPrefix$normalizedPath');
    if (queryParams != null && queryParams.isNotEmpty) {
      final sanitized = <String, dynamic>{};
      queryParams.forEach((key, value) {
        if (value != null && value.toString().isNotEmpty) {
          sanitized[key] = value.toString();
        }
      });
      return base.replace(queryParameters: sanitized);
    }
    return base;
  }

  Uri _resolveUri(dynamic url) {
    if (url is Uri) return url;
    if (url is String) {
      if (url.startsWith('http://') || url.startsWith('https://')) {
        return Uri.parse(url);
      }
      return buildUri(url);
    }
    throw ArgumentError('url must be Uri or String');
  }

  /// Executes an HTTP GET request with automatic Bearer token injection,
  /// one safe transient retry for reads, and 401 refresh handling.
  Future<http.Response> get(
    dynamic url, {
    Map<String, String>? headers,
    Duration timeout = const Duration(seconds: 45),
  }) async {
    final uri = _resolveUri(url);
    return _sendWithRetry(
      () async => _httpClient.get(uri, headers: await _buildHeaders(headers)),
      timeout: timeout,
      allowTransientRetry: true,
    );
  }

  /// Executes an HTTP POST request with automatic Bearer token injection and 401 refresh handling.
  Future<http.Response> post(
    dynamic url, {
    Map<String, String>? headers,
    Object? body,
    Duration timeout = const Duration(seconds: 45),
  }) async {
    final uri = _resolveUri(url);
    return _sendWithRetry(
      () async => _httpClient.post(
        uri,
        headers: await _buildHeaders(headers),
        body: body,
      ),
      timeout: timeout,
      allowTransientRetry: false,
    );
  }

  /// Executes an HTTP PATCH request with automatic Bearer token injection and 401 refresh handling.
  Future<http.Response> patch(
    dynamic url, {
    Map<String, String>? headers,
    Object? body,
    Duration timeout = const Duration(seconds: 45),
  }) async {
    final uri = _resolveUri(url);
    return _sendWithRetry(
      () async => _httpClient.patch(
        uri,
        headers: await _buildHeaders(headers),
        body: body,
      ),
      timeout: timeout,
      allowTransientRetry: false,
    );
  }

  /// Executes an HTTP DELETE request with automatic Bearer token injection and 401 refresh handling.
  Future<http.Response> delete(
    dynamic url, {
    Map<String, String>? headers,
    Object? body,
    Duration timeout = const Duration(seconds: 45),
  }) async {
    final uri = _resolveUri(url);
    return _sendWithRetry(
      () async => _httpClient.delete(
        uri,
        headers: await _buildHeaders(headers),
        body: body,
      ),
      timeout: timeout,
      allowTransientRetry: false,
    );
  }

  /// Sends a multipart request built freshly per attempt so 401 token refreshes
  /// never reuse a consumed multipart stream.
  Future<http.Response> sendMultipart(
    Future<http.MultipartRequest> Function(String? token) buildRequest, {
    Duration timeout = const Duration(seconds: 45),
  }) async {
    return _sendWithRetry(
      () async {
        final token = await localDataSource.getAccessToken();
        final request = await buildRequest(token);
        if (token != null && token.isNotEmpty) {
          request.headers.putIfAbsent('Authorization', () => 'Bearer $token');
        }
        request.headers.putIfAbsent('Accept', () => 'application/json');
        final streamed = await _httpClient.send(request);
        return http.Response.fromStream(streamed);
      },
      timeout: timeout,
      allowTransientRetry: false,
    );
  }

  Future<Map<String, String>> _buildHeaders(
    Map<String, String>? customHeaders,
  ) async {
    final token = await localDataSource.getAccessToken();
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    if (customHeaders != null) {
      headers.addAll(customHeaders);
    }
    return headers;
  }

  bool _isAccessTokenExpiring(
    String? token, {
    Duration leadTime = const Duration(seconds: 60),
  }) {
    if (token == null) return false;
    final parts = token.split('.');
    if (parts.length != 3) return false;

    try {
      final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );
      if (payload is! Map<String, dynamic> || payload['exp'] is! num) {
        return false;
      }

      final refreshBeforeEpoch =
          DateTime.now()
              .toUtc()
              .add(leadTime)
              .millisecondsSinceEpoch ~/
          1000;
      return (payload['exp'] as num) <= refreshBeforeEpoch;
    } on FormatException {
      return false;
    }
  }

  /// Proactively refreshes the stored session when the access token is near
  /// expiry, avoiding concurrent 401 storms on resume or long active sessions.
  Future<bool> ensureFreshSession({
    Duration threshold = const Duration(minutes: 2),
  }) async {
    final accessToken = await localDataSource.getAccessToken();
    final refreshToken = await localDataSource.getRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) return false;

    final shouldRefresh =
        accessToken == null ||
        accessToken.isEmpty ||
        _isAccessTokenExpiring(accessToken, leadTime: threshold);
    if (!shouldRefresh) return true;

    final result = await _refreshTokenWithLock();
    if (result.isSuccess) return true;
    if (result.isExpired) {
      await _handleSessionExpired();
      return false;
    }
    return false;
  }

  Future<void> _refreshExpiringAccessToken() async {
    if (!_isAccessTokenExpiring(await localDataSource.getAccessToken())) {
      return;
    }

    final result = await _refreshTokenWithLock();
    if (result.isSuccess) return;

    if (result.isExpired) {
      await _handleSessionExpired();
      throw const AuthException(
        message: 'Your session has expired. Please log in again.',
        statusCode: 401,
        errorCode: 'SESSION_EXPIRED',
      );
    }

    throw AuthException(
      message:
          result.errorMessage ?? 'Unable to refresh session. Please try again.',
      isNetworkError: result.isNetworkError,
      statusCode: result.statusCode,
    );
  }

  Future<http.Response> _sendWithRetry(
    Future<http.Response> Function() requestFn, {
    required Duration timeout,
    bool allowTransientRetry = false,
  }) async {
    await _refreshExpiringAccessToken();

    final tokenBeforeRequest = await localDataSource.getAccessToken();
    http.Response response;
    var attempts = 0;
    while (true) {
      attempts++;
      try {
        response = await requestFn().timeout(timeout);
        break;
      } on SocketException catch (_) {
        if (allowTransientRetry && attempts == 1) {
          await Future<void>.delayed(const Duration(milliseconds: 500));
          continue;
        }
        throw const AuthException(
          message: 'Unable to connect. Please check your internet connection.',
          isNetworkError: true,
        );
      } on http.ClientException catch (_) {
        if (allowTransientRetry && attempts == 1) {
          await Future<void>.delayed(const Duration(milliseconds: 500));
          continue;
        }
        throw const AuthException(
          message: 'Unable to connect. Please check your internet connection.',
          isNetworkError: true,
        );
      } on TimeoutException catch (_) {
        if (allowTransientRetry && attempts == 1) {
          await Future<void>.delayed(const Duration(milliseconds: 500));
          continue;
        }
        throw const AuthException(
          message:
              'The server is taking too long to respond. Please check your connection and try again.',
          isNetworkError: true,
        );
      }
    }

    if (response.statusCode == 401) {
      // If another concurrent call already refreshed and stored a newer access
      // token while this request was in flight, retry once without burning a
      // single-use refresh token rotation.
      final latestStoredToken = await localDataSource.getAccessToken();
      if (latestStoredToken != null &&
          latestStoredToken.isNotEmpty &&
          latestStoredToken != tokenBeforeRequest) {
        try {
          return await requestFn().timeout(timeout);
        } on SocketException catch (_) {
          throw const AuthException(
            message:
                'Unable to connect. Please check your internet connection.',
            isNetworkError: true,
          );
        } on http.ClientException catch (_) {
          throw const AuthException(
            message:
                'Unable to connect. Please check your internet connection.',
            isNetworkError: true,
          );
        } on TimeoutException catch (_) {
          throw const AuthException(
            message:
                'The server is taking too long to respond. Please check your connection and try again.',
            isNetworkError: true,
          );
        }
      }

      // 401 received: Attempt silent token refresh
      final refreshResult = await _refreshTokenWithLock();

      if (refreshResult.isSuccess && refreshResult.accessToken != null) {
        // Retry the original request exactly once with new token
        try {
          return await requestFn().timeout(timeout);
        } on SocketException catch (_) {
          throw const AuthException(
            message:
                'Unable to connect. Please check your internet connection.',
            isNetworkError: true,
          );
        } on http.ClientException catch (_) {
          throw const AuthException(
            message:
                'Unable to connect. Please check your internet connection.',
            isNetworkError: true,
          );
        } on TimeoutException catch (_) {
          throw const AuthException(
            message:
                'The server is taking too long to respond. Please check your connection and try again.',
            isNetworkError: true,
          );
        }
      } else if (refreshResult.isExpired) {
        // Refresh explicitly rejected (401/403/422 or empty token): session expired
        await _handleSessionExpired();
        throw const AuthException(
          message: 'Your session has expired. Please log in again.',
          statusCode: 401,
          errorCode: 'SESSION_EXPIRED',
        );
      } else {
        // Refresh failed due to network/server transient error: DO NOT wipe session
        throw AuthException(
          message:
              refreshResult.errorMessage ??
              'Unable to refresh session. Please try again.',
          isNetworkError: refreshResult.isNetworkError,
          statusCode: refreshResult.statusCode,
        );
      }
    }

    return response;
  }

  /// Thread-safe / concurrent-safe token refresh mutex.
  /// If multiple requests hit 401 simultaneously, only ONE refresh HTTP call is made.
  Future<_RefreshOutcome> _refreshTokenWithLock() async {
    if (_refreshCompleter != null) {
      // Another refresh request is already running; await its result.
      final token = await _refreshCompleter!.future;
      if (token != null && token.isNotEmpty) {
        return _RefreshOutcome.success(token);
      }
      return const _RefreshOutcome.networkError(
        'Concurrent refresh completed without token.',
      );
    }

    if (_lastRefreshNetworkErrorAt != null &&
        DateTime.now().difference(_lastRefreshNetworkErrorAt!) <
            _refreshNetworkCooldown) {
      return const _RefreshOutcome.networkError(
        'Network unavailable during recent token refresh.',
      );
    }

    _refreshCompleter = Completer<String?>();

    try {
      final currentRefreshToken = await localDataSource.getRefreshToken();
      if (currentRefreshToken == null || currentRefreshToken.isEmpty) {
        _refreshCompleter!.complete(null);
        return const _RefreshOutcome.expired('No refresh token available.');
      }

      final refreshUri = buildUri('/auth/refresh');
      final refreshRes = await _httpClient
          .post(
            refreshUri,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({'refresh_token': currentRefreshToken}),
          )
          .timeout(const Duration(seconds: 45));

      if (refreshRes.statusCode >= 200 && refreshRes.statusCode < 300) {
        final decoded = jsonDecode(refreshRes.body);
        final data = decoded is Map<String, dynamic>
            ? (decoded['data'] as Map<String, dynamic>? ?? decoded)
            : null;

        if (data != null) {
          final parsed = AuthSession.fromJson(data);
          final existingSession = await localDataSource.getSession();
          final mergedUser = parsed.user.id.isNotEmpty
              ? parsed.user
              : (existingSession?.user ?? parsed.user);
          final newSession = parsed.copyWith(user: mergedUser);
          final isRemembered = await localDataSource.isRemembered();
          await localDataSource.saveSession(
            newSession,
            rememberMe: isRemembered,
          );
          _lastRefreshNetworkErrorAt = null;
          onSessionUpdated?.call(newSession);
          _refreshCompleter!.complete(newSession.accessToken);
          return _RefreshOutcome.success(newSession.accessToken);
        }
      }

      // Explicit authentication rejections: token expired or invalid
      if (refreshRes.statusCode == 401 ||
          refreshRes.statusCode == 403 ||
          refreshRes.statusCode == 422 ||
          refreshRes.statusCode == 400) {
        final latestRefresh = await localDataSource.getRefreshToken();
        if (latestRefresh != null &&
            latestRefresh.isNotEmpty &&
            latestRefresh != currentRefreshToken) {
          final latestAccess = await localDataSource.getAccessToken();
          _refreshCompleter!.complete(latestAccess);
          if (latestAccess != null && latestAccess.isNotEmpty) {
            return _RefreshOutcome.success(latestAccess);
          }
        }
        _refreshCompleter!.complete(null);
        return const _RefreshOutcome.expired(
          'Refresh token invalid or expired.',
        );
      }

      // Server 5xx or unexpected status
      _refreshCompleter!.complete(null);
      return _RefreshOutcome.serverError(
        'Server temporarily unavailable during refresh.',
        refreshRes.statusCode,
      );
    } on SocketException catch (_) {
      _lastRefreshNetworkErrorAt = DateTime.now();
      _refreshCompleter?.complete(null);
      return const _RefreshOutcome.networkError(
        'No internet connection during token refresh.',
      );
    } on http.ClientException catch (_) {
      _lastRefreshNetworkErrorAt = DateTime.now();
      _refreshCompleter?.complete(null);
      return const _RefreshOutcome.networkError(
        'No internet connection during token refresh.',
      );
    } on TimeoutException catch (_) {
      _lastRefreshNetworkErrorAt = DateTime.now();
      _refreshCompleter?.complete(null);
      return const _RefreshOutcome.networkError(
        'Token refresh request timed out.',
      );
    } catch (_) {
      _lastRefreshNetworkErrorAt = DateTime.now();
      _refreshCompleter?.complete(null);
      return const _RefreshOutcome.networkError(
        'Unexpected error during token refresh.',
      );
    } finally {
      _refreshCompleter = null;
    }
  }

  Future<void> _handleSessionExpired() async {
    await localDataSource.clearSession();
    onSessionExpired?.call();
  }
}

class _RefreshOutcome {
  final bool isSuccess;
  final bool isExpired;
  final bool isNetworkError;
  final String? accessToken;
  final String? errorMessage;
  final int? statusCode;

  const _RefreshOutcome._({
    required this.isSuccess,
    required this.isExpired,
    required this.isNetworkError,
    this.accessToken,
    this.errorMessage,
    this.statusCode,
  });

  factory _RefreshOutcome.success(String token) => _RefreshOutcome._(
    isSuccess: true,
    isExpired: false,
    isNetworkError: false,
    accessToken: token,
  );

  const _RefreshOutcome.expired(String reason)
    : this._(
        isSuccess: false,
        isExpired: true,
        isNetworkError: false,
        errorMessage: reason,
        statusCode: 401,
      );

  const _RefreshOutcome.networkError(String message)
    : this._(
        isSuccess: false,
        isExpired: false,
        isNetworkError: true,
        errorMessage: message,
      );

  factory _RefreshOutcome.serverError(String message, int statusCode) =>
      _RefreshOutcome._(
        isSuccess: false,
        isExpired: false,
        isNetworkError: false,
        errorMessage: message,
        statusCode: statusCode,
      );
}
