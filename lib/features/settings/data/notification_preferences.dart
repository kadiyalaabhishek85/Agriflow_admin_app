import 'dart:convert';

import 'package:agriflow_admin/core/network/api_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Device-local push/email preferences and account-level low-stock SMS opt-in.
class NotificationPreferences {
  static const String pushKey = 'notif_push_enabled';
  static const String emailKey = 'notif_email_enabled';
  static const String smsKey = 'notif_sms_enabled';

  /// HTML defaults: Push ON, Email ON, SMS OFF.
  static const bool pushDefault = true;
  static const bool emailDefault = true;
  static const bool smsDefault = false;

  static Future<Map<String, bool>> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return {
        pushKey: prefs.getBool(pushKey) ?? pushDefault,
        emailKey: prefs.getBool(emailKey) ?? emailDefault,
        smsKey: prefs.getBool(smsKey) ?? smsDefault,
      };
    } catch (_) {
      // Platform store unavailable (fresh install edge cases) — fall back to
      // the HTML defaults instead of blocking the screen on a spinner.
      return {pushKey: pushDefault, emailKey: emailDefault, smsKey: smsDefault};
    }
  }

  static Future<void> save(String key, bool value) async {
    if (key != pushKey && key != emailKey && key != smsKey) {
      throw ArgumentError('Unknown preference key: $key');
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  static Future<SmsLowStockPreference> loadSmsLowStock(
    ApiClient apiClient,
  ) async {
    final response = await apiClient.get('/users/me/notification-preferences');
    return _parseSmsLowStockResponse(response.statusCode, response.body);
  }

  static Future<SmsLowStockPreference> saveSmsLowStock(
    ApiClient apiClient, {
    required bool enabled,
  }) async {
    final response = await apiClient.patch(
      '/users/me/notification-preferences',
      body: jsonEncode({'sms_low_stock_alerts_enabled': enabled}),
    );
    return _parseSmsLowStockResponse(response.statusCode, response.body);
  }

  static SmsLowStockPreference _parseSmsLowStockResponse(
    int statusCode,
    String body,
  ) {
    final decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic>) {
      final error = decoded['error'];
      if (statusCode < 200 || statusCode >= 300) {
        final message = error is Map<String, dynamic>
            ? error['message'] as String?
            : null;
        throw NotificationPreferenceException(
          message ?? 'Unable to update SMS alert settings.',
          statusCode,
        );
      }

      final data = decoded['data'];
      if (data is Map<String, dynamic> &&
          data['sms_low_stock_alerts_enabled'] is bool &&
          data['sms_alerts_available'] is bool) {
        return SmsLowStockPreference(
          enabled: data['sms_low_stock_alerts_enabled'] as bool,
          available: data['sms_alerts_available'] as bool,
        );
      }
    }

    throw const FormatException('Invalid SMS preference response from server.');
  }
}

class SmsLowStockPreference {
  final bool enabled;
  final bool available;

  const SmsLowStockPreference({required this.enabled, required this.available});
}

class NotificationPreferenceException implements Exception {
  final String message;
  final int statusCode;

  const NotificationPreferenceException(this.message, this.statusCode);

  @override
  String toString() => message;
}
