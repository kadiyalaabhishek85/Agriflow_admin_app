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

  static String _normalizeKey(String rawUrl) {
    final trimmed = rawUrl.trim();
    final qIndex = trimmed.indexOf('?');
    return qIndex == -1 ? trimmed : trimmed.substring(0, qIndex);
  }

  static void put(String url, List<int> bytes) {
    final trimmed = url.trim();
    if (trimmed.isEmpty || bytes.isEmpty) return;
    final data = bytes is Uint8List ? bytes : Uint8List.fromList(bytes);
    for (final key in <String>{trimmed, _normalizeKey(trimmed)}) {
      _entries.remove(key);
      _entries[key] = data;
      while (_entries.length > _maxEntries) {
        _entries.remove(_entries.keys.first);
      }
    }
  }

  static Uint8List? get(String? url) {
    if (url == null) return null;
    final trimmed = url.trim();
    if (trimmed.isEmpty) return null;
    return _entries[trimmed] ?? _entries[_normalizeKey(trimmed)];
  }
}
