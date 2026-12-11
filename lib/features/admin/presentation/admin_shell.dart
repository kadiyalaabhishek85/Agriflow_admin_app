import 'dart:async';

import 'package:flutter/material.dart';
import 'package:agriflow_admin/core/constants/app_colors.dart';
import 'package:agriflow_admin/core/localization/locale_controller.dart';
import 'package:agriflow_admin/core/models/user_role.dart';
import 'package:agriflow_admin/core/navigation/nav_destination.dart';
import 'package:agriflow_admin/core/network/api_client.dart';
import 'package:agriflow_admin/core/widgets/app_scaffold.dart';
import 'package:agriflow_admin/core/widgets/module_placeholder_screen.dart';
import 'package:agriflow_admin/features/auth/domain/entities/auth_session.dart';
import 'package:agriflow_admin/features/admin/dashboard/data/datasources/admin_dashboard_remote_data_source.dart';
import 'package:agriflow_admin/features/admin/dashboard/data/repositories/admin_dashboard_repository_impl.dart';
import 'package:agriflow_admin/features/admin/dashboard/presentation/controllers/admin_dashboard_controller.dart';
import 'package:agriflow_admin/features/admin/dashboard/presentation/screens/admin_dashboard_view.dart';

import 'package:agriflow_admin/features/seed_purchase/data/datasources/seed_purchase_remote_data_source.dart';
import 'package:agriflow_admin/features/seed_purchase/data/repositories/seed_purchase_repository_impl.dart';
import 'package:agriflow_admin/features/seed_purchase/presentation/controllers/seed_purchase_controller.dart';
import 'package:agriflow_admin/features/seed_purchase/presentation/screens/seed_purchase_screen.dart';

import 'package:agriflow_admin/features/booking_slot/data/datasources/booking_remote_data_source.dart';
import 'package:agriflow_admin/features/booking_slot/data/repositories/booking_repository_impl.dart';
import 'package:agriflow_admin/features/booking_slot/presentation/controllers/booking_controller.dart';
import 'package:agriflow_admin/features/booking_slot/presentation/screens/booking_slot_screen.dart';

import 'package:agriflow_admin/features/farm_visits/data/datasources/farm_visit_remote_data_source.dart';
import 'package:agriflow_admin/features/farm_visits/data/repositories/farm_visit_repository_impl.dart';
import 'package:agriflow_admin/features/farm_visits/presentation/controllers/farm_visit_controller.dart';
import 'package:agriflow_admin/features/farm_visits/presentation/screens/farm_visit_screen.dart';

import 'package:agriflow_admin/features/grain_sales/data/datasources/grain_sale_remote_data_source.dart';
import 'package:agriflow_admin/features/grain_sales/data/repositories/grain_sale_repository_impl.dart';
import 'package:agriflow_admin/features/grain_sales/presentation/controllers/grain_sale_controller.dart';
import 'package:agriflow_admin/features/grain_sales/presentation/screens/grain_sale_screen.dart';

import 'package:agriflow_admin/features/farmers/data/datasources/farmer_remote_data_source.dart';
import 'package:agriflow_admin/features/farmers/data/repositories/farmer_repository_impl.dart';
import 'package:agriflow_admin/features/farmers/presentation/controllers/farmer_controller.dart';
import 'package:agriflow_admin/features/farmers/presentation/screens/farmer_screen.dart';

import 'package:agriflow_admin/features/seeds_inventory/data/datasources/fast_api_seeds_inventory_remote_data_source.dart';
import 'package:agriflow_admin/features/seeds_inventory/data/repositories/seeds_inventory_repository_impl.dart';
import 'package:agriflow_admin/features/seeds_inventory/presentation/controllers/seeds_inventory_controller.dart';
import 'package:agriflow_admin/features/seeds_inventory/presentation/screens/seeds_inventory_screen.dart';

import 'package:agriflow_admin/features/warehouse/data/datasources/fast_api_warehouse_remote_data_source.dart';
import 'package:agriflow_admin/features/warehouse/data/repositories/warehouse_repository_impl.dart';
import 'package:agriflow_admin/features/warehouse/presentation/controllers/warehouse_controller.dart';
import 'package:agriflow_admin/features/warehouse/presentation/screens/warehouse_screen.dart';

import 'package:agriflow_admin/features/billing/data/datasources/fast_api_billing_remote_data_source.dart';
import 'package:agriflow_admin/features/billing/data/repositories/billing_repository_impl.dart';
import 'package:agriflow_admin/features/billing/presentation/controllers/billing_controller.dart';
import 'package:agriflow_admin/features/billing/presentation/screens/billing_screen.dart';

import 'package:agriflow_admin/features/market_rates/data/datasources/fast_api_market_rates_remote_data_source.dart';
import 'package:agriflow_admin/features/market_rates/data/repositories/market_rates_repository_impl.dart';
import 'package:agriflow_admin/features/market_rates/presentation/controllers/market_rates_controller.dart';
import 'package:agriflow_admin/features/market_rates/presentation/screens/market_rates_screen.dart';

import 'package:agriflow_admin/features/notifications/data/datasources/notification_remote_data_source.dart';
import 'package:agriflow_admin/features/notifications/data/repositories/notification_repository_impl.dart';
import 'package:agriflow_admin/features/notifications/domain/entities/notification_item.dart';
import 'package:agriflow_admin/features/notifications/presentation/controllers/notification_controller.dart';
import 'package:agriflow_admin/features/notifications/presentation/screens/notification_screen.dart';
import 'package:agriflow_admin/features/notifications/presentation/services/fcm_push_service.dart';
import 'package:agriflow_admin/features/notifications/presentation/services/system_notification_service.dart';

import 'package:agriflow_admin/features/account/presentation/screens/account_screen.dart';
import 'package:agriflow_admin/features/auth/presentation/controllers/auth_controller.dart';
import 'package:agriflow_admin/features/help/presentation/screens/help_screen.dart';
import 'package:agriflow_admin/features/settings/presentation/screens/settings_screen.dart';

import 'package:agriflow_admin/features/managers/data/datasources/fast_api_manager_remote_data_source.dart';
import 'package:agriflow_admin/features/managers/data/repositories/manager_repository_impl.dart';
import 'package:agriflow_admin/features/managers/presentation/controllers/manager_controller.dart';
import 'package:agriflow_admin/features/managers/presentation/screens/manager_screen.dart';

import 'package:agriflow_admin/features/reports/data/datasources/fast_api_report_remote_data_source.dart';
import 'package:agriflow_admin/features/reports/data/repositories/report_repository_impl.dart';
import 'package:agriflow_admin/features/reports/presentation/controllers/report_controller.dart';
import 'package:agriflow_admin/features/reports/presentation/screens/report_screen.dart';

import 'package:agriflow_admin/features/event_logs/data/datasources/fast_api_event_log_remote_data_source.dart';
import 'package:agriflow_admin/features/event_logs/data/repositories/event_log_repository_impl.dart';
import 'package:agriflow_admin/features/event_logs/presentation/controllers/event_log_controller.dart';
import 'package:agriflow_admin/features/event_logs/presentation/screens/event_log_screen.dart';

/// Production navigation shell for Super Admin and Admin roles.
class AdminShell extends StatefulWidget {
  final AuthSession session;
  final VoidCallback onLogout;
  final AdminDashboardController? dashboardController;
  final SeedPurchaseController? seedPurchaseController;
  final BookingController? bookingController;
  final FarmVisitController? farmVisitsController;
  final GrainSaleController? grainSalesController;
  final FarmerController? farmerController;
  final SeedsInventoryController? seedsInventoryController;
  final WarehouseController? warehouseController;
  final BillingController? billingController;
  final BillingController? creditsController;
  final NotificationController? notificationController;
  final MarketRatesController? marketRatesController;
  final ManagerController? managerController;
  final ReportController? reportController;
  final EventLogController? eventLogController;

  /// When provided, notification requests read the access token from secure
  /// storage at request time and refresh it on 401 (backend tokens expire
  /// after 900s — a token captured once at startup stops working in 15 min).
  final ApiClient? apiClient;

  /// System (Android) popup layer; defaults to the real local-notification
  /// service. Tests inject a recording fake.
  final SystemNotificationService? systemNotifications;

  /// Remote push messaging service (FCM). Defaults to [NoopPushMessagingService]
  /// when omitted in isolated tests; production passes [FirebasePushMessagingService.instance].
  final PushMessagingService? pushMessaging;

  /// Optional — lets the account screen apply profile edits
  /// (PATCH /users/me) to the active session.
  final AuthController? authController;

  const AdminShell({
    super.key,
    required this.session,
    required this.onLogout,
    this.dashboardController,
    this.seedPurchaseController,
    this.bookingController,
    this.farmVisitsController,
    this.grainSalesController,
    this.farmerController,
    this.seedsInventoryController,
    this.warehouseController,
    this.billingController,
    this.creditsController,
    this.notificationController,
    this.marketRatesController,
    this.managerController,
    this.reportController,
    this.eventLogController,
    this.apiClient,
    this.systemNotifications,
    this.pushMessaging,
    this.authController,
  });

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> with WidgetsBindingObserver {
  String _currentRoute = NavDestination.home.id;
  int _selectedTabIndex = -1; // -1 when on non-tab screen (e.g. Dashboard)
  final List<String> _routeHistory = [];
  final PageStorageBucket _pageStorageBucket = PageStorageBucket();
  late final AdminDashboardController _dashboardController;
  late final SeedPurchaseController _seedPurchaseController;
  late final BookingController _bookingController;
  late final FarmVisitController _farmVisitsController;
  late final GrainSaleController _grainSalesController;
  late final FarmerController _farmerController;
  late final SeedsInventoryController _seedsInventoryController;
  late final WarehouseController _warehouseController;
  late final BillingController _billingController;
  late final BillingController _creditsController;
  late final NotificationController _notificationController;
  late final MarketRatesController _marketRatesController;
  late final ManagerController _managerController;
  late final ReportController _reportController;
  late final EventLogController _eventLogController;
  late final SystemNotificationService _systemNotifications;
  late final PushMessagingService _pushMessaging;
  bool _resolvingNotificationTap = false;
  Timer? _dashboardRefreshTimer;
  Timer? _sessionKeepAliveTimer;
  VoidCallback? _previousDashboardChangedHandler;
  VoidCallback? _dashboardChangedHandler;
  String? _pendingBankRequestId;
  int _pendingBankRequestNonce = 0;
  String? _pendingSeedPurchaseId;
  int _pendingSeedPurchaseNonce = 0;
  String? _pendingFarmerId;
  String? _pendingFarmerQuery;
  int _pendingFarmerNonce = 0;
  String? _pendingVisitId;
  String? _pendingVisitQuery;
  int _pendingVisitNonce = 0;
  String? _pendingBookingId;
  String? _pendingBookingQuery;
  int _pendingBookingNonce = 0;

  String? _extractActorQuery(String? message) {
    if (message == null || message.trim().isEmpty) return null;
    final match = RegExp(
      r'^([A-Za-z][A-Za-z0-9\s]{0,30}?)\s+(?:registered|submitted|uploaded|booked|completed|requested|paid)\b',
      caseSensitive: false,
    ).firstMatch(message.trim());
    final name = match?.group(1)?.trim();
    if (name == null || name.isEmpty || name.toLowerCase() == 'a farmer') {
      return null;
    }
    return name;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _systemNotifications =
        widget.systemNotifications ?? LocalSystemNotificationService();
    _pushMessaging = widget.pushMessaging ?? NoopPushMessagingService();
    _systemNotifications.setTapHandler((id) {
      NotificationTapBridge.pendingNotificationId.value = id;
    });
    NotificationTapBridge.pendingNotificationId.addListener(
      _onPendingNotificationTap,
    );
    NotificationTapBridge.pendingTarget.addListener(_onPendingNotificationTap);
    _initSystemNotifications();
    _dashboardController =
        widget.dashboardController ??
        AdminDashboardController(
          repository: AdminDashboardRepositoryImpl(
            remoteDataSource: FastApiAdminDashboardRemoteDataSource(
              apiClient: widget.apiClient,
            ),
          ),
          accessToken: widget.session.accessToken,
        );
    _dashboardController.loadDashboard();

    _seedPurchaseController =
        widget.seedPurchaseController ??
        SeedPurchaseController(
          repository: SeedPurchaseRepositoryImpl(
            remoteDataSource: SeedPurchaseRemoteDataSourceImpl(
              apiClient: widget.apiClient,
            ),
          ),
          accessToken: widget.session.accessToken,
        );

    _bookingController =
        widget.bookingController ??
        BookingController(
          repository: BookingRepositoryImpl(
            remoteDataSource: BookingRemoteDataSourceImpl(
              apiClient: widget.apiClient,
            ),
          ),
          accessToken: widget.session.accessToken,
        );

    _farmVisitsController =
        widget.farmVisitsController ??
        FarmVisitController(
          repository: FarmVisitRepositoryImpl(
            remoteDataSource: FarmVisitRemoteDataSourceImpl(
              apiClient: widget.apiClient,
            ),
          ),
          accessToken: widget.session.accessToken,
        );

    _grainSalesController =
        widget.grainSalesController ??
        GrainSaleController(
          repository: GrainSaleRepositoryImpl(
            remoteDataSource: GrainSaleRemoteDataSourceImpl(
              apiClient: widget.apiClient,
            ),
            bookingDataSource: BookingRemoteDataSourceImpl(
              apiClient: widget.apiClient,
            ),
          ),
          accessToken: widget.session.accessToken,
        );

    _farmerController =
        widget.farmerController ??
        FarmerController(
          repository: FarmerRepositoryImpl(
            remoteDataSource: FastApiFarmerRemoteDataSource(
              apiClient: widget.apiClient,
            ),
          ),
          accessToken: widget.session.accessToken,
        );

    _seedsInventoryController =
        widget.seedsInventoryController ??
        SeedsInventoryController(
          repository: SeedsInventoryRepositoryImpl(
            remoteDataSource: FastApiSeedsInventoryRemoteDataSource(
              apiClient: widget.apiClient,
            ),
          ),
          accessToken: widget.session.accessToken,
        );

    _warehouseController =
        widget.warehouseController ??
        WarehouseController(
          repository: WarehouseRepositoryImpl(
            remoteDataSource: FastApiWarehouseRemoteDataSource(
              apiClient: widget.apiClient,
            ),
          ),
          accessToken: widget.session.accessToken,
          isAdmin: true,
        );

    _billingController =
        widget.billingController ??
        BillingController(
          repository: BillingRepositoryImpl(
            remoteDataSource: FastApiBillingRemoteDataSource(
              apiClient: widget.apiClient,
            ),
          ),
          accessToken: widget.session.accessToken,
        );

    _creditsController =
        widget.creditsController ??
        BillingController(
          repository: BillingRepositoryImpl(
            remoteDataSource: FastApiBillingRemoteDataSource(
              apiClient: widget.apiClient,
            ),
          ),
          accessToken: widget.session.accessToken,
          initialDirection: 'credit',
        );

    _notificationController =
        widget.notificationController ??
        NotificationController(
          repository: NotificationRepository(
            remoteDataSource: FastApiNotificationRemoteDataSource(
              apiClient: widget.apiClient,
            ),
          ),
          accessToken: widget.session.accessToken,
          systemNotifications:
              widget.systemNotifications ?? _systemNotifications,
        );
    _previousDashboardChangedHandler =
        _notificationController.onDashboardChanged;
    _dashboardChangedHandler = () {
      _previousDashboardChangedHandler?.call();
      _scheduleDashboardRefresh();
    };
    _notificationController.onDashboardChanged = _dashboardChangedHandler;
    _notificationController.startPolling();
    _notificationController.startRealtime();
    _startSessionKeepAlive();
    _initMarketRates();
    _initManagersReportsEventLogs();

    // A tap that arrived before this shell mounted (cold-start launch
    // details or tapped while signed out) resolves now that the shell exists.
    if (NotificationTapBridge.pendingTarget.value != null ||
        NotificationTapBridge.pendingNotificationId.value != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _onPendingNotificationTap();
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    LocaleScope.maybeOf(context)?.attachApiClient(widget.apiClient);
  }

  Future<void> _initSystemNotifications() async {
    await _systemNotifications.initialize();
    if (!mounted) return;
    // POST_NOTIFICATIONS: asked at most once per install, right after login
    // when realtime starts — never re-prompted; denial keeps the in-app
    // feed fully working.
    await _systemNotifications.ensurePermissionRequested();
    await _pushMessaging.onUserAuthenticated(
      userId: widget.session.user.id,
      apiClient: widget.apiClient,
      onForegroundPush: () {
        if (mounted) {
          unawaited(_notificationController.refresh());
        }
      },
      onForegroundAlert: (target, title, body) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.adminNavyDeep,
            content: Text(body.isNotEmpty ? '$title: $body' : title),
            action: SnackBarAction(
              label: 'View',
              textColor: Colors.white,
              onPressed: () => NotificationTapBridge.dispatchTarget(target),
            ),
          ),
        );
      },
    );
    if (!mounted) return;
    // Terminated-state tap: the plugin reports the launching notification.
    final sys = _systemNotifications;
    if (sys is LocalSystemNotificationService) {
      final target = await sys.pendingLaunchTapTarget();
      if (target != null && mounted) {
        NotificationTapBridge.dispatchTarget(target);
        return;
      }
    }
    final launchId = await _systemNotifications.pendingLaunchNotificationId();
    if (launchId != null && mounted) {
      NotificationTapBridge.pendingNotificationId.value = launchId;
    }
  }

  void _onPendingNotificationTap() {
    if (NotificationTapBridge.isDispatching) return;
    final target = NotificationTapBridge.pendingTarget.value;
    final id = NotificationTapBridge.pendingNotificationId.value;
    if ((target == null && id == null) || _resolvingNotificationTap) return;
    _resolveNotificationTap(id: id, target: target);
  }

  /// Resolves a tapped notification or native action button (`Review request`)
  /// and navigates cleanly to the matching module or review request sheet.
  Future<void> _resolveNotificationTap({
    String? id,
    NotificationTapTarget? target,
  }) async {
    _resolvingNotificationTap = true;
    try {
      NotificationItem? item;
      final lookupId = target?.notificationId ?? id;
      if (lookupId != null && lookupId.isNotEmpty) {
        item = _findNotification(lookupId);
        if (item == null && !(target?.isBankChangeRequest ?? false)) {
          await _notificationController.refresh();
          item = _findNotification(lookupId);
        }
      }

      final isBankChange =
          (target?.isBankChangeRequest ?? false) ||
          item?.referenceType == 'bank_change_request';
      final requestId = target?.bankChangeRequestId ?? item?.referenceId;

      if (lookupId != null && lookupId.isNotEmpty && item != null && !item.isRead) {
        unawaited(_notificationController.markRead(item.id));
      }

      if (isBankChange && requestId != null && requestId.isNotEmpty) {
        if (mounted) {
          setState(() {
            _pendingBankRequestId = requestId;
            _pendingBankRequestNonce++;
            if (_currentRoute != NavDestination.allFarmers.id) {
              _pushHistory(_currentRoute);
              _currentRoute = NavDestination.allFarmers.id;
              _selectedTabIndex =
                  NavDestination.allFarmers.adminTabIndex ?? -1;
            }
          });
        }
        NotificationTapBridge.clear();
        return;
      }

      final isSeedPurchase =
          (target?.isSeedPurchase ?? false) ||
          item?.referenceType == 'seed_purchase';
      final purchaseId = target?.seedPurchaseId ?? item?.referenceId;

      if (isSeedPurchase && purchaseId != null && purchaseId.isNotEmpty) {
        if (mounted) {
          setState(() {
            _pendingSeedPurchaseId = purchaseId;
            _pendingSeedPurchaseNonce++;
            if (_currentRoute != NavDestination.seedPurchase.id) {
              _pushHistory(_currentRoute);
              _currentRoute = NavDestination.seedPurchase.id;
              _selectedTabIndex =
                  NavDestination.seedPurchase.adminTabIndex ?? -1;
            }
          });
        }
        NotificationTapBridge.clear();
        return;
      }

      var route = item != null
          ? NotificationDestinationResolver.resolveRoute(
              item,
              isAdmin: widget.session.role.isAdmin,
            )
          : (target != null
                ? NotificationDestinationResolver.resolveTargetRoute(
                    target,
                    isAdmin: widget.session.role.isAdmin,
                  )
                : NavDestination.notifications.id);

      final refType = (item?.referenceType ?? target?.referenceType ?? '').toLowerCase();
      final refId = item?.referenceId ?? target?.referenceId;
      final actorQuery = _extractActorQuery(item?.message);
      if (refType == 'crop' && (item?.message.toLowerCase().contains('registered') ?? false)) {
        route = NavDestination.allFarmers.id;
      }

      if (mounted) {
        setState(() {
          if (route == NavDestination.allFarmers.id) {
            _pendingFarmerId =
                (refType == 'farmer' || refType == 'farmer_profile' || refType == 'user')
                ? refId
                : null;
            _pendingFarmerQuery = actorQuery;
            _pendingFarmerNonce++;
          } else if (route == NavDestination.farmVisits.id) {
            _pendingVisitId = refType == 'farm_visit' ? refId : null;
            _pendingVisitQuery = actorQuery;
            _pendingVisitNonce++;
          } else if (route == NavDestination.bookingSlot.id) {
            _pendingBookingId =
                (refType == 'booking' || refType == 'booking_slot' || refType == 'warehouse_booking')
                ? refId
                : null;
            _pendingBookingQuery = actorQuery;
            _pendingBookingNonce++;
          }
        });
        _onNavigate(route);
      }
      NotificationTapBridge.clear();
    } finally {
      _resolvingNotificationTap = false;
    }
  }

  NotificationItem? _findNotification(String id) {
    try {
      return _notificationController.notifications.firstWhere(
        (n) => n.id == id,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (widget.apiClient == null) {
        // Timers are throttled while backgrounded — refresh immediately and
        // revive the SSE connection so the badge catches up at once.
        _notificationController.handleAppResumed();
        _scheduleDashboardRefresh();
      } else {
        unawaited(_handleAppResumed());
      }
    }
  }

  Future<void> _handleAppResumed() async {
    await widget.apiClient?.ensureFreshSession();
    if (!mounted) return;
    // Timers are throttled while backgrounded — refresh immediately and
    // revive the SSE connection so the badge catches up at once.
    _notificationController.handleAppResumed();
    _scheduleDashboardRefresh();
  }

  void _startSessionKeepAlive() {
    if (widget.apiClient == null) return;
    _sessionKeepAliveTimer?.cancel();
    _sessionKeepAliveTimer = Timer.periodic(
      const Duration(minutes: 8),
      (_) => unawaited(
        widget.apiClient?.ensureFreshSession(
          threshold: const Duration(minutes: 3),
        ),
      ),
    );
  }

  void _scheduleDashboardRefresh() {
    if (!mounted || _currentRoute != NavDestination.home.id) return;

    _dashboardRefreshTimer?.cancel();
    _dashboardRefreshTimer = Timer(const Duration(milliseconds: 350), () {
      _dashboardRefreshTimer = null;
      if (mounted && _currentRoute == NavDestination.home.id) {
        unawaited(_dashboardController.refreshDashboard());
      }
    });
  }

  void _initMarketRates() {
    _marketRatesController =
        widget.marketRatesController ??
        MarketRatesController(
          repository: MarketRatesRepositoryImpl(
            remoteDataSource: FastApiMarketRatesRemoteDataSource(
              apiClient: widget.apiClient,
            ),
          ),
          accessToken: widget.session.accessToken,
          role: widget.session.role,
        );
  }

  void _initManagersReportsEventLogs() {
    _managerController =
        widget.managerController ??
        ManagerController(
          repository: ManagerRepositoryImpl(
            remoteDataSource: FastApiManagerRemoteDataSource(
              apiClient: widget.apiClient,
            ),
          ),
          accessToken: widget.session.accessToken,
        );

    _reportController =
        widget.reportController ??
        ReportController(
          repository: ReportRepositoryImpl(
            remoteDataSource: FastApiReportRemoteDataSource(
              apiClient: widget.apiClient,
            ),
          ),
          accessToken: widget.session.accessToken,
        );

    _eventLogController =
        widget.eventLogController ??
        EventLogController(
          repository: EventLogRepositoryImpl(
            remoteDataSource: FastApiEventLogRemoteDataSource(
              apiClient: widget.apiClient,
            ),
          ),
          accessToken: widget.session.accessToken,
        );
  }

  void _pushHistory(String fromRoute) {
    if (_routeHistory.isEmpty || _routeHistory.last != fromRoute) {
      _routeHistory.add(fromRoute);
      if (_routeHistory.length > 30) {
        _routeHistory.removeAt(0);
      }
    }
  }

  void _onTabSelected(int index) {
    String nextRoute = _currentRoute;
    switch (index) {
      case 0:
        nextRoute = NavDestination.seedPurchase.id;
        break;
      case 1:
        nextRoute = NavDestination.bookingSlot.id;
        break;
      case 2:
        nextRoute = NavDestination.farmVisits.id;
        break;
      case 3:
        nextRoute = NavDestination.grainSales.id;
        break;
    }
    if (nextRoute == _currentRoute) return;
    setState(() {
      _pushHistory(_currentRoute);
      _selectedTabIndex = index;
      _currentRoute = nextRoute;
    });
  }

  void _openPendingPayments() {
    if (_billingController.statusFilter != 'pending') {
      _billingController.setStatusFilter('pending');
    }
    _onNavigate(NavDestination.billing.id);
  }

  void _onNavigate(String route) {
    if (route == _currentRoute) return;
    setState(() {
      _pushHistory(_currentRoute);
      _currentRoute = route;
      final destination = NavDestination.fromId(route);
      _selectedTabIndex = destination.adminTabIndex ?? -1;
    });
    if (route == NavDestination.home.id) {
      unawaited(_dashboardController.refreshDashboard());
    }
  }

  void _goBack() {
    setState(() {
      final previous = _routeHistory.isNotEmpty
          ? _routeHistory.removeLast()
          : NavDestination.home.id;
      _currentRoute = previous;
      final destination = NavDestination.fromId(previous);
      _selectedTabIndex = destination.adminTabIndex ?? -1;
    });
    if (_currentRoute == NavDestination.home.id) {
      unawaited(_dashboardController.refreshDashboard());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _dashboardRefreshTimer?.cancel();
    _dashboardRefreshTimer = null;
    _sessionKeepAliveTimer?.cancel();
    _sessionKeepAliveTimer = null;
    if (_notificationController.onDashboardChanged ==
        _dashboardChangedHandler) {
      _notificationController.onDashboardChanged =
          _previousDashboardChangedHandler;
    }
    NotificationTapBridge.pendingNotificationId.removeListener(
      _onPendingNotificationTap,
    );
    NotificationTapBridge.pendingTarget.removeListener(
      _onPendingNotificationTap,
    );
    if (widget.dashboardController == null) {
      _dashboardController.dispose();
    }
    if (widget.seedPurchaseController == null) {
      _seedPurchaseController.dispose();
    }
    if (widget.bookingController == null) {
      _bookingController.dispose();
    }
    if (widget.farmVisitsController == null) {
      _farmVisitsController.dispose();
    }
    if (widget.grainSalesController == null) {
      _grainSalesController.dispose();
    }
    if (widget.farmerController == null) {
      _farmerController.dispose();
    }
    if (widget.seedsInventoryController == null) {
      _seedsInventoryController.dispose();
    }
    if (widget.warehouseController == null) {
      _warehouseController.dispose();
    }
    if (widget.billingController == null) {
      _billingController.dispose();
    }
    if (widget.creditsController == null) {
      _creditsController.dispose();
    }
    if (widget.notificationController == null) {
      _notificationController.dispose();
    }
    if (widget.marketRatesController == null) {
      _marketRatesController.dispose();
    }
    if (widget.managerController == null) {
      _managerController.dispose();
    }
    if (widget.reportController == null) {
      _reportController.dispose();
    }
    if (widget.eventLogController == null) {
      _eventLogController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.session.user;
    final role = widget.session.role;

    return ListenableBuilder(
      listenable: _notificationController,
      builder: (context, _) {
        return PopScope(
          canPop:
              _currentRoute == NavDestination.home.id && _routeHistory.isEmpty,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop) {
              _goBack();
            }
          },
          child: AppScaffold(
            role: role,
            currentRoute: _currentRoute,
            selectedTabIndex: _selectedTabIndex,
            onTabSelected: _onTabSelected,
            onNavigate: _onNavigate,
            onLogout: widget.onLogout,
            userName: user.name.isNotEmpty ? user.name : 'Super Admin',
            userEmail: user.phone.isNotEmpty ? user.phone : (user.email ?? ''),
            unreadNotifications: _notificationController.unreadCount,
            pendingOrders: 0,
            body: PageStorage(
              bucket: _pageStorageBucket,
              child: _buildCurrentScreen(role),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCurrentScreen(UserRole role) {
    if (_currentRoute == NavDestination.home.id) {
      return AdminDashboardView(
        session: widget.session,
        controller: _dashboardController,
        onTabSelected: _onTabSelected,
        onNavigate: _onNavigate,
        onPendingPaymentsTap: _openPendingPayments,
      );
    }

    if (_currentRoute == NavDestination.seedPurchase.id) {
      return SeedPurchaseScreen(
        controller: _seedPurchaseController,
        onBack: _goBack,
        initialPurchaseId: _pendingSeedPurchaseId,
        purchaseTapNonce: _pendingSeedPurchaseNonce,
      );
    }

    if (_currentRoute == NavDestination.seedsInventory.id) {
      return SeedsInventoryScreen(
        controller: _seedsInventoryController,
        isAdmin: true,
        onBack: _goBack,
      );
    }

    if (_currentRoute == NavDestination.bookingSlot.id) {
      return BookingSlotScreen(
        controller: _bookingController,
        onBack: _goBack,
        initialBookingId: _pendingBookingId,
        initialSearchQuery: _pendingBookingQuery,
        notificationTargetNonce: _pendingBookingNonce,
      );
    }

    if (_currentRoute == NavDestination.farmVisits.id) {
      return FarmVisitScreen(
        controller: _farmVisitsController,
        onBack: _goBack,
        initialVisitId: _pendingVisitId,
        initialSearchQuery: _pendingVisitQuery,
        notificationTargetNonce: _pendingVisitNonce,
      );
    }

    if (_currentRoute == NavDestination.grainSales.id) {
      return GrainSaleScreen(
        controller: _grainSalesController,
        onBack: _goBack,
        isManagerRole: false,
      );
    }

    if (_currentRoute == NavDestination.allFarmers.id) {
      return FarmerScreen(
        controller: _farmerController,
        onBack: _goBack,
        isManagerRole: false,
        initialBankChangeRequestId: _pendingBankRequestId,
        bankChangeRequestNonce: _pendingBankRequestNonce,
        initialFarmerId: _pendingFarmerId,
        initialSearchQuery: _pendingFarmerQuery,
        notificationTargetNonce: _pendingFarmerNonce,
      );
    }

    if (_currentRoute == NavDestination.warehouse.id) {
      return WarehouseScreen(
        controller: _warehouseController,
        isAdmin: true,
        onBack: _goBack,
      );
    }

    if (_currentRoute == NavDestination.billing.id) {
      return BillingScreen(
        controller: _billingController,
        onBack: _goBack,
        isManagerRole: false,
      );
    }

    if (_currentRoute == NavDestination.credits.id) {
      return BillingScreen(
        controller: _creditsController,
        onBack: _goBack,
        isManagerRole: false,
        isCreditLedger: true,
      );
    }

    if (_currentRoute == NavDestination.marketRates.id) {
      return MarketRatesScreen(
        controller: _marketRatesController,
        onBack: _goBack,
      );
    }

    if (_currentRoute == NavDestination.notifications.id) {
      return NotificationScreen(
        controller: _notificationController,
        onBack: _goBack,
      );
    }

    if (_currentRoute == NavDestination.managers.id) {
      return ManagerScreen(controller: _managerController, onBack: _goBack);
    }

    if (_currentRoute == NavDestination.reports.id) {
      return ReportScreen(controller: _reportController, onBack: _goBack);
    }

    if (_currentRoute == NavDestination.eventLogs.id) {
      return EventLogScreen(controller: _eventLogController, onBack: _goBack);
    }

    if (_currentRoute == NavDestination.account.id) {
      return AccountScreen(
        session: widget.session,
        onLogout: widget.onLogout,
        onBack: _goBack,
        apiClient: widget.apiClient,
        authController: widget.authController,
      );
    }

    if (_currentRoute == NavDestination.settings.id) {
      return SettingsScreen(onBack: _goBack, apiClient: widget.apiClient);
    }

    if (_currentRoute == NavDestination.help.id) {
      return HelpScreen(onBack: _goBack);
    }

    final destination = NavDestination.fromId(_currentRoute);
    return ModulePlaceholderScreen(
      title: destination.title,
      destinationId: destination.id,
      icon: destination.icon,
      role: role,
      onBackToDashboard: _goBack,
    );
  }
}
