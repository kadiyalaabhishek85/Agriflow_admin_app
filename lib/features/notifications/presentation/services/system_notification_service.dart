import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/navigation/nav_destination.dart';
import '../../domain/entities/notification_item.dart';

/// Structured payload parsed when the user taps a system notification or its
/// native action button (e.g. `Review request`).
class NotificationTapTarget {
  final String? notificationId;
  final String? eventType;
  final String? requestId;
  final String? referenceType;
  final String? referenceId;
  final String? actionId;

  const NotificationTapTarget({
    this.notificationId,
    this.eventType,
    this.requestId,
    this.referenceType,
    this.referenceId,
    this.actionId,
  });

  bool get isBankChangeRequest =>
      eventType == 'bank_change_request' ||
      referenceType == 'bank_change_request';

  bool get isSeedPurchase =>
      eventType == 'seed_purchase' || referenceType == 'seed_purchase';

  String? get bankChangeRequestId {
    final candidate = requestId ?? referenceId;
    if (candidate == null || candidate.trim().isEmpty) return null;
    return candidate.trim();
  }

  String? get seedPurchaseId {
    final candidate = requestId ?? referenceId;
    if (candidate == null || candidate.trim().isEmpty) return null;
    return candidate.trim();
  }

  /// Key compatible with [NotificationTapBridge.pendingNotificationId].
  String get effectiveNotificationKey {
    final nid = notificationId?.trim();
    if (nid != null && nid.isNotEmpty) return nid;
    final req = bankChangeRequestId;
    if (req != null) return 'bank_change_request:$req';
    return 'notification';
  }

  String toPayloadJson() {
    return jsonEncode({
      if (notificationId != null && notificationId!.isNotEmpty)
        'notification_id': notificationId,
      if (eventType != null && eventType!.isNotEmpty) 'event_type': eventType,
      if (requestId != null && requestId!.isNotEmpty) 'request_id': requestId,
      if (referenceType != null && referenceType!.isNotEmpty)
        'reference_type': referenceType,
      if (referenceId != null && referenceId!.isNotEmpty)
        'reference_id': referenceId,
    });
  }

  factory NotificationTapTarget.fromPayload(
    String payload, {
    String? actionId,
  }) {
    final trimmed = payload.trim();
    if (trimmed.startsWith('{')) {
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is Map<String, dynamic>) {
          return NotificationTapTarget.fromMap(decoded, actionId: actionId);
        }
      } catch (_) {
        // Fall through to legacy plain-string notification id format.
      }
    }
    return NotificationTapTarget(notificationId: trimmed, actionId: actionId);
  }

  factory NotificationTapTarget.fromMap(
    Map<String, dynamic> data, {
    String? actionId,
  }) {
    String? str(String key) {
      final raw = data[key]?.toString().trim();
      return (raw == null || raw.isEmpty) ? null : raw;
    }

    return NotificationTapTarget(
      notificationId: str('notification_id') ?? str('id'),
      eventType: str('event_type') ?? str('reference_type'),
      requestId: str('request_id') ?? str('purchase_id') ?? str('reference_id'),
      referenceType: str('reference_type') ?? str('event_type'),
      referenceId: str('reference_id') ?? str('purchase_id') ?? str('request_id'),
      actionId: actionId ?? str('action_id'),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is NotificationTapTarget &&
        other.notificationId == notificationId &&
        other.eventType == eventType &&
        other.requestId == requestId &&
        other.referenceType == referenceType &&
        other.referenceId == referenceId &&
        other.actionId == actionId;
  }

  @override
  int get hashCode => Object.hash(
    notificationId,
    eventType,
    requestId,
    referenceType,
    referenceId,
    actionId,
  );
}

/// Maps a backend notification `reference_type` to an in-app route.
///
/// Only the reference types verified live on `GET /api/v1/notifications`:
/// `seed_purchase`, `booking_slot`, `farm_visit`, `grain_sale`, `transaction`,
/// `bank_change_request`. Unknown types resolve to null and fall back to the
/// Notifications screen.
class NotificationDestinationResolver {
  const NotificationDestinationResolver._();

  static const Map<String, String> _routeByReferenceType = {
    'seed_purchase': 'seed-purchase',
    'booking_slot': 'booking-slot',
    'farm_visit': 'farm-visits',
    'crop': 'farm-visits',
    'grain_sale': 'grain-sales',
    'transaction': 'billing',
    'bank_change_request': 'all-farmers',
    'user': 'all-farmers',
    'farmer': 'all-farmers',
    'warehouse': 'warehouse',
  };

  static String? routeFor(String? referenceType) {
    if (referenceType == null || referenceType.isEmpty) return null;
    return _routeByReferenceType[referenceType];
  }

  static String resolveRoute(NotificationItem item, {required bool isAdmin}) {
    return resolveReferenceType(item.referenceType, isAdmin: isAdmin);
  }

  static String resolveTargetRoute(
    NotificationTapTarget target, {
    required bool isAdmin,
  }) {
    return resolveReferenceType(
      target.referenceType ?? target.eventType,
      isAdmin: isAdmin,
    );
  }

  static String resolveReferenceType(
    String? referenceType, {
    required bool isAdmin,
  }) {
    final route = routeFor(referenceType);
    if (route == null) return NavDestination.notifications.id;
    final destination = NavDestination.fromId(route);
    if (destination.adminOnly && !isAdmin) {
      return NavDestination.notifications.id;
    }
    return route;
  }
}

/// Carries a tapped/launched notification from the platform layer to the
/// mounted navigation shell (or queues it across login when signed out).
class NotificationTapBridge {
  const NotificationTapBridge._();

  static bool _isDispatching = false;
  static bool get isDispatching => _isDispatching;

  /// Set when a notification is tapped; kept in sync with [pendingTarget] for
  /// backwards compatibility with existing shell tests.
  static final ValueNotifier<String?> pendingNotificationId =
      ValueNotifier<String?>(null);

  /// Structured deep-link target carrying event_type + request_id + action.
  static final ValueNotifier<NotificationTapTarget?> pendingTarget =
      ValueNotifier<NotificationTapTarget?>(null);

  static void dispatchTarget(NotificationTapTarget target) {
    _isDispatching = true;
    try {
      pendingNotificationId.value = target.effectiveNotificationKey;
    } finally {
      _isDispatching = false;
    }
    pendingTarget.value = target;
  }

  static void clear() {
    _isDispatching = true;
    try {
      pendingNotificationId.value = null;
    } finally {
      _isDispatching = false;
    }
    pendingTarget.value = null;
  }
}

/// Platform-facing system (Android) notification layer.
///
/// Implementations must never throw: system popups are an enhancement on top
/// of the in-app feed, and a missing platform channel (unit tests, unsupported
/// platform) must never break notification ingestion.
abstract class SystemNotificationService {
  /// Prepares the plugin (initialization + Android channels creation).
  Future<void> initialize();

  /// Shows the Android system popup for a real backend notification.
  Future<void> show({required NotificationItem item});

  /// Whether system notifications are currently enabled for this app.
  Future<bool> areNotificationsEnabled();

  /// Requests POST_NOTIFICATIONS at most once per install (Android 13+).
  /// Never re-prompts after the first attempt; denial leaves the in-app
  /// feed fully functional.
  Future<void> ensurePermissionRequested();

  /// Registers the foreground tap callback (notification id).
  void setTapHandler(void Function(String notificationId) handler);

  /// Returns the notification id that launched this app (terminated-state
  /// tap), or null when the app was not launched from a notification.
  Future<String?> pendingLaunchNotificationId();
}

/// Default no-op service: used in unit tests and unsupported platforms.
class NoopSystemNotificationService implements SystemNotificationService {
  @override
  Future<void> initialize() async {}

  @override
  Future<void> show({required NotificationItem item}) async {}

  @override
  Future<bool> areNotificationsEnabled() async => false;

  @override
  Future<void> ensurePermissionRequested() async {}

  @override
  void setTapHandler(void Function(String notificationId) handler) {}

  @override
  Future<String?> pendingLaunchNotificationId() async => null;
}

/// Real implementation backed by `flutter_local_notifications`.
///
/// Supports:
/// - `agriflow_alerts` (`AgriFlow Alerts`) high-importance channel with sound,
///   heads-up banner, monochrome leaf icon (`ic_stat_agriflow_leaf`), and
///   native `Review request` action button for bank details update alerts.
/// - `agriflow_business_events` (`Business events`) channel for legacy SSE
///   business notifications.
/// - Cross-isolate deduplication (FCM background/foreground + SSE polling) via
///   deterministic notification IDs and SharedPreferences key tracking.
class LocalSystemNotificationService implements SystemNotificationService {
  static const String alertsChannelId = 'agriflow_alerts';
  static const String alertsChannelName = 'AgriFlow Alerts';
  static const String alertsChannelDescription =
      'Operational alerts requiring admin review, including bank details update requests.';

  static const String channelId = 'agriflow_business_events';
  static const String channelName = 'Business events';
  static const String channelDescription =
      'Real-time business event notifications (bookings, seed purchases, '
      'farm visits, grain sales, payments).';

  static const String reviewRequestActionId = 'review_request';
  static const String _leafIcon = '@drawable/ic_stat_agriflow_leaf';
  static const String _permissionAskedKey = 'agriflow_post_notifications_asked';
  static const String _presentedKeysPref = 'agriflow_presented_push_keys';
  static const int _maxPresentedHistory = 100;

  final FlutterLocalNotificationsPlugin _plugin;

  bool _initialized = false;
  void Function(String notificationId)? _onTap;
  void Function(NotificationTapTarget target)? _onStructuredTap;

  LocalSystemNotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  void setStructuredTapHandler(void Function(NotificationTapTarget target) handler) {
    _onStructuredTap = handler;
  }

  @override
  Future<void> initialize() async {
    if (_initialized) return;
    try {
      const androidInit = AndroidInitializationSettings(_leafIcon);
      const settings = InitializationSettings(
        android: androidInit,
        iOS: DarwinInitializationSettings(),
      );
      await _plugin.initialize(
        settings: settings,
        onDidReceiveNotificationResponse: (response) {
          final payload = response.payload;
          if (payload == null || payload.isEmpty) return;
          final target = NotificationTapTarget.fromPayload(
            payload,
            actionId: response.actionId,
          );
          _onTap?.call(target.effectiveNotificationKey);
          _onStructuredTap?.call(target);
          NotificationTapBridge.dispatchTarget(target);
        },
      );
      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          alertsChannelId,
          alertsChannelName,
          description: alertsChannelDescription,
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
          showBadge: true,
        ),
      );
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          'high_importance_channel',
          'High Importance Alerts',
          description: alertsChannelDescription,
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
          showBadge: true,
        ),
      );
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          channelId,
          channelName,
          description: channelDescription,
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
          showBadge: true,
        ),
      );
      _initialized = true;
    } catch (_) {
      // Platform channel unavailable (unit tests / unsupported platform).
    }
  }

  @override
  Future<void> show({required NotificationItem item}) async {
    final isBankRequest = item.referenceType == 'bank_change_request';
    final data = <String, dynamic>{
      'notification_id': item.id,
      'title': isBankRequest ? 'Bank details update request' : item.title,
      'body': isBankRequest
          ? 'A farmer submitted a request. Review it in AgriFlow.'
          : item.message,
      'type': item.type.name,
      if (item.referenceType != null) 'reference_type': item.referenceType,
      if (item.referenceId != null) 'reference_id': item.referenceId,
      if (isBankRequest) ...{
        'event_type': 'bank_change_request',
        if (item.referenceId != null) 'request_id': item.referenceId,
      },
    };
    await showFromPushData(data);
  }

  /// Displays a notification from a push or SSE payload map while enforcing
  /// single-delivery deduplication across foreground, background, and SSE.
  Future<bool> showFromPushData(
    Map<String, dynamic> data, {
    bool isBackgroundIsolate = false,
  }) async {
    try {
      await initialize();

      final target = NotificationTapTarget.fromMap(data);
      final isBankRequest = target.isBankChangeRequest;
      final dedupKeys = _dedupKeysFor(target);
      final shouldShow = await _claimDedupKeys(
        dedupKeys,
        reloadPrefs: isBackgroundIsolate,
      );
      if (!shouldShow) return false;

      final title = isBankRequest
          ? 'Bank details update request'
          : (data['title']?.toString().trim().isNotEmpty == true
                ? data['title'].toString().trim()
                : 'AgriFlow Admin');
      final body = isBankRequest
          ? 'A farmer submitted a request. Review it in AgriFlow.'
          : (data['body']?.toString().trim().isNotEmpty == true
                ? data['body'].toString().trim()
                : (data['message']?.toString() ?? ''));

      final incomingChannel = data['channel_id']?.toString().trim() ?? '';
      final useAlertsChannel =
          isBankRequest ||
          incomingChannel.isEmpty ||
          incomingChannel == alertsChannelId ||
          incomingChannel == 'high_importance_channel';
      final activeChannelId = useAlertsChannel ? alertsChannelId : channelId;
      final activeChannelName = useAlertsChannel
          ? alertsChannelName
          : channelName;
      final activeChannelDescription = useAlertsChannel
          ? alertsChannelDescription
          : channelDescription;

      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          activeChannelId,
          activeChannelName,
          channelDescription: activeChannelDescription,
          importance: Importance.max,
          priority: Priority.max,
          playSound: true,
          enableVibration: true,
          onlyAlertOnce: false,
          autoCancel: true,
          showWhen: true,
          icon: _leafIcon,
          // Keep native Android card surface styling aligned with system theme;
          // apply subtle AgriFlow tint on icon when appropriate.
          color: isBankRequest ? null : _colorForName(data['type']?.toString()),
          styleInformation: BigTextStyleInformation(body, contentTitle: title),
          actions: isBankRequest
              ? const <AndroidNotificationAction>[
                  AndroidNotificationAction(
                    reviewRequestActionId,
                    'Review request',
                    showsUserInterface: true,
                    cancelNotification: true,
                  ),
                ]
              : null,
        ),
      );

      final notificationIntId = stableIdFor(
        dedupKeys.isNotEmpty ? dedupKeys.first : target.effectiveNotificationKey,
      );
      await _plugin.show(
        id: notificationIntId,
        title: title,
        body: body,
        notificationDetails: details,
        payload: target.toPayloadJson(),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Resolves the structured launch target when the app was cold-started from
  /// either the notification body or the native `Review request` action.
  Future<NotificationTapTarget?> pendingLaunchTapTarget() async {
    try {
      final details = await _plugin.getNotificationAppLaunchDetails();
      if (details == null || !details.didNotificationLaunchApp) return null;
      final response = details.notificationResponse;
      final payload = response?.payload;
      if (payload == null || payload.isEmpty) return null;
      return NotificationTapTarget.fromPayload(
        payload,
        actionId: response?.actionId,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> areNotificationsEnabled() async {
    try {
      final enabled = await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.areNotificationsEnabled();
      return enabled ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> ensurePermissionRequested() async {
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android == null) return;
      if (await android.areNotificationsEnabled() ?? false) return;

      final prefs = await SharedPreferences.getInstance();
      final asked = prefs.getBool(_permissionAskedKey) ?? false;
      if (asked) return;
      await prefs.setBool(_permissionAskedKey, true);
      await android.requestNotificationsPermission();
    } catch (_) {
      // Not on Android / plugin unavailable — in-app feed unaffected.
    }
  }

  @override
  void setTapHandler(void Function(String notificationId) handler) {
    _onTap = handler;
  }

  @override
  Future<String?> pendingLaunchNotificationId() async {
    final target = await pendingLaunchTapTarget();
    return target?.effectiveNotificationKey;
  }

  static List<String> _dedupKeysFor(NotificationTapTarget target) {
    final keys = <String>[];
    if (target.isBankChangeRequest && target.bankChangeRequestId != null) {
      keys.add('bank_change_request:${target.bankChangeRequestId}');
    }
    if (target.notificationId != null && target.notificationId!.isNotEmpty) {
      keys.add('notification:${target.notificationId}');
    }
    if (keys.isEmpty) {
      keys.add('payload:${target.toPayloadJson()}');
    }
    return keys;
  }

  static Future<bool> _claimDedupKeys(
    List<String> keys, {
    bool reloadPrefs = false,
  }) async {
    if (keys.isEmpty) return true;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (reloadPrefs) {
        await prefs.reload();
      }
      final existing = prefs.getStringList(_presentedKeysPref) ?? <String>[];
      for (final key in keys) {
        if (existing.contains(key)) {
          return false;
        }
      }
      final updated = <String>[...existing, ...keys];
      if (updated.length > _maxPresentedHistory) {
        updated.removeRange(0, updated.length - _maxPresentedHistory);
      }
      await prefs.setStringList(_presentedKeysPref, updated);
      return true;
    } catch (_) {
      return true;
    }
  }

  /// Clears stored push presentation keys on logout so subsequent sessions on
  /// the same device start cleanly without stale suppression state.
  static Future<void> clearPresentedHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_presentedKeysPref);
    } catch (_) {}
  }

  /// Stable across process restarts and isolates so repeated/concurrent deliveries
  /// update rather than stack Android notifications.
  static int stableIdFor(String key) {
    var hash = 0x811c9dc5; // FNV-1a 32-bit offset basis
    for (final unit in key.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash == 0 ? 1 : hash;
  }

  static Color _colorForName(String? typeName) {
    switch (typeName) {
      case 'success':
        return const Color(0xFF2E7D32);
      case 'warning':
        return const Color(0xFFB26A00);
      case 'error':
        return const Color(0xFFC62828);
      default:
        return const Color(0xFF0B3D6B);
    }
  }
}
