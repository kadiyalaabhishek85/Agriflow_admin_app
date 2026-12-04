import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agriflow_admin/core/constants/app_colors.dart';
import 'package:agriflow_admin/core/models/user_role.dart';
import 'package:agriflow_admin/core/navigation/nav_destination.dart';
import 'package:agriflow_admin/features/admin/presentation/admin_shell.dart';
import 'package:agriflow_admin/features/billing/domain/entities/billing_metrics.dart';
import 'package:agriflow_admin/features/billing/domain/entities/billing_pagination.dart';
import 'package:agriflow_admin/features/billing/domain/entities/billing_transaction_item.dart';
import 'package:agriflow_admin/features/billing/domain/repositories/billing_repository.dart';
import 'package:agriflow_admin/features/billing/presentation/controllers/billing_controller.dart';
import 'package:agriflow_admin/features/billing/presentation/screens/billing_screen.dart';
import 'package:agriflow_admin/features/booking_slot/domain/entities/booking_item.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:agriflow_admin/features/admin/dashboard/domain/entities/admin_dashboard_data.dart';
import 'package:agriflow_admin/features/admin/dashboard/domain/repositories/admin_dashboard_repository.dart';
import 'package:agriflow_admin/features/admin/dashboard/presentation/controllers/admin_dashboard_controller.dart';
import 'package:agriflow_admin/features/admin/dashboard/presentation/screens/admin_dashboard_view.dart';
import 'package:agriflow_admin/features/auth/domain/entities/auth_session.dart';
import 'package:agriflow_admin/features/auth/domain/entities/auth_user.dart';
import 'package:agriflow_admin/features/dashboard/shared/presentation/widgets/dashboard_chart_card.dart';
import 'package:agriflow_admin/features/dashboard/shared/presentation/widgets/dashboard_mandi_strip.dart';
import 'package:agriflow_admin/features/dashboard/shared/presentation/widgets/dashboard_metric_card.dart';
import 'package:agriflow_admin/features/dashboard/shared/presentation/widgets/dashboard_state_views.dart';
import 'package:agriflow_admin/features/dashboard/shared/presentation/widgets/dashboard_summary_strip.dart';

class _MockAdminDashboardRepository implements AdminDashboardRepository {
  AdminDashboardData? dataToReturn;
  Exception? errorToThrow;
  int getDashboardDataCallCount = 0;

  @override
  Future<AdminDashboardData> getAdminDashboard({
    required String accessToken,
  }) async {
    getDashboardDataCallCount++;
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    return dataToReturn!;
  }
}

class _QueuedAdminDashboardRepository implements AdminDashboardRepository {
  final List<Completer<AdminDashboardData>> requests = [];

  @override
  Future<AdminDashboardData> getAdminDashboard({required String accessToken}) {
    final request = Completer<AdminDashboardData>();
    requests.add(request);
    return request.future;
  }
}

AdminDashboardData _createSampleAdminData() {
  return const AdminDashboardData(
    totalFarmers: 9,
    activeFarmers: 9,
    pendingFarmerApprovals: 0,
    totalManagers: 5,
    activeBookings: 14,
    pendingGrainSales: 8,
    totalSeedStockKg: 169242.0,
    warehouseInventoryKg: 15503.4,
    procurementMtdKg: 100010949.24,
    revenueMtd: 165.0,
    procurementCostMtd: 0.0,
    profitMtd: 165.0,
    pendingPayments: 27,
    activeCrops: 23,
    visitsToday: 3,
    totalVisits: 15,
    activeWarehouses: 2,
    monthlyPoints: [
      MonthlyChartPoint(label: 'May', value: 25000),
      MonthlyChartPoint(label: 'Jun', value: 32000),
      MonthlyChartPoint(label: 'Jul', value: 41000),
    ],
    mandiRates: [
      MandiRateItem(
        cropType: 'Cotton',
        grade: 'Grade A',
        pricePerKg: 78.5,
        effectiveDate: '2026-09-23',
      ),
      MandiRateItem(
        cropType: 'Paddy',
        grade: 'Common',
        pricePerKg: 24.0,
        effectiveDate: '2026-09-23',
      ),
    ],
    recentAuditLogs: [
      AdminAuditItem(
        id: '1',
        action: 'SEED_PURCHASE_CREATED',
        userName: 'Admin User',
        details: 'Purchased 500kg Cotton seed',
      ),
      AdminAuditItem(
        id: '2',
        action: 'BOOKING_APPROVED',
        userName: 'Field Manager 1',
        details: 'Slot approved for Farmer #12',
      ),
    ],
  );
}

void main() {
  const testUser = AuthUser(
    id: '1',
    name: 'Super Admin',
    phone: '9999900000',
    role: UserRole.superAdmin,
    status: 'active',
  );

  const testSession = AuthSession(
    user: testUser,
    accessToken: 'test_admin_token',
    refreshToken: 'test_refresh_token',
  );

  group('AdminDashboardData Entity & Serialization Tests', () {
    test('Correctly parses full backend JSON response', () {
      final json = {
        'total_farmers': 9,
        'active_farmers': 9,
        'total_managers': 5,
        'active_bookings': 14,
        'pending_grain_sales': 8,
        'total_seed_stock_kg': '169242.00',
        'warehouse_inventory_kg': '15503.40',
        'procurement_mtd_kg': '100010949.24',
        'revenue_mtd': '165.00',
        'profit_mtd': '165.00',
        'pending_payments': 27,
        'active_crops': 23,
        'visits_today': 0,
      };

      final data = AdminDashboardData.fromJson(summaryJson: json);

      expect(data.totalFarmers, 9);
      expect(data.activeFarmers, 9);
      expect(data.totalManagers, 5);
      expect(data.activeBookings, 14);
      expect(data.pendingGrainSales, 8);
      expect(data.totalSeedStockKg, 169242.0);
      expect(data.warehouseInventoryKg, 15503.4);
      expect(data.procurementMtdKg, 100010949.24);
      expect(data.revenueMtd, 165.0);
      expect(data.profitMtd, 165.0);
      expect(data.pendingPayments, 27);
      expect(data.activeCrops, 23);
      expect(data.visitsToday, 0);
    });

    test(
      'Gracefully handles null or missing values with fallback defaults',
      () {
        final json = <String, dynamic>{};

        final data = AdminDashboardData.fromJson(summaryJson: json);

        expect(data.totalFarmers, 0);
        expect(data.totalSeedStockKg, 0.0);
        expect(data.procurementMtdKg, 0.0);
        expect(data.mandiRates, isEmpty);
        expect(data.recentAuditLogs, isEmpty);
      },
    );

    test('Parses AdminAuditItem with missing details or unparseable date', () {
      final logJson = {
        'id': 101,
        'action': 'LOGIN_SUCCESS',
        'actor_name': 'API Actor',
        'role': 'super_admin',
        'created_at': '2026-09-23T14:00:00Z',
      };

      final item = AdminAuditItem.fromJson(logJson);
      expect(item.id, '101');
      expect(item.action, 'LOGIN_SUCCESS');
      expect(item.userName, 'API Actor');
    });
  });

  group('AdminDashboardController State Transitions', () {
    late _MockAdminDashboardRepository mockRepo;
    late AdminDashboardController controller;

    setUp(() {
      mockRepo = _MockAdminDashboardRepository();
      controller = AdminDashboardController(
        repository: mockRepo,
        accessToken: testSession.accessToken,
      );
    });

    test('Initial state is initial and not loading', () {
      expect(controller.state.isInitial, isTrue);
      expect(controller.state.isLoading, isFalse);
      expect(controller.state.data, isNull);
    });

    test('loadDashboard() transitions through loading to success', () async {
      mockRepo.dataToReturn = _createSampleAdminData();

      final future = controller.loadDashboard();
      expect(controller.state.isLoading, isTrue);

      await future;

      expect(controller.state.isSuccess, isTrue);
      expect(controller.state.data, isNotNull);
      expect(controller.state.data!.totalFarmers, 9);
      expect(mockRepo.getDashboardDataCallCount, 1);
    });

    test(
      'loadDashboard() transitions to error on repository failure',
      () async {
        mockRepo.errorToThrow = Exception(
          'Failed to connect to FastAPI backend',
        );

        await controller.loadDashboard();

        expect(controller.state.isError, isTrue);
        expect(controller.state.errorMessage, contains('Failed to connect'));
      },
    );

    test('refreshDashboard() maintains data while refreshing', () async {
      mockRepo.dataToReturn = _createSampleAdminData();
      await controller.loadDashboard();

      expect(controller.state.isSuccess, isTrue);

      mockRepo.dataToReturn = const AdminDashboardData(
        totalFarmers: 10,
        activeFarmers: 9,
        pendingFarmerApprovals: 1,
        totalManagers: 5,
        activeBookings: 15,
        pendingGrainSales: 2,
        totalSeedStockKg: 170000,
        warehouseInventoryKg: 16000,
        procurementMtdKg: 2000,
        revenueMtd: 250,
        procurementCostMtd: 100,
        profitMtd: 150,
        pendingPayments: 1,
        activeCrops: 23,
        visitsToday: 3,
      );
      final refreshFuture = controller.refreshDashboard();
      expect(controller.state.isRefreshing, isTrue);
      expect(controller.state.data, isNotNull);

      await refreshFuture;

      expect(controller.state.isSuccess, isTrue);
      expect(mockRepo.getDashboardDataCallCount, 2);
      expect(controller.state.data!.totalFarmers, 10);
      expect(controller.state.data!.revenueMtd, 250);
      expect(controller.state.data!.activeBookings, 15);
    });

    test(
      'newer dashboard refresh wins when requests finish out of order',
      () async {
        final repository = _QueuedAdminDashboardRepository();
        final dashboardController = AdminDashboardController(
          repository: repository,
          accessToken: testSession.accessToken,
        );

        final initialRequest = dashboardController.loadDashboard();
        final newerRequest = dashboardController.refreshDashboard();
        final newestData = _createSampleAdminData();
        final staleData = const AdminDashboardData(
          totalFarmers: 1,
          activeFarmers: 1,
          pendingFarmerApprovals: 0,
          totalManagers: 1,
          activeBookings: 1,
          pendingGrainSales: 0,
          totalSeedStockKg: 1,
          warehouseInventoryKg: 1,
          procurementMtdKg: 1,
          revenueMtd: 1,
          procurementCostMtd: 0,
          profitMtd: 1,
          pendingPayments: 0,
          activeCrops: 1,
          visitsToday: 1,
        );

        repository.requests[1].complete(newestData);
        await newerRequest;
        repository.requests[0].complete(staleData);
        await initialRequest;

        expect(
          dashboardController.state.data!.totalFarmers,
          newestData.totalFarmers,
        );
        expect(
          dashboardController.state.data!.revenueMtd,
          newestData.revenueMtd,
        );
        dashboardController.dispose();
      },
    );
  });

  group('AdminDashboardView Widget & UI Rendering', () {
    late _MockAdminDashboardRepository mockRepo;
    late AdminDashboardController controller;

    setUp(() {
      mockRepo = _MockAdminDashboardRepository();
      controller = AdminDashboardController(
        repository: mockRepo,
        accessToken: testSession.accessToken,
      );
    });

    Widget createTestWidget({Size? screenSize}) {
      return MaterialApp(
        theme: ThemeData(scaffoldBackgroundColor: AppColors.background),
        home: MediaQuery(
          data: MediaQueryData(size: screenSize ?? const Size(412, 860)),
          child: Scaffold(
            body: AdminDashboardView(
              session: testSession,
              controller: controller,
              onTabSelected: (_) {},
              onNavigate: (_) {},
            ),
          ),
        ),
      );
    }

    testWidgets('Renders loading skeleton on initial load', (tester) async {
      mockRepo.dataToReturn = _createSampleAdminData();

      await tester.pumpWidget(createTestWidget());
      expect(find.byType(DashboardLoadingView), findsOneWidget);
    });

    testWidgets('Renders error view with retry action on failure', (
      tester,
    ) async {
      mockRepo.errorToThrow = Exception('Network error');
      await controller.loadDashboard();

      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      expect(find.byType(DashboardErrorView), findsOneWidget);
      expect(find.text('Try Again'), findsOneWidget);

      // Tap retry with fixed mock
      mockRepo.errorToThrow = null;
      mockRepo.dataToReturn = _createSampleAdminData();

      await tester.tap(find.text('Try Again'));
      await tester.pumpAndSettle();

      expect(find.byType(DashboardErrorView), findsNothing);
      expect(find.byType(DashboardSummaryStrip), findsOneWidget);
    });

    testWidgets('Renders complete Admin dashboard layout with all sections', (
      tester,
    ) async {
      mockRepo.dataToReturn = _createSampleAdminData();
      await controller.loadDashboard();

      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      // 1. Header greeting
      expect(find.textContaining('Super Admin'), findsOneWidget);
      expect(find.text('SUPER ADMIN'), findsOneWidget);

      // 2. Summary strip
      expect(find.byType(DashboardSummaryStrip), findsOneWidget);
      expect(find.text('MTD Seed Revenue'), findsOneWidget);

      // 3. KPI Stat Cards
      expect(find.byType(DashboardMetricCard), findsWidgets);
      expect(find.text('Total Farmers'), findsOneWidget);
      expect(find.text('Active Bookings'), findsOneWidget);
      expect(find.text('Total Seed Stock'), findsOneWidget);
      expect(find.text('Warehouse Stock'), findsOneWidget);
      expect(find.text('Pending Sales'), findsOneWidget);
      expect(find.text('Pending Payments'), findsOneWidget);
      expect(find.text('● Needs Attention'), findsOneWidget);

      // 4. Mandi Rates Strip
      expect(find.byType(DashboardMandiStrip), findsOneWidget);
      expect(find.text('Live Mandi Rates'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(DashboardMandiStrip),
          matching: find.text('View all'),
        ),
        findsOneWidget,
      );
      expect(find.text('Cotton'), findsOneWidget);
      expect(find.text('Paddy'), findsOneWidget);

      // 5. Monthly Trend Chart
      expect(find.byType(DashboardChartCard), findsOneWidget);
      expect(find.text('Monthly Revenue Trend'), findsOneWidget);

      // 6. Quick Action Cards
      expect(find.text('Quick Actions'), findsOneWidget);
      expect(find.text('Seed Purchase'), findsOneWidget);
      expect(find.text('Booking Slot'), findsOneWidget);
      expect(find.text('Farm Visit'), findsOneWidget);
      expect(find.text('Grain Sale'), findsOneWidget);

      // 7. Recent Activity Audit Logs
      expect(find.text('Recent Activity'), findsOneWidget);
      expect(find.text('Purchased 500kg Cotton seed'), findsOneWidget);
      expect(find.text('Slot approved for Farmer #12'), findsOneWidget);
    });

    testWidgets(
      'Zero RenderFlex overflows across diverse Android screen sizes',
      (tester) async {
        mockRepo.dataToReturn = _createSampleAdminData();
        await controller.loadDashboard();

        final screenSizes = [
          const Size(320, 568), // Small compact screen
          const Size(360, 640), // Standard Android
          const Size(412, 860), // Modern Android standard
          const Size(412, 960), // Tall Android device
        ];

        for (final size in screenSizes) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);

          await tester.pumpWidget(createTestWidget(screenSize: size));
          await tester.pumpAndSettle();

          // Verify no overflow exception was thrown
          expect(
            tester.takeException(),
            isNull,
            reason: 'Overflow occurred on size $size',
          );
          expect(find.byType(AdminDashboardView), findsOneWidget);
        }
      },
    );

    testWidgets('Surfaces section warnings and triggers View all navigation', (
      tester,
    ) async {
      mockRepo.dataToReturn = AdminDashboardData(
        totalFarmers: 10,
        activeFarmers: 8,
        pendingFarmerApprovals: 2,
        totalManagers: 3,
        activeBookings: 4,
        pendingGrainSales: 1,
        totalSeedStockKg: 500,
        warehouseInventoryKg: 200,
        procurementMtdKg: 150,
        revenueMtd: 88,
        procurementCostMtd: 0,
        profitMtd: 88,
        pendingPayments: 2,
        activeCrops: 5,
        visitsToday: 0,
        visitsFetchFailed: true,
        warehousesFetchFailed: true,
        sectionWarnings: const [
          'Mandi rates unavailable',
          'Farm visits count unavailable',
        ],
        mandiRates: const [
          MandiRateItem(
            cropType: 'Wheat',
            grade: 'A',
            pricePerKg: 25,
            effectiveDate: '2026-11-26',
          ),
        ],
      );
      await controller.loadDashboard();

      String? navigatedRoute;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AdminDashboardView(
              session: testSession,
              controller: controller,
              onTabSelected: (_) {},
              onNavigate: (r) => navigatedRoute = r,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Some dashboard sections failed to load'),
        findsOneWidget,
      );
      expect(find.text('—'), findsOneWidget);
      expect(find.text('Hub count unavailable'), findsOneWidget);
      expect(
        find.text('150 kg procured · 4 active bookings · 1 pending sales'),
        findsOneWidget,
      );
      expect(find.text('● Data Incomplete'), findsOneWidget);

      await tester.ensureVisible(find.text('View all'));
      await tester.tap(find.text('View all'));
      expect(navigatedRoute, NavDestination.marketRates.id);
    });

    testWidgets('Tapping Total Seed Stock opens Seeds Inventory', (
      tester,
    ) async {
      mockRepo.dataToReturn = _createSampleAdminData();
      await controller.loadDashboard();

      String? navigatedRoute;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AdminDashboardView(
              session: testSession,
              controller: controller,
              onTabSelected: (_) {},
              onNavigate: (route) => navigatedRoute = route,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Total Seed Stock'));

      expect(navigatedRoute, NavDestination.seedsInventory.id);
    });
  });

  group('Audit model parsing fixes', () {
    test(
      'AdminAuditItem falls back to entity_type and new_value when details is null',
      () {
        final item = AdminAuditItem.fromJson({
          'id': '1',
          'action': 'farmer.create',
          'entity_type': 'user',
          'details': null,
          'new_value': {'status': 'active'},
        });
        expect(item.details, 'user · status: active');
      },
    );

    test('BookingItem parses optional slot_time from backend JSON', () {
      final booking = BookingItem.fromJson({
        'id': 'b1',
        'farmer_id': 'f1',
        'warehouse_id': 'w1',
        'booking_date': '2026-11-28',
        'slot_time': '09:00 AM - 12:00 PM',
        'grain_type': 'Paddy',
        'quantity_kg': 250,
        'status': 'confirmed',
      });
      expect(booking.enrichedSlotTime, '09:00 AM - 12:00 PM');
    });

    testWidgets(
      'DashboardEmptyView renders without RenderFlex overflow in tight 170px constraints',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 322,
                  height: 170,
                  child: DashboardEmptyView(
                    title: 'No matching grain sales',
                    message: 'Clear filters or search text to see all records.',
                    onRefresh: () {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('No matching grain sales'), findsOneWidget);
      },
    );

    testWidgets(
      'Tapping Pending Payments on AdminDashboardView opens Pending Billing and pressing Back restores exact Dashboard scroll position',
      (tester) async {
        tester.view.physicalSize = const Size(412, 860);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());
        SharedPreferences.setMockInitialValues({});

        final localRepo = _MockAdminDashboardRepository()
          ..dataToReturn = _createSampleAdminData();
        final localController = AdminDashboardController(
          repository: localRepo,
          accessToken: testSession.accessToken,
        );
        addTearDown(localController.dispose);

        final billingRepo = _FakeBillingRepository();
        final billingController = BillingController(
          repository: billingRepo,
          accessToken: testSession.accessToken,
        );
        addTearDown(billingController.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: AdminShell(
              session: testSession,
              dashboardController: localController,
              billingController: billingController,
              onLogout: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        final pendingCard = find.text('Pending Payments');
        await tester.scrollUntilVisible(
          pendingCard,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        final scrollableStateBefore = tester.state<ScrollableState>(
          find.byType(Scrollable).first,
        );
        final savedPixelsBefore = scrollableStateBefore.position.pixels;
        expect(savedPixelsBefore, greaterThan(0));

        await tester.tap(pendingCard);
        await tester.pumpAndSettle();

        expect(find.byType(BillingScreen), findsOneWidget);
        expect(billingController.statusFilter, 'pending');

        // Navigate back via Billing back arrow
        await tester.tap(find.byIcon(Icons.arrow_back_rounded).first);
        await tester.pumpAndSettle();

        expect(find.byType(AdminDashboardView), findsOneWidget);
        final scrollableStateAfter = tester.state<ScrollableState>(
          find.byType(Scrollable).first,
        );
        expect(
          scrollableStateAfter.position.pixels,
          closeTo(savedPixelsBefore, 1.0),
        );
      },
    );
  });
}

class _FakeBillingRepository implements BillingRepository {
  @override
  Future<BillingTransactionItem> createTransaction({
    required String accessToken,
    required String farmerId,
    required double amount,
    required String direction,
    required String referenceType,
    String? description,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<Map<String, ({String name, String phone, String? village})>>
  getFarmerLookup({required String accessToken}) async => {};

  @override
  Future<
    ({
      List<BillingTransactionItem> items,
      BillingMetrics metrics,
      BillingPagination pagination,
    })
  >
  getTransactions({
    required String accessToken,
    int page = 1,
    int pageSize = 20,
    String? search,
    String? referenceType,
    String? direction,
    String? status,
    String? fromDate,
    String? toDate,
    String? sort,
    String? order,
  }) async {
    return (
      items: const <BillingTransactionItem>[],
      metrics: const BillingMetrics(),
      pagination: const BillingPagination(
        page: 1,
        pageSize: 20,
        total: 0,
        totalPages: 1,
      ),
    );
  }

  @override
  Future<BillingTransactionItem> payTransaction({
    required String accessToken,
    required String transactionId,
    required String paymentMethod,
    String? upiId,
    String? referenceNumber,
    String? paymentProofPath,
    String? description,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<String> uploadPaymentProof({
    required String accessToken,
    required List<int> fileBytes,
    required String fileName,
    required String contentType,
  }) async => '';
}
