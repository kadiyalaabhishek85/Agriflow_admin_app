import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart' as http_testing;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:agriflow_admin/app.dart';
import 'package:agriflow_admin/core/models/user_role.dart';
import 'package:agriflow_admin/core/network/api_client.dart';
import 'package:agriflow_admin/features/admin/presentation/admin_shell.dart';
import 'package:agriflow_admin/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:agriflow_admin/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:agriflow_admin/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:agriflow_admin/features/auth/domain/entities/auth_session.dart';
import 'package:agriflow_admin/features/auth/domain/entities/auth_user.dart';
import 'package:agriflow_admin/features/auth/presentation/controllers/auth_controller.dart';
import 'package:agriflow_admin/features/farmers/data/datasources/farmer_remote_data_source.dart';
import 'package:agriflow_admin/features/farmers/data/repositories/farmer_repository_impl.dart';
import 'package:agriflow_admin/features/farmers/presentation/controllers/farmer_controller.dart';
import 'package:agriflow_admin/features/farmers/presentation/screens/farmer_screen.dart';
import 'package:agriflow_admin/features/farmers/presentation/widgets/bank_change_requests_sheet.dart';
import 'package:agriflow_admin/features/manager/presentation/manager_shell.dart';
import 'package:agriflow_admin/features/notifications/presentation/screens/notification_screen.dart';
import 'package:agriflow_admin/features/notifications/presentation/services/fcm_push_service.dart';
import 'package:agriflow_admin/features/notifications/presentation/services/system_notification_service.dart';

class _RecordingPushService implements PushMessagingService {
  final List<String> authenticatedUsers = [];
  int logoutCount = 0;
  String? token = 'fcm-test-device-token-1234567890';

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
  }) async {
    authenticatedUsers.add(userId);
  }

  @override
  Future<void> onUserLoggedOut() async {
    logoutCount++;
  }

  @override
  Future<String?> getCurrentToken() async => token;
}

class _FakePopupService implements SystemNotificationService {
  @override
  Future<bool> areNotificationsEnabled() async => true;

  @override
  Future<void> ensurePermissionRequested() async {}

  @override
  Future<void> initialize() async {}

  @override
  Future<String?> pendingLaunchNotificationId() async => null;

  @override
  void setTapHandler(void Function(String notificationId) handler) {}

  @override
  Future<void> show({required item}) async {}
}

void _usePhoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(412, 860);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

AuthSession _session(UserRole role) => AuthSession(
  accessToken: 'access-tok',
  refreshToken: 'refresh-tok',
  user: AuthUser(
    id: role.isAdmin ? 'admin-1' : 'mgr-1',
    name: role.isAdmin ? 'Super Admin' : 'Field Manager',
    phone: '9999900000',
    role: role,
  ),
);

http_testing.MockClient _mockAdminApi({
  String requestStatus = 'pending',
  bool requestExists = true,
  bool forbidSingleGet = false,
  void Function(Map<String, dynamic> body)? onLogoutBody,
}) {
  const reqId = 'req-bank-123';
  const farmerId = 'farmer-uuid-11112222';
  return http_testing.MockClient((request) async {
    final p = request.url.path;
    if (request.method == 'POST' && p.endsWith('/auth/login')) {
      return http.Response(
        jsonEncode({
          'data': {
            'access_token': 'access-tok',
            'refresh_token': 'refresh-tok',
            'user': {
              'id': 'admin-1',
              'name': 'Super Admin',
              'phone': '9999900000',
              'role': 'super_admin',
            },
          },
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    }
    if (request.method == 'POST' && p.endsWith('/auth/logout')) {
      if (onLogoutBody != null && request.body.isNotEmpty) {
        onLogoutBody(jsonDecode(request.body) as Map<String, dynamic>);
      }
      return http.Response('{"message":"Logged out"}', 200);
    }
    if (p.endsWith('/farmers/bank-change-requests/$reqId')) {
      if (forbidSingleGet) {
        return http.Response(
          '{"error":{"message":"Missing permission: bank_change.review"}}',
          403,
        );
      }
      if (!requestExists) {
        return http.Response(
          '{"error":{"message":"Bank change request not found"}}',
          404,
        );
      }
      return http.Response(
        jsonEncode({
          'data': {
            'id': reqId,
            'farmer_id': farmerId,
            'bank_name': 'SBI Bank',
            'account_number': '****5678',
            'ifsc_code': 'SBIN0001234',
            'status': requestStatus,
            'requested_at': '2026-12-03T10:00:00Z',
          },
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    }
    if (p.endsWith('/farmers/bank-change-requests')) {
      return http.Response(
        jsonEncode({
          'data': requestExists
              ? [
                  {
                    'id': reqId,
                    'farmer_id': farmerId,
                    'bank_name': 'SBI Bank',
                    'account_number': '****5678',
                    'ifsc_code': 'SBIN0001234',
                    'status': requestStatus,
                    'requested_at': '2026-12-03T10:00:00Z',
                  },
                ]
              : [],
          'pagination': {
            'page': 1,
            'page_size': 50,
            'total': requestExists ? 1 : 0,
            'total_pages': requestExists ? 1 : 0,
          },
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    }
    if (p.endsWith('/farmers')) {
      return http.Response(
        jsonEncode({
          'data': [
            {
              'id': farmerId,
              'name': 'Ramesh Kumar',
              'phone': '9888811111',
              'status': 'active',
              'created_at': '2026-12-01T10:00:00Z',
            },
          ],
          'pagination': {
            'page': 1,
            'page_size': 100,
            'total': 1,
            'total_pages': 1,
          },
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    }
    if (p.endsWith('/notifications/unread-count')) {
      return http.Response('{"data":{"unread_count":0}}', 200);
    }
    if (p.endsWith('/notifications')) {
      return http.Response('{"data":[]}', 200);
    }
    if (p.endsWith('/admin/dashboard') || p.endsWith('/manager/dashboard')) {
      return http.Response('{"data":{}}', 200);
    }
    return http.Response('{"data":[]}', 200);
  });
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    NotificationTapBridge.clear();
  });

  tearDown(() {
    NotificationTapBridge.clear();
  });

  test('NotificationTapTarget parses FCM JSON payload, action id, and legacy strings', () {
    final jsonTarget = NotificationTapTarget.fromPayload(
      jsonEncode({
        'notification_id': 'notif-1',
        'event_type': 'bank_change_request',
        'request_id': 'req-bank-123',
      }),
      actionId: LocalSystemNotificationService.reviewRequestActionId,
    );
    expect(jsonTarget.isBankChangeRequest, isTrue);
    expect(jsonTarget.bankChangeRequestId, 'req-bank-123');
    expect(jsonTarget.notificationId, 'notif-1');
    expect(jsonTarget.actionId, 'review_request');

    final legacy = NotificationTapTarget.fromPayload('notif-seed-1');
    expect(legacy.isBankChangeRequest, isFalse);
    expect(legacy.notificationId, 'notif-seed-1');
    expect(legacy.effectiveNotificationKey, 'notif-seed-1');
  });

  test('LocalSystemNotificationService deduplicates same bank change request across push & SSE', () async {
    final service = LocalSystemNotificationService();
    final first = await service.showFromPushData({
      'event_type': 'bank_change_request',
      'request_id': 'req-dedup-1',
      'notification_id': 'notif-dedup-1',
    });
    // Platform channel is absent in Flutter test VM, so showFromPushData catches
    // safely after claiming the dedup key; the second call returns false immediately.
    final second = await service.showFromPushData({
      'event_type': 'bank_change_request',
      'request_id': 'req-dedup-1',
      'notification_id': 'notif-dedup-1',
    });
    expect(first, isA<bool>());
    expect(second, isFalse);

    await LocalSystemNotificationService.clearPresentedHistory();
  });

  testWidgets(
    'Notification / Review request tap opens matching request in BankChangeRequestsSheet for Admin',
    (tester) async {
      _usePhoneViewport(tester);
      final mockClient = _mockAdminApi();
      final push = _RecordingPushService();
      final farmerController = FarmerController(
        repository: FarmerRepositoryImpl(
          remoteDataSource: FastApiFarmerRemoteDataSource(client: mockClient),
        ),
        accessToken: 'access-tok',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: AdminShell(
            session: _session(UserRole.admin),
            onLogout: () {},
            farmerController: farmerController,
            systemNotifications: _FakePopupService(),
            pushMessaging: push,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(push.authenticatedUsers, ['admin-1']);

      NotificationTapBridge.dispatchTarget(
        const NotificationTapTarget(
          notificationId: 'notif-1',
          eventType: 'bank_change_request',
          requestId: 'req-bank-123',
          actionId: LocalSystemNotificationService.reviewRequestActionId,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(FarmerScreen), findsOneWidget);
      expect(find.byType(BankChangeRequestsSheet), findsOneWidget);
      expect(find.byKey(const Key('highlighted_bank_request_card')), findsOneWidget);
      expect(find.text('Bank Change Requests'), findsOneWidget);
      expect(NotificationTapBridge.pendingTarget.value, isNull);

      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'Already-reviewed and gone requests show clear message and keep review list usable',
    (tester) async {
      _usePhoneViewport(tester);
      final reviewedController = FarmerController(
        repository: FarmerRepositoryImpl(
          remoteDataSource: FastApiFarmerRemoteDataSource(
            client: _mockAdminApi(requestStatus: 'approved'),
          ),
        ),
        accessToken: 'access-tok',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: FarmerScreen(
            controller: reviewedController,
            onBack: () {},
            initialBankChangeRequestId: 'req-bank-123',
            bankChangeRequestNonce: 1,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('bank_requests_info')), findsOneWidget);
      expect(
        find.textContaining('already been approved'),
        findsOneWidget,
      );

      final goneController = FarmerController(
        repository: FarmerRepositoryImpl(
          remoteDataSource: FastApiFarmerRemoteDataSource(
            client: _mockAdminApi(requestExists: false),
          ),
        ),
        accessToken: 'access-tok',
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        MaterialApp(
          home: FarmerScreen(
            key: const ValueKey('gone-farmer-screen'),
            controller: goneController,
            onBack: () {},
            initialBankChangeRequestId: 'req-bank-123',
            bankChangeRequestNonce: 1,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('bank_requests_info')), findsOneWidget);
      expect(find.textContaining('no longer available'), findsOneWidget);
      expect(find.text('No bank change requests'), findsOneWidget);

      reviewedController.dispose();
      goneController.dispose();
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'Manager tapping bank_change_request sees clear permission message and cannot open review sheet',
    (tester) async {
      _usePhoneViewport(tester);
      final push = _RecordingPushService();

      await tester.pumpWidget(
        MaterialApp(
          home: ManagerShell(
            session: _session(UserRole.manager),
            onLogout: () {},
            systemNotifications: _FakePopupService(),
            pushMessaging: push,
          ),
        ),
      );
      await tester.pumpAndSettle();

      NotificationTapBridge.dispatchTarget(
        const NotificationTapTarget(
          notificationId: 'notif-1',
          eventType: 'bank_change_request',
          requestId: 'req-bank-123',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(BankChangeRequestsSheet), findsNothing);
      expect(find.byType(NotificationScreen), findsOneWidget);
      expect(
        find.textContaining('do not have permission to review bank details'),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'Logged-out pending notification tap continues to Admin review request after sign-in, and logout removes token',
    (tester) async {
      _usePhoneViewport(tester);
      final prefs = await SharedPreferences.getInstance();
      final logoutBodies = <Map<String, dynamic>>[];
      final mockClient = _mockAdminApi(onLogoutBody: logoutBodies.add);
      final push = _RecordingPushService();

      final localDataSource = SharedPreferencesAuthLocalDataSource(prefs);
      final authRepo = AuthRepositoryImpl(
        localDataSource: localDataSource,
        remoteDataSource: FastApiAuthRemoteDataSource(client: mockClient),
        readFcmToken: () => push.getCurrentToken(),
        onBeforeSessionCleared: () => push.onUserLoggedOut(),
      );
      final authController = AuthController(repository: authRepo);

      // Simulate notification tapped BEFORE user signed in.
      NotificationTapBridge.dispatchTarget(
        const NotificationTapTarget(
          notificationId: 'notif-cold-1',
          eventType: 'bank_change_request',
          requestId: 'req-bank-123',
          actionId: LocalSystemNotificationService.reviewRequestActionId,
        ),
      );

      await tester.pumpWidget(
        AgriFlowApp(
          authController: authController,
          localDataSource: localDataSource,
          systemNotifications: _FakePopupService(),
          pushMessaging: push,
        ),
      );
      await tester.pumpAndSettle();

      // User logs in -> pending tap should immediately route to AdminShell -> Farmers -> BankChangeRequestsSheet
      final ok = await authController.login(
        phone: '9999900000',
        password: 'password123',
      );
      expect(ok, isTrue);
      await tester.pumpAndSettle();

      expect(find.byType(AdminShell), findsOneWidget);
      expect(find.byType(FarmerScreen), findsOneWidget);

      await authController.logout();
      await tester.pumpAndSettle();

      expect(push.logoutCount, 1);
      expect(logoutBodies.single['fcm_token'], 'fcm-test-device-token-1234567890');
    },
  );
}
