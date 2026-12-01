class FastApiErrorFormatter {
  static String format(Object? detail) {
    if (detail is String) return detail;
    if (detail is Map) {
      final message = detail['msg'] ?? detail['message'] ?? detail['detail'];
      if (message != null) return format(message);
      return detail.toString();
    }
    if (detail is List) {
      final messages = detail
          .map(_formatEntry)
          .where((message) => message.isNotEmpty)
          .toList();
      return messages.isEmpty
          ? 'Request validation failed.'
          : messages.join('; ');
    }
    return detail?.toString() ?? '';
  }

  static String _formatEntry(Object? entry) {
    if (entry is! Map) return entry?.toString() ?? '';

    final message = entry['msg'] ?? entry['message'];
    if (message == null) return entry.toString();
    final description = message.toString().replaceFirst(
      RegExp(r'^Value error,\s*'),
      '',
    );

    final location = entry['loc'];
    if (location is List) {
      final fields = location
          .where((part) => part != 'body' && part != 'query' && part != 'path')
          .join('.');
      if (fields.isNotEmpty) return '$fields: $description';
    }
    return description;
  }
}
