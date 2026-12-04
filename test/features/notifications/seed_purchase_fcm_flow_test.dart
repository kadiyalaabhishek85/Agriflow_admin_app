import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart' as http_testing;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:agriflow_admin/core/models/user_role.dart';
import 'package:agriflow_admin/core/network/api_client.dart';
import 'package:agriflow_admin/features/admin/presentation/admin_shell.dart';
import 'package:agriflow_admin/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:agriflow_admin/features/auth/domain/entities/auth_session.dart';
import 'package:agriflow_admin/features/auth/domain/entities/auth_user.dart';
import 'package:agriflow_admin/features/manager/presentation/manager_shell.dart';
import 'package:agriflow_admin/features/notifications/presentation/services/fcm_push_service.dart';
import 'package:agriflow_admin/features/notifications/presentation/services/system_notification_service.dart';
import 'package:agriflow_admin/features/seed_purchase/data/datasources/seed_purchase_remote_data_source.dart';
import 'package:agriflow_admin/features/seed_purchase/data/repositories/seed_purchase_repository_impl.dart';
import 'package:agriflow_admin/features/seed_purchase/presentation/controllers/seed_purchase_controller.dart';
import 'package:agriflow_admin/features/seed_purchase/presentation/screens/seed_purchase_screen.dart';
import 'package:agriflow_admin/features/seed_purchase/presentation/widgets/seed_purchase_detail_sheet.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    NotificationTapBridge.clear();
  });

  group('Stock purchase FCM payload & deep-link flow', () {
    test('NotificationTapTarget parses seed_purchase payload cleanly', () {
      final target = NotificationTapTarget.fromMap({
        'notification_id': 'note-sp-1',
        'event_type': 'seed_purchase',
        'reference_type': 'seed_purchase',
        'reference_id': 'sp-uuid-42',
        'purchase_id': 'sp-uuid-42',
        'review_required': 'true',
      });

      expect(target.isSeedPurchase, isTrue);
      expect(target.seedPurchaseId, 'sp-uuid-42');
      expect(target.notificationId, 'note-sp-1');
    });

    Future<ApiClient> createSeedPurchaseMockClient(String purchaseId) async {
      final mockHttp = http_testing.MockClient((request) async {
        final path = request.url.path;
        if (path.endsWith('/seed-purchases')) {
          return http.Response(
            jsonEncode({
              'data': [
                {
                  'id': purchaseId,
                  'farmer_id': 'f-1',
                  'seed_id': 's-1',
                  'quantity_kg': 25,
                  'price_per_kg': 80,
                  'total_amount': 2000,
                  'payment_status': 'pending',
                  'invoice_number': 'SP-20261204-0001',
                  'created_at': '2026-12-04T10:00:00Z',
                },
              ],
              'pagination': {
                'page': 1,
                'page_size': 20,
                'total_records': 1,
                'total_pages': 1,
              },
            }),
            200,
          );
        }
        if (path.endsWith('/farmers')) {
          return http.Response(
            jsonEncode({
              'data': [
                {'id': 'f-1', 'name': 'Ramesh Rao', 'phone': '9876543210'},
              ],
              'pagination': {'page': 1, 'page_size': 100, 'total_records': 1},
            }),
            200,
          );
        }
        if (path.endsWith('/seeds')) {
          return http.Response(
            jsonEncode({
              'data': [
                {'id': 's-1', 'name': 'Cotton Hybrid', 'variety': 'BG-II'},
              ],
            }),
            200,
          );
        }
        if (path.endsWith('/notifications')) {
          return http.Response(
            jsonEncode({
              'data': [
                {
                  'id': 'note-sp-1',
                  'title': 'New stock purchase',
                  'message':
                      'A farmer submitted a stock purchase. Review required. Tap to view.',
                  'type': 'info',
                  'is_read': false,
                  'reference_type': 'seed_purchase',
                  'reference_id': purchaseId,
                  'created_at': '2026-12-04T10:00:00Z',
                },
              ],
              'pagination': {'page': 1, 'page_size': 20, 'total': 1},
            }),
            200,
          );
        }
        return http.Response(jsonEncode({'data': []}), 200);
      });

      final prefs = await SharedPreferences.getInstance();
      final localDs = SharedPreferencesAuthLocalDataSource(prefs);
      return ApiClient(
        baseUrl: 'https://agriflow-backend-760e.onrender.com',
        httpClient: mockHttp,
        localDataSource: localDs,
      );
    }

    testWidgets(
      'AdminShell opens exact SeedPurchaseDetailSheet on cold-start or background notification tap',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        const purchaseId = 'sp-admin-99';
        final apiClient = await createSeedPurchaseMockClient(purchaseId);
        final spController = SeedPurchaseController(
          repository: SeedPurchaseRepositoryImpl(
            remoteDataSource: SeedPurchaseRemoteDataSourceImpl(
              apiClient: apiClient,
            ),
          ),
          accessToken: 'admin-token',
        );
        addTearDown(spController.dispose);

        const adminSession = AuthSession(
          accessToken: 'admin-token',
          refreshToken: 'admin-refresh',
          user: AuthUser(
            id: 'admin-1',
            name: 'Super Admin',
            phone: '9999900000',
            role: UserRole.superAdmin,
          ),
        );

        NotificationTapBridge.dispatchTarget(
          const NotificationTapTarget(
            notificationId: 'note-sp-1',
            eventType: 'seed_purchase',
            referenceType: 'seed_purchase',
            referenceId: purchaseId,
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: AdminShell(
              session: adminSession,
              apiClient: apiClient,
              seedPurchaseController: spController,
              pushMessaging: NoopPushMessagingService(),
              onLogout: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(SeedPurchaseScreen), findsOneWidget);
        expect(find.byType(SeedPurchaseDetailSheet), findsOneWidget);
        expect(find.text('SP-20261204-0001'), findsWidgets);
      },
    );

    testWidgets(
      'ManagerShell opens exact SeedPurchaseDetailSheet when tapping seed_purchase notification',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        const purchaseId = 'sp-mgr-88';
        final apiClient = await createSeedPurchaseMockClient(purchaseId);
        final spController = SeedPurchaseController(
          repository: SeedPurchaseRepositoryImpl(
            remoteDataSource: SeedPurchaseRemoteDataSourceImpl(
              apiClient: apiClient,
            ),
          ),
          accessToken: 'mgr-token',
        );
        addTearDown(spController.dispose);

        const mgrSession = AuthSession(
          accessToken: 'mgr-token',
          refreshToken: 'mgr-refresh',
          user: AuthUser(
            id: 'mgr-1',
            name: 'Warehouse Manager',
            phone: '8888800000',
            role: UserRole.manager,
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: ManagerShell(
              session: mgrSession,
              apiClient: apiClient,
              seedPurchaseController: spController,
              pushMessaging: NoopPushMessagingService(),
              onLogout: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        NotificationTapBridge.dispatchTarget(
          const NotificationTapTarget(
            notificationId: 'note-sp-1',
            eventType: 'seed_purchase',
            referenceType: 'seed_purchase',
            referenceId: purchaseId,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(SeedPurchaseScreen), findsOneWidget);
        expect(find.byType(SeedPurchaseDetailSheet), findsOneWidget);
        expect(find.text('SP-20261204-0001'), findsWidgets);
      },
    );
  });
}
