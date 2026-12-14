import 'dart:collection';
import 'dart:typed_data';

/// In-memory LRU fallback cache storing recently uploaded seed image bytes
/// keyed by URL (and normalized base path without signed query params) so
/// previews and list thumbnails render reliably even if remote storage returns
/// a temporary or un-proxied bucket error.
class SeedImageMemoryCache {
  static const int _maxEntries = 40;
  static final LinkedHashMap<String, Uint8List> _entries =
      LinkedHashMap<String, Uint8List>();
  static final Set<String> _failedUrls = <String>{};

  static String _normalizeKey(String rawUrl) {
    final trimmed = rawUrl.trim();
    final qIndex = trimmed.indexOf('?');
    return qIndex == -1 ? trimmed : trimmed.substring(0, qIndex);
  }

  static void put(String url, List<int> bytes) {
    final trimmed = url.trim();
    if (trimmed.isEmpty || bytes.isEmpty) return;
    _failedUrls.remove(trimmed);
    _failedUrls.remove(_normalizeKey(trimmed));
    final data = bytes is Uint8List ? bytes : Uint8List.fromList(bytes);
    for (final key in <String>{trimmed, _normalizeKey(trimmed)}) {
      _entries.remove(key);
      _entries[key] = data;
      while (_entries.length > _maxEntries) {
        _entries.remove(_entries.keys.first);
      }
    }
  }

  static void markFailed(String? url) {
    if (url == null) return;
    final trimmed = url.trim();
    if (trimmed.isEmpty) return;
    _failedUrls.add(trimmed);
    _failedUrls.add(_normalizeKey(trimmed));
  }

  /// Returns true when an AWS/S3 presigned URL has already passed its expiry window.
  static bool isPresignedUrlExpired(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return false;
    final amzDate = uri.queryParameters['X-Amz-Date'];
    final amzExpires = int.tryParse(
      uri.queryParameters['X-Amz-Expires'] ?? '',
    );
    if (amzDate == null || amzExpires == null) return false;
    final m = RegExp(r'^(\d{4})(\d{2})(\d{2})T(\d{2})(\d{2})(\d{2})Z$')
        .firstMatch(amzDate);
    if (m == null) return false;
    final signedAt = DateTime.utc(
      int.parse(m.group(1)!),
      int.parse(m.group(2)!),
      int.parse(m.group(3)!),
      int.parse(m.group(4)!),
      int.parse(m.group(5)!),
      int.parse(m.group(6)!),
    );
    return signedAt.add(Duration(seconds: amzExpires)).isBefore(DateTime.now().toUtc());
  }

  static bool isLocalDevicePath(String url) {
    final lower = url.trim().toLowerCase();
    if (lower.startsWith('file://') ||
        lower.startsWith('content://') ||
        lower.startsWith('/data/') ||
        lower.startsWith('/storage/emulated/') ||
        lower.startsWith('/var/mobile/')) {
      return true;
    }
    if (lower.length >= 3 && (lower[1] == ':' && (lower[2] == '\\' || lower[2] == '/'))) {
      return true;
    }
    return false;
  }

  static String? normalizeUrl(String? url) {
    if (url == null) return null;
    final trimmed = url.trim();
    if (trimmed.isEmpty || isLocalDevicePath(trimmed)) return null;
    return trimmed;
  }

  static void clearFailed() => _failedUrls.clear();

  /// Skips remote fetches for known-failed URLs, expired presigned S3 URLs,
  /// and local device paths that cannot exist after app reinstallation.
  static bool shouldAttemptNetwork(String? url) {
    final normalized = normalizeUrl(url);
    if (normalized == null) return false;
    if (_failedUrls.contains(normalized) ||
        _failedUrls.contains(_normalizeKey(normalized))) {
      return false;
    }
    if (isPresignedUrlExpired(normalized)) return false;
    return true;
  }

  static Uint8List? get(String? url) {
    if (url == null) return null;
    final trimmed = url.trim();
    if (trimmed.isEmpty) return null;
    return _entries[trimmed] ?? _entries[_normalizeKey(trimmed)];
  }
}
