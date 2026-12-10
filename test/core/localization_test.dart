import 'package:agriflow_admin/core/localization/locale_controller.dart';
import 'package:agriflow_admin/core/localization/localized_display.dart';
import 'package:agriflow_admin/core/models/user_role.dart';
import 'package:agriflow_admin/core/widgets/app_navbar.dart';
import 'package:agriflow_admin/core/widgets/app_scaffold.dart';
import 'package:agriflow_admin/features/farm_visits/domain/entities/farm_visit_item.dart';
import 'package:agriflow_admin/features/farm_visits/presentation/widgets/farm_visit_card.dart';
import 'package:agriflow_admin/features/admin/dashboard/domain/entities/admin_dashboard_data.dart';
import 'package:agriflow_admin/features/admin/dashboard/domain/repositories/admin_dashboard_repository.dart';
import 'package:agriflow_admin/features/admin/dashboard/presentation/controllers/admin_dashboard_controller.dart';
import 'package:agriflow_admin/features/admin/dashboard/presentation/screens/admin_dashboard_view.dart';
import 'package:agriflow_admin/features/auth/domain/entities/auth_session.dart';
import 'package:agriflow_admin/features/auth/domain/entities/auth_user.dart';
import 'package:agriflow_admin/features/dashboard/shared/presentation/widgets/dashboard_mandi_strip.dart';
import 'package:agriflow_admin/features/manager/dashboard/domain/entities/manager_dashboard_data.dart';
import 'package:agriflow_admin/features/manager/dashboard/domain/repositories/manager_dashboard_repository.dart';
import 'package:agriflow_admin/features/manager/dashboard/presentation/controllers/manager_dashboard_controller.dart';
import 'package:agriflow_admin/features/manager/dashboard/presentation/screens/manager_dashboard_view.dart';
import 'package:agriflow_admin/l10n/app_localizations.dart';
import 'package:agriflow_admin/l10n/app_localizations_en.dart';
import 'package:agriflow_admin/l10n/app_localizations_hi.dart';
import 'package:agriflow_admin/l10n/app_localizations_te.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAdminDashboardRepo implements AdminDashboardRepository {
  @override
  Future<AdminDashboardData> getAdminDashboard({
    required String accessToken,
  }) async {
    return const AdminDashboardData(
      totalFarmers: 12,
      activeFarmers: 10,
      pendingFarmerApprovals: 1,
      totalManagers: 4,
      activeBookings: 7,
      pendingGrainSales: 3,
      totalSeedStockKg: 5000,
      warehouseInventoryKg: 1200,
      procurementMtdKg: 800,
      revenueMtd: 42000,
      procurementCostMtd: 12000,
      profitMtd: 30000,
      pendingPayments: 2,
      activeCrops: 4,
      visitsToday: 1,
      totalVisits: 6,
      activeWarehouses: 3,
      monthlyPoints: [],
      mandiRates: [
        MandiRateItem(cropType: 'Cotton', grade: 'Grade A', pricePerKg: 75),
      ],
      recentAuditLogs: [],
    );
  }
}

class _FakeManagerDashboardRepo implements ManagerDashboardRepository {
  @override
  Future<ManagerDashboardData> getManagerDashboard({
    required String accessToken,
  }) async {
    return const ManagerDashboardData(
      pendingSeedOrders: 5,
      todaySeedOrders: 2,
      bookingsTotal: 9,
      farmVisitsCount: 4,
      farmVisitsScheduled: 2,
      grainSalesTotal: 6,
      revenueMtd: 18500,
      mandiRates: [
        MandiRateItem(cropType: 'Paddy', grade: 'Grade A', pricePerKg: 28),
      ],
      recentNotifications: [],
    );
  }
}

AuthSession _testSession(UserRole role) => AuthSession(
      accessToken: 'tok',
      refreshToken: 'ref',
      user: AuthUser(
        id: 'u1',
        name: role.isAdmin ? 'Super Admin' : 'Field Manager',
        phone: '9876543210',
        role: role,
        email: 'user@srisivasaiseeds.com',
      ),
    );

Widget _buildLocalizedHarness({
  required LocaleController localeController,
  required Widget child,
}) {
  return LocaleScope(
    controller: localeController,
    child: AnimatedBuilder(
      animation: localeController,
      builder: (context, _) {
        return MaterialApp(
          locale: localeController.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: child,
        );
      },
    ),
  );
}

void main() {
  test('LocaleController defaults to en, switches to te/hi, and persists', () async {
    SharedPreferences.setMockInitialValues({});
    final controller = LocaleController();
    await controller.load();
    expect(controller.locale.languageCode, 'en');

    await controller.setLocale(AppLanguage.te);
    expect(controller.locale.languageCode, 'te');

    final reloaded = LocaleController();
    await reloaded.load();
    expect(reloaded.locale.languageCode, 'te');

    await reloaded.setLocale(AppLanguage.hi);
    final reloadedHi = LocaleController();
    await reloadedHi.load();
    expect(reloadedHi.locale.languageCode, 'hi');
  });

  test('AppLocalizations loads en, te, and hi and preserves 0-9 digits in dates', () {
    final en = AppLocalizationsEn();
    final te = AppLocalizationsTe();
    final hi = AppLocalizationsHi();

    expect(en.navDashboard, 'Dashboard');
    expect(te.navDashboard, isNotEmpty);
    expect(hi.navDashboard, isNotEmpty);

    expect(translateApiStatus(te, 'pending'), te.statusPending);
    expect(translateApiStatus(hi, 'completed'), hi.statusCompleted);
    expect(translateApiRole(te, 'super_admin'), te.roleSuperAdmin);
    expect(translateApiRole(hi, 'manager'), hi.roleManager);

    final sampleDate = DateTime(2026, 12, 9);
    for (final code in ['en', 'te', 'hi']) {
      final formatted = formatLocalizedDate(sampleDate, Locale(code));
      expect(RegExp(r'[0-9]').hasMatch(formatted), isTrue);
      // Ensure no Telugu (0x0C66-0x0C6F) or Devanagari (0x0966-0x096F) digits
      expect(RegExp(r'[\u0C66-\u0C6F\u0966-\u096F]').hasMatch(formatted), isFalse);
    }
    expect(AppLocalizations.supportedLocales.length, 3);
  });

  testWidgets(
    'AppNavbar places globe immediately left of notification bell and opens 3-language menu with active checkmark',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      for (final role in [UserRole.superAdmin, UserRole.manager]) {
        SharedPreferences.setMockInitialValues({});
        final localeCtrl = LocaleController();
        await localeCtrl.load();

        await tester.pumpWidget(
          _buildLocalizedHarness(
            localeController: localeCtrl,
            child: Scaffold(
              appBar: AppNavbar(
                role: role,
                onOpenDrawer: () {},
                onOpenNotifications: () {},
                onLogoTap: () {},
                hasUnreadNotifications: true,
              ),
              body: const SizedBox.shrink(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final globeFinder = find.byKey(const Key('navbar_language_globe'));
        final bellFinder = find.byIcon(Icons.notifications_none_rounded);
        expect(globeFinder, findsOneWidget);
        expect(bellFinder, findsOneWidget);

        final globeRect = tester.getRect(globeFinder);
        final bellRect = tester.getRect(bellFinder);
        expect(globeRect.right <= bellRect.left, isTrue);

        // Open menu & verify all 3 labels + active English checkmark
        await tester.tap(globeFinder);
        await tester.pumpAndSettle();
        expect(find.text('English'), findsOneWidget);
        expect(find.text('తెలుగు'), findsOneWidget);
        expect(find.text('हिन्दी'), findsOneWidget);
        expect(find.byIcon(Icons.check_rounded), findsOneWidget);

        // Switch to Telugu
        await tester.tap(find.text('తెలుగు'));
        await tester.pumpAndSettle();
        expect(localeCtrl.locale.languageCode, 'te');
      }
    },
  );

  testWidgets(
    'All 6 role x language combinations render without overflow, update immediately, and preserve form state',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      // Admin across en -> te -> hi
      SharedPreferences.setMockInitialValues({});
      final adminLocaleCtrl = LocaleController();
      await adminLocaleCtrl.load();
      final adminDashCtrl = AdminDashboardController(
        repository: _FakeAdminDashboardRepo(),
        accessToken: 'tok',
      );
      await adminDashCtrl.loadDashboard();
      final formNoteCtrl = TextEditingController(text: 'Ramesh 50kg');
      addTearDown(formNoteCtrl.dispose);

      await tester.pumpWidget(
        _buildLocalizedHarness(
          localeController: adminLocaleCtrl,
          child: AppScaffold(
            role: UserRole.superAdmin,
            currentRoute: 'home',
            onTabSelected: (_) {},
            body: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(controller: formNoteCtrl),
                ),
                Expanded(
                  child: AdminDashboardView(
                    session: _testSession(UserRole.superAdmin),
                    controller: adminDashCtrl,
                    onNavigate: (_) {},
                    onTabSelected: (_) {},
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('ADMIN CONSOLE'), findsOneWidget);
      expect(find.text('Total Seed Stock'), findsOneWidget);

      await tester.tap(find.byKey(const Key('navbar_language_globe')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('తెలుగు'));
      await tester.pumpAndSettle();
      expect(find.text(AppLocalizationsTe().adminConsole), findsOneWidget);
      expect(find.text(AppLocalizationsTe().totalSeedStock), findsOneWidget);
      expect(formNoteCtrl.text, 'Ramesh 50kg');

      await tester.tap(find.byKey(const Key('navbar_language_globe')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('हिन्दी'));
      await tester.pumpAndSettle();
      expect(find.text(AppLocalizationsHi().adminConsole), findsOneWidget);
      expect(find.text(AppLocalizationsHi().totalSeedStock), findsOneWidget);
      expect(formNoteCtrl.text, 'Ramesh 50kg');

      // Verify persistence after restart
      final reloadedCtrl = LocaleController();
      await reloadedCtrl.load();
      expect(reloadedCtrl.locale.languageCode, 'hi');

      // Manager across en -> te -> hi
      SharedPreferences.setMockInitialValues({});
      final mgrLocaleCtrl = LocaleController();
      await mgrLocaleCtrl.load();
      final mgrDashCtrl = ManagerDashboardController(
        repository: _FakeManagerDashboardRepo(),
        accessToken: 'tok',
      );
      await mgrDashCtrl.loadDashboard();

      await tester.pumpWidget(
        _buildLocalizedHarness(
          localeController: mgrLocaleCtrl,
          child: AppScaffold(
            role: UserRole.manager,
            currentRoute: 'home',
            onTabSelected: (_) {},
            body: ManagerDashboardView(
              session: _testSession(UserRole.manager),
              controller: mgrDashCtrl,
              onNavigate: (_) {},
              onTabSelected: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('MANAGER CONSOLE'), findsOneWidget);

      await tester.tap(find.byKey(const Key('navbar_language_globe')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('తెలుగు'));
      await tester.pumpAndSettle();
      expect(find.text(AppLocalizationsTe().managerConsole), findsOneWidget);

      await tester.tap(find.byKey(const Key('navbar_language_globe')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('हिन्दी'));
      await tester.pumpAndSettle();
      expect(find.text(AppLocalizationsHi().managerConsole), findsOneWidget);
    },
  );

  testWidgets(
    'FarmVisitCard renders all fields in Telugu and Hindi without English leakage (except IDs)',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final localeCtrl = LocaleController();
      await localeCtrl.load();

      const item = FarmVisitItem(
        id: 'v1',
        cropId: '270a292a-1234',
        farmerId: 'f1',
        visitMonth: 1,
        scheduledDate: '2026-09-28',
        status: 'completed',
        report: '[Field Photo]: https://example.com/photo.jpg',
        enrichedFarmerName: 'Shichan',
        enrichedFarmerVillage: 'Kalluru village',
      );

      await tester.pumpWidget(
        _buildLocalizedHarness(
          localeController: localeCtrl,
          child: Scaffold(
            body: SingleChildScrollView(
              child: FarmVisitCard(
                item: item,
                isActionInFlight: false,
                onTap: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await localeCtrl.setLocale(AppLanguage.te);
      await tester.pumpAndSettle();
      expect(find.text('షిచాన్'), findsOneWidget);
      expect(find.text('పంట #270a292a'), findsOneWidget);
      expect(find.text('కేటాయించలేదు · కల్లూరు గ్రామం'), findsOneWidget);
      expect(find.text('పొలం ఫోటో'), findsOneWidget);
      expect(find.text('పూర్తయింది'), findsOneWidget);
      expect(LocalizedDisplay.transliterateText('Dev Manager', 'te'), 'దేవ్ మేనేజర్');

      await localeCtrl.setLocale(AppLanguage.hi);
      await tester.pumpAndSettle();
      expect(find.text('शिचान'), findsOneWidget);
      expect(find.text('फसल #270a292a'), findsOneWidget);
      expect(find.text('असाइन नहीं · कल्लूरु गाँव'), findsOneWidget);
      expect(find.text('खेत की फ़ोटो'), findsOneWidget);
      expect(find.text('पूर्ण'), findsOneWidget);
    },
  );
}
