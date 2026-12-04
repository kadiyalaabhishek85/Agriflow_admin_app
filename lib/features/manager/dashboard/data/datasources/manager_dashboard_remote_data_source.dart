import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:agriflow_admin/core/network/api_client.dart';
import 'package:agriflow_admin/features/auth/domain/entities/auth_exception.dart';
import 'package:agriflow_admin/features/dashboard/shared/presentation/widgets/dashboard_mandi_strip.dart';
import 'package:agriflow_admin/features/manager/dashboard/domain/entities/manager_dashboard_data.dart';

abstract class ManagerDashboardRemoteDataSource {
  Future<ManagerDashboardData> fetchDashboardData({
    required String accessToken,
  });
}

class FastApiManagerDashboardRemoteDataSource
    implements ManagerDashboardRemoteDataSource {
  static const String defaultBaseUrl = ApiClient.defaultBaseUrl;
  static const String apiPrefix = '/api/v1';

  final String baseUrl;
  final http.Client client;
  final ApiClient? apiClient;

  FastApiManagerDashboardRemoteDataSource({
    String? baseUrl,
    http.Client? client,
    this.apiClient,
  }) : baseUrl = ApiClient.normalizeBaseUrl(
         baseUrl ?? apiClient?.baseUrl ?? defaultBaseUrl,
       ),
       client = client ?? http.Client();

  Future<http.Response> _get(
    String path, {
    required String accessToken,
    Duration timeout = const Duration(seconds: 30),
    bool authenticated = true,
  }) async {
    final uri = _uri(path);
    final authClient = apiClient;
    if (authenticated && authClient != null) {
      return authClient.get(uri, timeout: timeout);
    }
    return client
        .get(uri, headers: authenticated ? _headers(token: accessToken) : null)
        .timeout(timeout);
  }

  Uri _uri(String path, [Map<String, dynamic>? queryParams]) {
    final base = Uri.parse('$baseUrl$apiPrefix$path');
    if (queryParams != null && queryParams.isNotEmpty) {
      return base.replace(queryParameters: queryParams);
    }
    return base;
  }

  Map<String, String> _headers({required String token}) => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    'Authorization': 'Bearer $token',
  };

  @override
  Future<ManagerDashboardData> fetchDashboardData({
    required String accessToken,
  }) async {
    try {
      int pendingSeeds = 0;
      int todaySeeds = 0;
      int bookingsTotal = 0;
      int farmVisitsCount = 0;
      int visitsScheduled = 0;
      int grainSalesTotal = 0;
      double revenueMtd = 0.0;
      var successfulSections = 0;
      Object? lastError;

      // 1. Seed Purchases
      try {
        final seedRes = await _get('/seed-purchases', accessToken: accessToken);
        if (seedRes.statusCode == 401) {
          throw const AuthException(
            message: 'Your session has expired. Please log in again.',
            statusCode: 401,
            errorCode: 'SESSION_EXPIRED',
          );
        }
        if (seedRes.statusCode == 200) {
          successfulSections++;
          final sJson = jsonDecode(seedRes.body);
          final items = (sJson['data'] is List) ? sJson['data'] as List : [];
          if (sJson['pagination'] != null &&
              sJson['pagination']['total'] != null) {
            pendingSeeds = (sJson['pagination']['total'] as num).toInt();
          } else {
            pendingSeeds = items.length;
          }
          final today = DateTime.now();
          todaySeeds = items.where((item) {
            if (item is! Map<String, dynamic>) return false;
            final created = DateTime.tryParse(
              item['created_at']?.toString() ?? '',
            );
            if (created == null) return false;
            final local = created.toLocal();
            return local.year == today.year &&
                local.month == today.month &&
                local.day == today.day;
          }).length;
        } else {
          lastError = AuthException(
            message: 'Dashboard request failed (HTTP ${seedRes.statusCode}).',
            statusCode: seedRes.statusCode,
          );
        }
      } on AuthException {
        rethrow;
      } catch (e) {
        lastError = e;
      }

      // 2. Bookings
      try {
        final bookRes = await _get('/bookings', accessToken: accessToken);
        if (bookRes.statusCode == 401) {
          throw const AuthException(
            message: 'Your session has expired. Please log in again.',
            statusCode: 401,
            errorCode: 'SESSION_EXPIRED',
          );
        }
        if (bookRes.statusCode == 200) {
          successfulSections++;
          final bJson = jsonDecode(bookRes.body);
          if (bJson['pagination'] != null &&
              bJson['pagination']['total'] != null) {
            bookingsTotal = (bJson['pagination']['total'] as num).toInt();
          } else if (bJson['data'] is List) {
            bookingsTotal = (bJson['data'] as List).length;
          }
        } else {
          lastError = AuthException(
            message: 'Dashboard request failed (HTTP ${bookRes.statusCode}).',
            statusCode: bookRes.statusCode,
          );
        }
      } on AuthException {
        rethrow;
      } catch (e) {
        lastError = e;
      }

      // 3. Farm Visits
      try {
        final visitRes = await _get('/farm-visits', accessToken: accessToken);
        if (visitRes.statusCode == 401) {
          throw const AuthException(
            message: 'Your session has expired. Please log in again.',
            statusCode: 401,
            errorCode: 'SESSION_EXPIRED',
          );
        }
        if (visitRes.statusCode == 200) {
          successfulSections++;
          final vJson = jsonDecode(visitRes.body);
          final items = (vJson['data'] is List) ? vJson['data'] as List : [];
          farmVisitsCount = items.length;
          visitsScheduled = items
              .where((v) => v['status'] == 'scheduled')
              .length;
        } else {
          lastError = AuthException(
            message: 'Dashboard request failed (HTTP ${visitRes.statusCode}).',
            statusCode: visitRes.statusCode,
          );
        }
      } on AuthException {
        rethrow;
      } catch (e) {
        lastError = e;
      }

      // 4. Grain Sales
      try {
        final saleRes = await _get('/grain-sales', accessToken: accessToken);
        if (saleRes.statusCode == 401) {
          throw const AuthException(
            message: 'Your session has expired. Please log in again.',
            statusCode: 401,
            errorCode: 'SESSION_EXPIRED',
          );
        }
        if (saleRes.statusCode == 200) {
          successfulSections++;
          final gJson = jsonDecode(saleRes.body);
          if (gJson['pagination'] != null &&
              gJson['pagination']['total'] != null) {
            grainSalesTotal = (gJson['pagination']['total'] as num).toInt();
          } else if (gJson['data'] is List) {
            grainSalesTotal = (gJson['data'] as List).length;
          }
        } else {
          lastError = AuthException(
            message: 'Dashboard request failed (HTTP ${saleRes.statusCode}).',
            statusCode: saleRes.statusCode,
          );
        }
      } on AuthException {
        rethrow;
      } catch (e) {
        lastError = e;
      }

      // 5. Mandi Rates
      List<MandiRateItem> mandiRates = [];
      try {
        final ratesRes = await _get(
          '/public/market-rates',
          accessToken: accessToken,
          timeout: const Duration(seconds: 25),
          authenticated: false,
        );
        if (ratesRes.statusCode == 200) {
          successfulSections++;
          final rJson = jsonDecode(ratesRes.body);
          final list = (rJson is Map && rJson['data'] is List)
              ? rJson['data'] as List
              : (rJson is List ? rJson : []);
          mandiRates = list
              .map((i) => MandiRateItem.fromJson(i as Map<String, dynamic>))
              .toList();
        } else {
          lastError = AuthException(
            message: 'Dashboard request failed (HTTP ${ratesRes.statusCode}).',
            statusCode: ratesRes.statusCode,
          );
        }
      } on AuthException {
        rethrow;
      } catch (e) {
        lastError = e;
      }

      // 6. Recent Notifications
      List<ManagerNotificationItem> notifications = [];
      try {
        final notifRes = await _get(
          '/notifications',
          accessToken: accessToken,
          timeout: const Duration(seconds: 25),
        );
        if (notifRes.statusCode == 401) {
          throw const AuthException(
            message: 'Your session has expired. Please log in again.',
            statusCode: 401,
            errorCode: 'SESSION_EXPIRED',
          );
        }
        if (notifRes.statusCode == 200) {
          successfulSections++;
          final nJson = jsonDecode(notifRes.body);
          final list = (nJson['data'] is List) ? nJson['data'] as List : [];
          notifications = list
              .map(
                (i) =>
                    ManagerNotificationItem.fromJson(i as Map<String, dynamic>),
              )
              .toList();
        } else {
          lastError = AuthException(
            message: 'Dashboard request failed (HTTP ${notifRes.statusCode}).',
            statusCode: notifRes.statusCode,
          );
        }
      } on AuthException {
        rethrow;
      } catch (e) {
        lastError = e;
      }

      if (successfulSections == 0 && lastError != null) {
        if (lastError is SocketException) throw lastError;
        if (lastError is TimeoutException) throw lastError;
        if (lastError is AuthException) throw lastError;
        throw AuthException(
          message: 'Unable to load dashboard data. Please try again.',
          isNetworkError: lastError is http.ClientException,
        );
      }

      return ManagerDashboardData(
        pendingSeedOrders: pendingSeeds,
        todaySeedOrders: todaySeeds,
        bookingsTotal: bookingsTotal,
        farmVisitsCount: farmVisitsCount,
        farmVisitsScheduled: visitsScheduled,
        grainSalesTotal: grainSalesTotal,
        revenueMtd: revenueMtd,
        mandiRates: mandiRates,
        recentNotifications: notifications,
      );
    } on SocketException catch (_) {
      throw const AuthException(
        message:
            'Network connection unavailable. Please check your internet connection.',
        isNetworkError: true,
      );
    } on TimeoutException catch (_) {
      throw const AuthException(
        message: 'Server request timed out. Please try again later.',
        isNetworkError: true,
      );
    }
  }
}
