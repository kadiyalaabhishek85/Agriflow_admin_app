import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/network/api_client.dart';
import 'system_notification_service.dart';

const String _lastFcmTokenPrefKey = 'agriflow_last_fcm_token';
const String _activeSessionUserIdPrefKey = 'agriflow_fcm_active_user_id';

/// Optional `--dart-define` Firebase configuration when `google-services.json`
/// is supplied via build flags rather than the Android file plugin.
class _FirebaseEnvConfig {
  static const String apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const String appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const String messagingSenderId = String.fromEnvironment(
    'FIREBASE_MESSAGING_SENDER_ID',
  );
  static const String projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');

  static bool get isDefined =>
      apiKey.isNotEmpty &&
      appId.isNotEmpty &&
      messagingSenderId.isNotEmpty &&
      projectId.isNotEmpty;

  static FirebaseOptions get options => FirebaseOptions(
    apiKey: apiKey,
    appId: appId,
    messagingSenderId: messagingSenderId,
    projectId: projectId,
  );
}

Future<bool> _ensureFirebaseInitialized() async {
  try {
    if (Firebase.apps.isNotEmpty) return true;
    if (_FirebaseEnvConfig.isDefined) {
      await Firebase.initializeApp(options: _FirebaseEnvConfig.options);
      return true;
    }
    await Firebase.initializeApp();
    return true;
  } catch (e) {
    debugPrint('FCM initialization skipped (Firebase not configured): $e');
    return false;
  }
}

/// Top-level FCM background isolate handler.
///
/// Renders the native Android notification on channel `agriflow_alerts` with
/// the `ic_stat_agriflow_leaf` icon and `Review request` action button when
/// the app is backgrounded or terminated — unless the device is logged out.
@pragma('vm:entry-point')
Future<void> agriflowFirebaseBackgroundHandler(RemoteMessage message) async {
  WidgetsFlutterBinding.ensureInitialized();
  await _ensureFirebaseInitialized();

  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final activeUserId = prefs.getString(_activeSessionUserIdPrefKey);
    if (activeUserId == null || activeUserId.isEmpty) {
      return;
    }
  } catch (_) {}

  final payload = _extractMessageData(message);
  if (payload.isEmpty) return;

  final localService = LocalSystemNotificationService();
  await localService.showFromPushData(payload, isBackgroundIsolate: true);
}

Map<String, dynamic> _extractMessageData(RemoteMessage message) {
  final data = <String, dynamic>{...message.data};
  if (message.notification != null) {
    if ((data['title']?.toString() ?? '').isEmpty &&
        message.notification!.title != null) {
      data['title'] = message.notification!.title;
    }
    if ((data['body']?.toString() ?? '').isEmpty &&
        message.notification!.body != null) {
      data['body'] = message.notification!.body;
    }
  }
  return data;
}

/// Coordinates Firebase Cloud Messaging permission, token lifecycle,
/// foreground/background message display, and tap deep-linking.
abstract class PushMessagingService {
  Future<void> initialize({
    required LocalSystemNotificationService systemNotifications,
  });

  Future<void> onUserAuthenticated({
    required String userId,
    ApiClient? apiClient,
    VoidCallback? onForegroundPush,
    void Function(NotificationTapTarget target, String title, String body)?
    onForegroundAlert,
  });

  Future<void> onUserLoggedOut();

  Future<String?> getCurrentToken();
}

class NoopPushMessagingService implements PushMessagingService {
  @override
  Future<void> initialize({
    required LocalSystemNotificationService systemNotifications,
  }) async {}

  @override
  Future<void> onUserAuthenticated({
    required String userId,
    ApiClient? apiClient,
    VoidCallback? onForegroundPush,
    void Function(NotificationTapTarget target, String title, String body)?
    onForegroundAlert,
  }) async {}

  @override
  Future<void> onUserLoggedOut() async {}

  @override
  Future<String?> getCurrentToken() async => null;
}

class FirebasePushMessagingService implements PushMessagingService {
  static final FirebasePushMessagingService instance =
      FirebasePushMessagingService._();

  FirebasePushMessagingService._();

  bool _initialized = false;
  bool _firebaseReady = false;
  LocalSystemNotificationService? _systemNotifications;
  ApiClient? _activeApiClient;
  VoidCallback? _onForegroundPush;
  void Function(NotificationTapTarget target, String title, String body)?
  _onForegroundAlert;

  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<RemoteMessage>? _onMessageSub;
  StreamSubscription<RemoteMessage>? _onOpenedSub;

  @override
  Future<void> initialize({
    required LocalSystemNotificationService systemNotifications,
  }) async {
    _systemNotifications = systemNotifications;
    if (_initialized) return;
    _initialized = true;

    await systemNotifications.initialize();

    // Handle terminated cold-start taps from flutter_local_notifications
    // (works even while signed out — NotificationTapBridge queues across login).
    final launchTarget = await systemNotifications.pendingLaunchTapTarget();
    if (launchTarget != null) {
      NotificationTapBridge.dispatchTarget(launchTarget);
    }

    if (kIsWeb) {
      _firebaseReady = false;
      return;
    }

    _firebaseReady = await _ensureFirebaseInitialized();
    if (!_firebaseReady) return;

    try {
      FirebaseMessaging.onBackgroundMessage(agriflowFirebaseBackgroundHandler);

      // Handle FCM notification-payload cold-start taps if ever received.
      final initialMessage = await FirebaseMessaging.instance
          .getInitialMessage();
      if (initialMessage != null) {
        final target = NotificationTapTarget.fromMap(
          _extractMessageData(initialMessage),
        );
        NotificationTapBridge.dispatchTarget(target);
      }

      _onMessageSub ??= FirebaseMessaging.onMessage.listen((message) async {
        final prefs = await SharedPreferences.getInstance();
        final activeUserId = prefs.getString(_activeSessionUserIdPrefKey);
        if (activeUserId == null || activeUserId.isEmpty) return;

        final payload = _extractMessageData(message);
        if (payload.isEmpty) return;

        await _systemNotifications?.showFromPushData(payload);
        _onForegroundPush?.call();
        final target = NotificationTapTarget.fromMap(payload);
        final title = payload['title']?.toString().trim() ?? '';
        final body =
            payload['body']?.toString().trim() ??
            payload['message']?.toString().trim() ??
            '';
        if (title.isNotEmpty || body.isNotEmpty) {
          _onForegroundAlert?.call(
            target,
            title.isNotEmpty ? title : 'AgriFlow',
            body,
          );
        }
      });

      _onOpenedSub ??= FirebaseMessaging.onMessageOpenedApp.listen((message) {
        final target = NotificationTapTarget.fromMap(
          _extractMessageData(message),
        );
        NotificationTapBridge.dispatchTarget(target);
      });
    } catch (e) {
      debugPrint('FCM listener setup failed: $e');
    }
  }

  @override
  Future<void> onUserAuthenticated({
    required String userId,
    ApiClient? apiClient,
    VoidCallback? onForegroundPush,
    void Function(NotificationTapTarget target, String title, String body)?
    onForegroundAlert,
  }) async {
    _activeApiClient = apiClient;
    _onForegroundPush = onForegroundPush;
    _onForegroundAlert = onForegroundAlert;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_activeSessionUserIdPrefKey, userId);
    } catch (_) {}

    final sys = _systemNotifications;
    if (sys != null) {
      await sys.initialize();
      await sys.ensurePermissionRequested();
    }

    if (!_firebaseReady || kIsWeb) return;

    try {
      await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        debugPrint('FCM registration token: $token');
        await _persistAndRegisterToken(token);
      }

      _tokenRefreshSub?.cancel();
      _tokenRefreshSub = FirebaseMessaging.instance.onTokenRefresh.listen((
        newToken,
      ) async {
        if (newToken.isEmpty) return;
        final prefs = await SharedPreferences.getInstance();
        final activeUser = prefs.getString(_activeSessionUserIdPrefKey);
        if (activeUser == null || activeUser.isEmpty) return;
        await _persistAndRegisterToken(newToken);
      });
    } catch (e) {
      debugPrint('FCM token registration failed: $e');
    }
  }

  Future<void> _persistAndRegisterToken(String token) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_lastFcmTokenPrefKey, token);
    } catch (_) {}

    final client = _activeApiClient;
    if (client == null) return;
    final payload = jsonEncode({
      'fcm_token': token,
      'device_type': defaultTargetPlatform == TargetPlatform.iOS
          ? 'ios'
          : 'android',
    });

    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final response = await client.post(
          '/notifications/fcm-token',
          body: payload,
        );
        if (response.statusCode >= 200 && response.statusCode < 300) {
          return;
        }
        debugPrint(
          'Backend FCM token registration failed (${response.statusCode}): ${response.body}',
        );
        if (response.statusCode < 500) {
          return;
        }
      } catch (e) {
        debugPrint('Backend FCM token registration error: $e');
      }
      if (attempt == 0) {
        await Future<void>.delayed(const Duration(seconds: 2));
      }
    }
  }

  @override
  Future<void> onUserLoggedOut() async {
    _tokenRefreshSub?.cancel();
    _tokenRefreshSub = null;
    _onForegroundPush = null;
    _onForegroundAlert = null;

    final client = _activeApiClient;
    final token = await getCurrentToken();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_activeSessionUserIdPrefKey);
      await prefs.remove(_lastFcmTokenPrefKey);
    } catch (_) {}

    await LocalSystemNotificationService.clearPresentedHistory();

    if (client != null) {
      try {
        await client.delete(
          '/notifications/fcm-token',
          body: token != null && token.isNotEmpty
              ? jsonEncode({'fcm_token': token})
              : null,
        );
      } catch (_) {}
    }
    _activeApiClient = null;
  }

  @override
  Future<String?> getCurrentToken() async {
    if (_firebaseReady && !kIsWeb) {
      try {
        final token = await FirebaseMessaging.instance.getToken();
        if (token != null && token.isNotEmpty) return token;
      } catch (_) {}
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_lastFcmTokenPrefKey);
    } catch (_) {
      return null;
    }
  }

  static Future<String?> readCachedOrLiveToken() {
    return instance.getCurrentToken();
  }
}
