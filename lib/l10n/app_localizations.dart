import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_te.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('hi'),
    Locale('te'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Sri Siva Sai Seeds'**
  String get appTitle;

  /// No description provided for @appSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Admin & Manager'**
  String get appSubtitle;

  /// No description provided for @navDashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get navDashboard;

  /// No description provided for @navSeedPurchases.
  ///
  /// In en, this message translates to:
  /// **'Seed Purchase'**
  String get navSeedPurchases;

  /// No description provided for @navSeedsInventory.
  ///
  /// In en, this message translates to:
  /// **'Seeds Inventory'**
  String get navSeedsInventory;

  /// No description provided for @navWarehouse.
  ///
  /// In en, this message translates to:
  /// **'Warehouse'**
  String get navWarehouse;

  /// No description provided for @navBookingSlots.
  ///
  /// In en, this message translates to:
  /// **'Booking Slot'**
  String get navBookingSlots;

  /// No description provided for @navBillingInvoices.
  ///
  /// In en, this message translates to:
  /// **'Billing & Invoices'**
  String get navBillingInvoices;

  /// No description provided for @navFarmVisits.
  ///
  /// In en, this message translates to:
  /// **'Farm Visits'**
  String get navFarmVisits;

  /// No description provided for @navGrainSales.
  ///
  /// In en, this message translates to:
  /// **'Grain Sales'**
  String get navGrainSales;

  /// No description provided for @navMarketRates.
  ///
  /// In en, this message translates to:
  /// **'Market Rates'**
  String get navMarketRates;

  /// No description provided for @navReports.
  ///
  /// In en, this message translates to:
  /// **'Reports & Analytics'**
  String get navReports;

  /// No description provided for @navEventLogs.
  ///
  /// In en, this message translates to:
  /// **'Event Logs'**
  String get navEventLogs;

  /// No description provided for @navManagers.
  ///
  /// In en, this message translates to:
  /// **'Managers'**
  String get navManagers;

  /// No description provided for @navFarmers.
  ///
  /// In en, this message translates to:
  /// **'Farmers'**
  String get navFarmers;

  /// No description provided for @navCredits.
  ///
  /// In en, this message translates to:
  /// **'Credits'**
  String get navCredits;

  /// No description provided for @navNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get navNotifications;

  /// No description provided for @navAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get navAccount;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @navHelp.
  ///
  /// In en, this message translates to:
  /// **'Help & Support'**
  String get navHelp;

  /// No description provided for @sectionOverview.
  ///
  /// In en, this message translates to:
  /// **'OVERVIEW'**
  String get sectionOverview;

  /// No description provided for @sectionOperations.
  ///
  /// In en, this message translates to:
  /// **'OPERATIONS'**
  String get sectionOperations;

  /// No description provided for @sectionAdministration.
  ///
  /// In en, this message translates to:
  /// **'ADMINISTRATION'**
  String get sectionAdministration;

  /// No description provided for @sectionAccount.
  ///
  /// In en, this message translates to:
  /// **'ACCOUNT'**
  String get sectionAccount;

  /// No description provided for @systemOverview.
  ///
  /// In en, this message translates to:
  /// **'System Overview'**
  String get systemOverview;

  /// No description provided for @liveUpdatesEnabled.
  ///
  /// In en, this message translates to:
  /// **'Live updates enabled'**
  String get liveUpdatesEnabled;

  /// No description provided for @totalSeedStock.
  ///
  /// In en, this message translates to:
  /// **'Total Seed Stock'**
  String get totalSeedStock;

  /// No description provided for @activeBookings.
  ///
  /// In en, this message translates to:
  /// **'Active Bookings'**
  String get activeBookings;

  /// No description provided for @warehouseStock.
  ///
  /// In en, this message translates to:
  /// **'Warehouse Stock'**
  String get warehouseStock;

  /// No description provided for @pendingSales.
  ///
  /// In en, this message translates to:
  /// **'Pending Sales'**
  String get pendingSales;

  /// No description provided for @monthlyRevenueTrend.
  ///
  /// In en, this message translates to:
  /// **'Monthly Revenue Trend'**
  String get monthlyRevenueTrend;

  /// No description provided for @quickActions.
  ///
  /// In en, this message translates to:
  /// **'Quick Actions'**
  String get quickActions;

  /// No description provided for @liveMandiRates.
  ///
  /// In en, this message translates to:
  /// **'Live Mandi Rates'**
  String get liveMandiRates;

  /// No description provided for @recentActivity.
  ///
  /// In en, this message translates to:
  /// **'Recent Activity'**
  String get recentActivity;

  /// No description provided for @settingsPreferences.
  ///
  /// In en, this message translates to:
  /// **'Settings & preferences'**
  String get settingsPreferences;

  /// No description provided for @helpSupportRow.
  ///
  /// In en, this message translates to:
  /// **'Help & support'**
  String get helpSupportRow;

  /// No description provided for @languageTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageTitle;

  /// No description provided for @languageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Select your preferred language across the app'**
  String get languageSubtitle;

  /// No description provided for @languageUpdated.
  ///
  /// In en, this message translates to:
  /// **'Language updated to {language}'**
  String languageUpdated(String language);

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile details'**
  String get editProfile;

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change Password'**
  String get changePassword;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logout;

  /// No description provided for @logoutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to log out?'**
  String get logoutConfirm;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @clearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clearFilters;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loading;

  /// No description provided for @noDataFound.
  ///
  /// In en, this message translates to:
  /// **'No records found'**
  String get noDataFound;

  /// No description provided for @roleSuperAdmin.
  ///
  /// In en, this message translates to:
  /// **'Super Admin'**
  String get roleSuperAdmin;

  /// No description provided for @roleAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get roleAdmin;

  /// No description provided for @roleManager.
  ///
  /// In en, this message translates to:
  /// **'Manager'**
  String get roleManager;

  /// No description provided for @roleFarmer.
  ///
  /// In en, this message translates to:
  /// **'Farmer'**
  String get roleFarmer;

  /// No description provided for @statusAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get statusAll;

  /// No description provided for @statusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get statusPending;

  /// No description provided for @statusPendingReview.
  ///
  /// In en, this message translates to:
  /// **'Pending Review'**
  String get statusPendingReview;

  /// No description provided for @statusScheduled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get statusScheduled;

  /// No description provided for @statusConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get statusConfirmed;

  /// No description provided for @statusDelivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get statusDelivered;

  /// No description provided for @statusInspected.
  ///
  /// In en, this message translates to:
  /// **'Inspected'**
  String get statusInspected;

  /// No description provided for @statusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get statusCompleted;

  /// No description provided for @statusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get statusCancelled;

  /// No description provided for @statusApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get statusApproved;

  /// No description provided for @statusRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get statusRejected;

  /// No description provided for @statusPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get statusPaid;

  /// No description provided for @statusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get statusActive;

  /// No description provided for @statusSuspended.
  ///
  /// In en, this message translates to:
  /// **'Suspended'**
  String get statusSuspended;

  /// No description provided for @statusInactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get statusInactive;

  /// No description provided for @statusReceived.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get statusReceived;

  /// No description provided for @statusFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get statusFailed;

  /// No description provided for @unknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get unknown;

  /// No description provided for @markPaid.
  ///
  /// In en, this message translates to:
  /// **'Mark Paid'**
  String get markPaid;

  /// No description provided for @preview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get preview;

  /// No description provided for @downloadReceipt.
  ///
  /// In en, this message translates to:
  /// **'Download Receipt'**
  String get downloadReceipt;

  /// No description provided for @invoiceReceipt.
  ///
  /// In en, this message translates to:
  /// **'Invoice Receipt'**
  String get invoiceReceipt;

  /// No description provided for @notificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// No description provided for @markAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get markAllRead;

  /// No description provided for @noNotifications.
  ///
  /// In en, this message translates to:
  /// **'No notifications'**
  String get noNotifications;

  /// No description provided for @pushNotifications.
  ///
  /// In en, this message translates to:
  /// **'Push notifications'**
  String get pushNotifications;

  /// No description provided for @pushNotificationsDesc.
  ///
  /// In en, this message translates to:
  /// **'Receive instant alerts for orders, bookings & visits'**
  String get pushNotificationsDesc;

  /// No description provided for @emailAlerts.
  ///
  /// In en, this message translates to:
  /// **'Email alerts'**
  String get emailAlerts;

  /// No description provided for @emailAlertsDesc.
  ///
  /// In en, this message translates to:
  /// **'Daily summary & audit notifications'**
  String get emailAlertsDesc;

  /// No description provided for @smsLowStockAlerts.
  ///
  /// In en, this message translates to:
  /// **'SMS alerts for low seed stock'**
  String get smsLowStockAlerts;

  /// No description provided for @smsLowStockDesc.
  ///
  /// In en, this message translates to:
  /// **'Receive SMS when seed stock drops below threshold'**
  String get smsLowStockDesc;

  /// No description provided for @legalAndAbout.
  ///
  /// In en, this message translates to:
  /// **'Legal & About'**
  String get legalAndAbout;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyPolicy;

  /// No description provided for @termsOfService.
  ///
  /// In en, this message translates to:
  /// **'Terms of service'**
  String get termsOfService;

  /// No description provided for @appVersion.
  ///
  /// In en, this message translates to:
  /// **'App Version'**
  String get appVersion;

  /// No description provided for @switchLanguage.
  ///
  /// In en, this message translates to:
  /// **'Switch language'**
  String get switchLanguage;

  /// No description provided for @openMenu.
  ///
  /// In en, this message translates to:
  /// **'Open menu'**
  String get openMenu;

  /// No description provided for @adminConsole.
  ///
  /// In en, this message translates to:
  /// **'Admin Console'**
  String get adminConsole;

  /// No description provided for @managerConsole.
  ///
  /// In en, this message translates to:
  /// **'Manager Console'**
  String get managerConsole;

  /// No description provided for @goodMorning.
  ///
  /// In en, this message translates to:
  /// **'Good Morning'**
  String get goodMorning;

  /// No description provided for @goodAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good Afternoon'**
  String get goodAfternoon;

  /// No description provided for @goodEvening.
  ///
  /// In en, this message translates to:
  /// **'Good Evening'**
  String get goodEvening;

  /// No description provided for @operationsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Here\'s what\'s happening across your operations today.'**
  String get operationsSubtitle;

  /// No description provided for @adminEyebrow.
  ///
  /// In en, this message translates to:
  /// **'Sri Siva Sai Seeds · Administration'**
  String get adminEyebrow;

  /// No description provided for @managerEyebrow.
  ///
  /// In en, this message translates to:
  /// **'Sri Siva Sai Seeds · Field Operations'**
  String get managerEyebrow;

  /// No description provided for @fieldManagerBadge.
  ///
  /// In en, this message translates to:
  /// **'FIELD MANAGER'**
  String get fieldManagerBadge;

  /// No description provided for @superAdminBadge.
  ///
  /// In en, this message translates to:
  /// **'SUPER ADMIN'**
  String get superAdminBadge;

  /// No description provided for @mtdSeedRevenue.
  ///
  /// In en, this message translates to:
  /// **'MTD Seed Revenue'**
  String get mtdSeedRevenue;

  /// No description provided for @revenueMtd.
  ///
  /// In en, this message translates to:
  /// **'Revenue (month-to-date)'**
  String get revenueMtd;

  /// No description provided for @sixMonthTrend.
  ///
  /// In en, this message translates to:
  /// **'6-Month Trend'**
  String get sixMonthTrend;

  /// No description provided for @live.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get live;

  /// No description provided for @needsAttention.
  ///
  /// In en, this message translates to:
  /// **'Needs Attention'**
  String get needsAttention;

  /// No description provided for @allSystemsOperational.
  ///
  /// In en, this message translates to:
  /// **'All Systems Operational'**
  String get allSystemsOperational;

  /// No description provided for @dataIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Data Incomplete'**
  String get dataIncomplete;

  /// No description provided for @totalFarmers.
  ///
  /// In en, this message translates to:
  /// **'Total Farmers'**
  String get totalFarmers;

  /// No description provided for @pendingPayments.
  ///
  /// In en, this message translates to:
  /// **'Pending Payments'**
  String get pendingPayments;

  /// No description provided for @systemManagers.
  ///
  /// In en, this message translates to:
  /// **'System Managers'**
  String get systemManagers;

  /// No description provided for @farmVisitsRecorded.
  ///
  /// In en, this message translates to:
  /// **'Farm Visits Recorded'**
  String get farmVisitsRecorded;

  /// No description provided for @moreTools.
  ///
  /// In en, this message translates to:
  /// **'More Tools'**
  String get moreTools;

  /// No description provided for @operationalTools.
  ///
  /// In en, this message translates to:
  /// **'Operational Tools'**
  String get operationalTools;

  /// No description provided for @viewAll.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get viewAll;

  /// No description provided for @pendingSeedOrders.
  ///
  /// In en, this message translates to:
  /// **'Pending seed orders'**
  String get pendingSeedOrders;

  /// No description provided for @bookings.
  ///
  /// In en, this message translates to:
  /// **'Bookings'**
  String get bookings;

  /// No description provided for @farmVisits.
  ///
  /// In en, this message translates to:
  /// **'Farm visits'**
  String get farmVisits;

  /// No description provided for @grainSales.
  ///
  /// In en, this message translates to:
  /// **'Grain sales'**
  String get grainSales;

  /// No description provided for @seedRequests.
  ///
  /// In en, this message translates to:
  /// **'Seed Requests'**
  String get seedRequests;

  /// No description provided for @bookSlot.
  ///
  /// In en, this message translates to:
  /// **'Book Slot'**
  String get bookSlot;

  /// No description provided for @logVisit.
  ///
  /// In en, this message translates to:
  /// **'Log Visit'**
  String get logVisit;

  /// No description provided for @procureGrain.
  ///
  /// In en, this message translates to:
  /// **'Procure Grain'**
  String get procureGrain;

  /// No description provided for @warehousesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} warehouses'**
  String warehousesCount(int count);

  /// No description provided for @scheduledCount.
  ///
  /// In en, this message translates to:
  /// **'{count} scheduled'**
  String scheduledCount(int count);

  /// No description provided for @summaryProcuredBookingsPending.
  ///
  /// In en, this message translates to:
  /// **'{kg} kg procured · {bookings} active bookings · {pending} pending sales'**
  String summaryProcuredBookingsPending(String kg, int bookings, int pending);

  /// No description provided for @summaryOrdersBookingsVisits.
  ///
  /// In en, this message translates to:
  /// **'{orders} seed orders · {bookings} bookings · {visits} visits'**
  String summaryOrdersBookingsVisits(int orders, int bookings, int visits);

  /// No description provided for @invQtl.
  ///
  /// In en, this message translates to:
  /// **'Inv: {qtl} Qtl'**
  String invQtl(String qtl);

  /// No description provided for @procuredQtl.
  ///
  /// In en, this message translates to:
  /// **'Procured: {qtl} Qtl'**
  String procuredQtl(String qtl);

  /// No description provided for @tonsTotal.
  ///
  /// In en, this message translates to:
  /// **'▲ {tons} T total'**
  String tonsTotal(String tons);

  /// No description provided for @hubCountUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Hub count unavailable'**
  String get hubCountUnavailable;

  /// No description provided for @unableToConnect.
  ///
  /// In en, this message translates to:
  /// **'Unable to connect to the AgriFlow server.'**
  String get unableToConnect;

  /// No description provided for @noRatesAvailable.
  ///
  /// In en, this message translates to:
  /// **'No mandi rates available.'**
  String get noRatesAvailable;

  /// No description provided for @recentAuditActivity.
  ///
  /// In en, this message translates to:
  /// **'Recent Audit Activity'**
  String get recentAuditActivity;

  /// No description provided for @recentAlerts.
  ///
  /// In en, this message translates to:
  /// **'Recent Alerts'**
  String get recentAlerts;

  /// No description provided for @noRecentActivity.
  ///
  /// In en, this message translates to:
  /// **'No recent activity recorded.'**
  String get noRecentActivity;

  /// No description provided for @updatedAt.
  ///
  /// In en, this message translates to:
  /// **'Updated {time}'**
  String updatedAt(String time);

  /// No description provided for @noHistoricalReportData.
  ///
  /// In en, this message translates to:
  /// **'No historical report data available'**
  String get noHistoricalReportData;

  /// No description provided for @unableToLoadContent.
  ///
  /// In en, this message translates to:
  /// **'Unable to load content'**
  String get unableToLoadContent;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @statusOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get statusOverdue;

  /// No description provided for @statusInProgress.
  ///
  /// In en, this message translates to:
  /// **'In Progress'**
  String get statusInProgress;

  /// No description provided for @statusGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get statusGood;

  /// No description provided for @statusOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get statusOpen;

  /// No description provided for @statusUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get statusUpcoming;

  /// No description provided for @statusFull.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get statusFull;

  /// No description provided for @statusBad.
  ///
  /// In en, this message translates to:
  /// **'Bad'**
  String get statusBad;

  /// No description provided for @unreadCountLabel.
  ///
  /// In en, this message translates to:
  /// **'{count} unread'**
  String unreadCountLabel(int count);

  /// No description provided for @allCaughtUp.
  ///
  /// In en, this message translates to:
  /// **'All caught up'**
  String get allCaughtUp;

  /// No description provided for @noNotificationsDesc.
  ///
  /// In en, this message translates to:
  /// **'You\'re all caught up! New notifications will appear here when business events occur.'**
  String get noNotificationsDesc;

  /// No description provided for @couldNotOpenDialer.
  ///
  /// In en, this message translates to:
  /// **'Could not open the phone dialer.'**
  String get couldNotOpenDialer;

  /// No description provided for @contactSupport.
  ///
  /// In en, this message translates to:
  /// **'Contact Support'**
  String get contactSupport;

  /// No description provided for @callUsAt.
  ///
  /// In en, this message translates to:
  /// **'Call us at {phone} for any assistance.'**
  String callUsAt(String phone);

  /// No description provided for @frequentlyAsked.
  ///
  /// In en, this message translates to:
  /// **'Frequently asked'**
  String get frequentlyAsked;

  /// No description provided for @faqApproveSeedQ.
  ///
  /// In en, this message translates to:
  /// **'How do I approve a seed request?'**
  String get faqApproveSeedQ;

  /// No description provided for @faqApproveSeedA.
  ///
  /// In en, this message translates to:
  /// **'Open Seed Purchase, select a pending request, review its details, then choose Approve. Choose Reject to decline it.'**
  String get faqApproveSeedA;

  /// No description provided for @faqCreateVisitQ.
  ///
  /// In en, this message translates to:
  /// **'How do I create a new visit slot?'**
  String get faqCreateVisitQ;

  /// No description provided for @faqCreateVisitA.
  ///
  /// In en, this message translates to:
  /// **'Open Farm Visits and tap Schedule a visit. Choose the crop, date, and staff member, then submit.'**
  String get faqCreateVisitA;

  /// No description provided for @faqMarkPaidQ.
  ///
  /// In en, this message translates to:
  /// **'How do I mark a grain sale as paid?'**
  String get faqMarkPaidQ;

  /// No description provided for @faqMarkPaidA.
  ///
  /// In en, this message translates to:
  /// **'Open Grain Sales, select the sale, and choose Mark Paid after confirming the payment.'**
  String get faqMarkPaidA;

  /// No description provided for @monthlyReportsEyebrow.
  ///
  /// In en, this message translates to:
  /// **'MONTHLY REPORTS'**
  String get monthlyReportsEyebrow;

  /// No description provided for @reportsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reportsTitle;

  /// No description provided for @refreshLiveData.
  ///
  /// In en, this message translates to:
  /// **'Refresh live data'**
  String get refreshLiveData;

  /// No description provided for @billingSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by invoice #, memo, farmer ID...'**
  String get billingSearchHint;

  /// No description provided for @searchTransactions.
  ///
  /// In en, this message translates to:
  /// **'Search transactions'**
  String get searchTransactions;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// No description provided for @mobileRequired.
  ///
  /// In en, this message translates to:
  /// **'Mobile number is required.'**
  String get mobileRequired;

  /// No description provided for @enterValidMobile.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid 10-digit mobile number.'**
  String get enterValidMobile;

  /// No description provided for @passwordRequired.
  ///
  /// In en, this message translates to:
  /// **'Password is required.'**
  String get passwordRequired;

  /// No description provided for @passwordMinLength.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters.'**
  String get passwordMinLength;

  /// No description provided for @adminConsoleLoginTitle.
  ///
  /// In en, this message translates to:
  /// **'Sri Siva Sai Seeds Admin Console'**
  String get adminConsoleLoginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to manage operations for Sri Siva Sai Seeds'**
  String get loginSubtitle;

  /// No description provided for @farmVisitSingular.
  ///
  /// In en, this message translates to:
  /// **'Farm Visit'**
  String get farmVisitSingular;

  /// No description provided for @grainSaleSingular.
  ///
  /// In en, this message translates to:
  /// **'Grain Sale'**
  String get grainSaleSingular;

  /// No description provided for @inventoryShort.
  ///
  /// In en, this message translates to:
  /// **'Inventory'**
  String get inventoryShort;

  /// No description provided for @manageRequests.
  ///
  /// In en, this message translates to:
  /// **'Manage requests'**
  String get manageRequests;

  /// No description provided for @seedPurchaseRequestsTitle.
  ///
  /// In en, this message translates to:
  /// **'Seed Purchase Requests'**
  String get seedPurchaseRequestsTitle;

  /// No description provided for @seedPurchaseSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by farmer, seed or invoice...'**
  String get seedPurchaseSearchHint;

  /// No description provided for @failedToLoadSeedPurchases.
  ///
  /// In en, this message translates to:
  /// **'Failed to load seed purchases'**
  String get failedToLoadSeedPurchases;

  /// No description provided for @noSeedPurchasesFound.
  ///
  /// In en, this message translates to:
  /// **'No seed purchases found'**
  String get noSeedPurchasesFound;

  /// No description provided for @noRequestsMatchFilter.
  ///
  /// In en, this message translates to:
  /// **'No requests match the selected filter.'**
  String get noRequestsMatchFilter;

  /// No description provided for @stockLevels.
  ///
  /// In en, this message translates to:
  /// **'Stock levels'**
  String get stockLevels;

  /// No description provided for @addSeed.
  ///
  /// In en, this message translates to:
  /// **'Add Seed'**
  String get addSeed;

  /// No description provided for @seedsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search seeds by name or variety...'**
  String get seedsSearchHint;

  /// No description provided for @lowStock.
  ///
  /// In en, this message translates to:
  /// **'Low Stock'**
  String get lowStock;

  /// No description provided for @storageLocations.
  ///
  /// In en, this message translates to:
  /// **'Storage locations'**
  String get storageLocations;

  /// No description provided for @warehousesTitle.
  ///
  /// In en, this message translates to:
  /// **'Warehouses'**
  String get warehousesTitle;

  /// No description provided for @warehouseSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search warehouse by name, city, location...'**
  String get warehouseSearchHint;

  /// No description provided for @facilities.
  ///
  /// In en, this message translates to:
  /// **'Facilities'**
  String get facilities;

  /// No description provided for @totalCapacity.
  ///
  /// In en, this message translates to:
  /// **'Total Capacity'**
  String get totalCapacity;

  /// No description provided for @currentLoad.
  ///
  /// In en, this message translates to:
  /// **'Current Load'**
  String get currentLoad;

  /// No description provided for @avgOccupancy.
  ///
  /// In en, this message translates to:
  /// **'Avg Occupancy'**
  String get avgOccupancy;

  /// No description provided for @moreLabel.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get moreLabel;

  /// No description provided for @moreWithFilter.
  ///
  /// In en, this message translates to:
  /// **'More · {filter}'**
  String moreWithFilter(String filter);

  /// No description provided for @allLocations.
  ///
  /// In en, this message translates to:
  /// **'All Locations'**
  String get allLocations;

  /// No description provided for @nearOverFull.
  ///
  /// In en, this message translates to:
  /// **'Near/Over Full'**
  String get nearOverFull;

  /// No description provided for @noWarehousesFound.
  ///
  /// In en, this message translates to:
  /// **'No Warehouses Found'**
  String get noWarehousesFound;

  /// No description provided for @noWarehousesMatch.
  ///
  /// In en, this message translates to:
  /// **'No warehouses match \"{query}\".'**
  String noWarehousesMatch(String query);

  /// No description provided for @noWarehousesRegistered.
  ///
  /// In en, this message translates to:
  /// **'No warehouse facilities are currently registered on file.'**
  String get noWarehousesRegistered;

  /// No description provided for @addWarehouse.
  ///
  /// In en, this message translates to:
  /// **'Add Warehouse'**
  String get addWarehouse;

  /// No description provided for @farmerDeliveryBookings.
  ///
  /// In en, this message translates to:
  /// **'Farmer delivery bookings'**
  String get farmerDeliveryBookings;

  /// No description provided for @bookingSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by farmer or grain...'**
  String get bookingSearchHint;

  /// No description provided for @failedToLoadBookingSlots.
  ///
  /// In en, this message translates to:
  /// **'Failed to load booking slots'**
  String get failedToLoadBookingSlots;

  /// No description provided for @noBookingsFound.
  ///
  /// In en, this message translates to:
  /// **'No bookings found'**
  String get noBookingsFound;

  /// No description provided for @noBookingsForDate.
  ///
  /// In en, this message translates to:
  /// **'No bookings scheduled for the selected date.'**
  String get noBookingsForDate;

  /// No description provided for @bookingsWillAppearHere.
  ///
  /// In en, this message translates to:
  /// **'Farmer delivery bookings will appear here.'**
  String get bookingsWillAppearHere;

  /// No description provided for @fieldTeamSchedule.
  ///
  /// In en, this message translates to:
  /// **'Field team schedule'**
  String get fieldTeamSchedule;

  /// No description provided for @sendVisitReminders.
  ///
  /// In en, this message translates to:
  /// **'Send visit reminders'**
  String get sendVisitReminders;

  /// No description provided for @scheduleAVisit.
  ///
  /// In en, this message translates to:
  /// **'Schedule a visit'**
  String get scheduleAVisit;

  /// No description provided for @visitSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by farmer, crop or phone...'**
  String get visitSearchHint;

  /// No description provided for @unableToLoadVisits.
  ///
  /// In en, this message translates to:
  /// **'Unable to load farm visits.'**
  String get unableToLoadVisits;

  /// No description provided for @noVisitsHere.
  ///
  /// In en, this message translates to:
  /// **'No visits here'**
  String get noVisitsHere;

  /// No description provided for @noVisitsMatchFilter.
  ///
  /// In en, this message translates to:
  /// **'No farm visits match this filter.'**
  String get noVisitsMatchFilter;

  /// No description provided for @procurementDesk.
  ///
  /// In en, this message translates to:
  /// **'PROCUREMENT DESK'**
  String get procurementDesk;

  /// No description provided for @cropProcurement.
  ///
  /// In en, this message translates to:
  /// **'Crop Procurement'**
  String get cropProcurement;

  /// No description provided for @logCrop.
  ///
  /// In en, this message translates to:
  /// **'Log Crop'**
  String get logCrop;

  /// No description provided for @logManageCrops.
  ///
  /// In en, this message translates to:
  /// **'Log and manage crops received from farmers'**
  String get logManageCrops;

  /// No description provided for @grainSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search farmer or grain type...'**
  String get grainSearchHint;

  /// No description provided for @showMore.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get showMore;

  /// No description provided for @noGrainSalesFound.
  ///
  /// In en, this message translates to:
  /// **'No Grain Sales Found'**
  String get noGrainSalesFound;

  /// No description provided for @noGrainSalesMatch.
  ///
  /// In en, this message translates to:
  /// **'No procurement records match the current filter or search.'**
  String get noGrainSalesMatch;

  /// No description provided for @liveMandiPrices.
  ///
  /// In en, this message translates to:
  /// **'Live mandi prices'**
  String get liveMandiPrices;

  /// No description provided for @setRate.
  ///
  /// In en, this message translates to:
  /// **'Set Rate'**
  String get setRate;

  /// No description provided for @searchByCropType.
  ///
  /// In en, this message translates to:
  /// **'Search by crop type...'**
  String get searchByCropType;

  /// No description provided for @noMarketRatesConfigured.
  ///
  /// In en, this message translates to:
  /// **'No Market Rates Configured'**
  String get noMarketRatesConfigured;

  /// No description provided for @noMarketRatesDesc.
  ///
  /// In en, this message translates to:
  /// **'Rates set by Admins will appear here grouped by crop and grade.'**
  String get noMarketRatesDesc;

  /// No description provided for @noMatchingCrops.
  ///
  /// In en, this message translates to:
  /// **'No Matching Crops'**
  String get noMatchingCrops;

  /// No description provided for @noMatchingCropsDesc.
  ///
  /// In en, this message translates to:
  /// **'No crops match “{query}”. Clear the search to see all rates.'**
  String noMatchingCropsDesc(String query);

  /// No description provided for @farmerDirectory.
  ///
  /// In en, this message translates to:
  /// **'FARMER DIRECTORY'**
  String get farmerDirectory;

  /// No description provided for @globalFarmerDirectory.
  ///
  /// In en, this message translates to:
  /// **'GLOBAL FARMER DIRECTORY'**
  String get globalFarmerDirectory;

  /// No description provided for @allFarmersTitle.
  ///
  /// In en, this message translates to:
  /// **'All Farmers'**
  String get allFarmersTitle;

  /// No description provided for @searchByNameOrPhone.
  ///
  /// In en, this message translates to:
  /// **'Search by name or phone...'**
  String get searchByNameOrPhone;

  /// No description provided for @noFarmersFound.
  ///
  /// In en, this message translates to:
  /// **'No farmers found'**
  String get noFarmersFound;

  /// No description provided for @managersAdmin.
  ///
  /// In en, this message translates to:
  /// **'MANAGERS ADMIN'**
  String get managersAdmin;

  /// No description provided for @noManagersFound.
  ///
  /// In en, this message translates to:
  /// **'No managers found'**
  String get noManagersFound;

  /// No description provided for @tryDifferentNameOrPhone.
  ///
  /// In en, this message translates to:
  /// **'Try a different name or phone number.'**
  String get tryDifferentNameOrPhone;

  /// No description provided for @auditTrail.
  ///
  /// In en, this message translates to:
  /// **'AUDIT TRAIL'**
  String get auditTrail;

  /// No description provided for @eventLogsCount.
  ///
  /// In en, this message translates to:
  /// **'Event Logs · {count}'**
  String eventLogsCount(int count);

  /// No description provided for @refreshEventLogs.
  ///
  /// In en, this message translates to:
  /// **'Refresh event logs'**
  String get refreshEventLogs;

  /// No description provided for @allEvents.
  ///
  /// In en, this message translates to:
  /// **'All Events'**
  String get allEvents;

  /// No description provided for @searchActionEntityDetails.
  ///
  /// In en, this message translates to:
  /// **'Search action, entity or details...'**
  String get searchActionEntityDetails;

  /// No description provided for @noEventsFound.
  ///
  /// In en, this message translates to:
  /// **'No events found'**
  String get noEventsFound;

  /// No description provided for @bookingSlotsTitle.
  ///
  /// In en, this message translates to:
  /// **'Booking Slots'**
  String get bookingSlotsTitle;

  /// No description provided for @dateTbd.
  ///
  /// In en, this message translates to:
  /// **'Date TBD'**
  String get dateTbd;

  /// No description provided for @notSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get notSet;

  /// No description provided for @cropLabel.
  ///
  /// In en, this message translates to:
  /// **'Crop'**
  String get cropLabel;

  /// No description provided for @cropNotSpecified.
  ///
  /// In en, this message translates to:
  /// **'Crop not specified'**
  String get cropNotSpecified;

  /// No description provided for @unassigned.
  ///
  /// In en, this message translates to:
  /// **'Unassigned'**
  String get unassigned;

  /// No description provided for @officerAssigned.
  ///
  /// In en, this message translates to:
  /// **'Officer Assigned'**
  String get officerAssigned;

  /// No description provided for @mainVillage.
  ///
  /// In en, this message translates to:
  /// **'Main Village'**
  String get mainVillage;

  /// No description provided for @monthNumber.
  ///
  /// In en, this message translates to:
  /// **'Month {month}'**
  String monthNumber(int month);

  /// No description provided for @fieldPhoto.
  ///
  /// In en, this message translates to:
  /// **'Field Photo'**
  String get fieldPhoto;

  /// No description provided for @fieldPhotoLinkExpired.
  ///
  /// In en, this message translates to:
  /// **'Field photo link expired'**
  String get fieldPhotoLinkExpired;

  /// No description provided for @fieldPhotoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Field photo unavailable'**
  String get fieldPhotoUnavailable;

  /// No description provided for @loadingFieldPhoto.
  ///
  /// In en, this message translates to:
  /// **'Loading field photo...'**
  String get loadingFieldPhoto;

  /// No description provided for @visitLocation.
  ///
  /// In en, this message translates to:
  /// **'Visit Location'**
  String get visitLocation;

  /// No description provided for @visitReport.
  ///
  /// In en, this message translates to:
  /// **'Visit Report'**
  String get visitReport;

  /// No description provided for @scheduledDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Scheduled Date'**
  String get scheduledDateLabel;

  /// No description provided for @rescheduledDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Rescheduled Date'**
  String get rescheduledDateLabel;

  /// No description provided for @rescheduledWithDate.
  ///
  /// In en, this message translates to:
  /// **'Rescheduled: {date}'**
  String rescheduledWithDate(String date);

  /// No description provided for @fieldOfficerLabel.
  ///
  /// In en, this message translates to:
  /// **'Field Officer'**
  String get fieldOfficerLabel;

  /// No description provided for @actualDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Actual Date'**
  String get actualDateLabel;

  /// No description provided for @acresLabel.
  ///
  /// In en, this message translates to:
  /// **'Acres'**
  String get acresLabel;

  /// No description provided for @acresValue.
  ///
  /// In en, this message translates to:
  /// **'{acres} acres'**
  String acresValue(String acres);

  /// No description provided for @rescheduleAction.
  ///
  /// In en, this message translates to:
  /// **'Reschedule'**
  String get rescheduleAction;

  /// No description provided for @completeAction.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get completeAction;

  /// No description provided for @visitMarkedComplete.
  ///
  /// In en, this message translates to:
  /// **'This visit has been marked as complete.'**
  String get visitMarkedComplete;

  /// No description provided for @visitStatusNote.
  ///
  /// In en, this message translates to:
  /// **'This visit is {status}.'**
  String visitStatusNote(String status);

  /// No description provided for @showOriginal.
  ///
  /// In en, this message translates to:
  /// **'Show original'**
  String get showOriginal;

  /// No description provided for @showTranslated.
  ///
  /// In en, this message translates to:
  /// **'Show translated'**
  String get showTranslated;

  /// No description provided for @editLabel.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get editLabel;

  /// No description provided for @deleteLabel.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteLabel;

  /// No description provided for @gradePricesLabel.
  ///
  /// In en, this message translates to:
  /// **'Grade Prices'**
  String get gradePricesLabel;

  /// No description provided for @maxQtyLabel.
  ///
  /// In en, this message translates to:
  /// **'Max: {qty} kg'**
  String maxQtyLabel(String qty);

  /// No description provided for @moreCount.
  ///
  /// In en, this message translates to:
  /// **'+{count} more'**
  String moreCount(int count);

  /// No description provided for @qtlCapacityUsed.
  ///
  /// In en, this message translates to:
  /// **'{used} / {total} qtl capacity used'**
  String qtlCapacityUsed(String used, String total);

  /// No description provided for @overfillLabel.
  ///
  /// In en, this message translates to:
  /// **'OVERFILL'**
  String get overfillLabel;

  /// No description provided for @showAllLabel.
  ///
  /// In en, this message translates to:
  /// **'Show All'**
  String get showAllLabel;

  /// No description provided for @customPickLabel.
  ///
  /// In en, this message translates to:
  /// **'Custom Pick'**
  String get customPickLabel;

  /// No description provided for @todayLabel.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get todayLabel;

  /// No description provided for @bookingDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'BOOKING DETAILS'**
  String get bookingDetailsTitle;

  /// No description provided for @grainTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Grain Type'**
  String get grainTypeLabel;

  /// No description provided for @quantityLabel.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get quantityLabel;

  /// No description provided for @bookingDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Booking Date'**
  String get bookingDateLabel;

  /// No description provided for @warehouseHubLabel.
  ///
  /// In en, this message translates to:
  /// **'Warehouse Hub'**
  String get warehouseHubLabel;

  /// No description provided for @locationLabel.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get locationLabel;

  /// No description provided for @moreDetailsLabel.
  ///
  /// In en, this message translates to:
  /// **'More Details'**
  String get moreDetailsLabel;

  /// No description provided for @rejectRequestLabel.
  ///
  /// In en, this message translates to:
  /// **'Reject Request'**
  String get rejectRequestLabel;

  /// No description provided for @approveAndConfirmLabel.
  ///
  /// In en, this message translates to:
  /// **'Approve & Confirm'**
  String get approveAndConfirmLabel;

  /// No description provided for @callLabel.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get callLabel;

  /// No description provided for @rejectLabel.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get rejectLabel;

  /// No description provided for @approveLabel.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get approveLabel;

  /// No description provided for @typeLabel.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get typeLabel;

  /// No description provided for @flowLabel.
  ///
  /// In en, this message translates to:
  /// **'Flow'**
  String get flowLabel;

  /// No description provided for @datesLabel.
  ///
  /// In en, this message translates to:
  /// **'Dates'**
  String get datesLabel;

  /// No description provided for @debitLabel.
  ///
  /// In en, this message translates to:
  /// **'Debit'**
  String get debitLabel;

  /// No description provided for @creditLabel.
  ///
  /// In en, this message translates to:
  /// **'Credit'**
  String get creditLabel;

  /// No description provided for @seedPurchaseLabel.
  ///
  /// In en, this message translates to:
  /// **'Seed Purchase'**
  String get seedPurchaseLabel;

  /// No description provided for @grainSalePayoutLabel.
  ///
  /// In en, this message translates to:
  /// **'Grain Sale Payout'**
  String get grainSalePayoutLabel;

  /// No description provided for @cropTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Crop Type'**
  String get cropTypeLabel;

  /// No description provided for @assignedGradeLabel.
  ///
  /// In en, this message translates to:
  /// **'Assigned Grade'**
  String get assignedGradeLabel;

  /// No description provided for @rawIntakeLabel.
  ///
  /// In en, this message translates to:
  /// **'Raw Intake'**
  String get rawIntakeLabel;

  /// No description provided for @goodMaterialLabel.
  ///
  /// In en, this message translates to:
  /// **'Good Material'**
  String get goodMaterialLabel;

  /// No description provided for @wastageMoistureLabel.
  ///
  /// In en, this message translates to:
  /// **'Wastage / Moisture'**
  String get wastageMoistureLabel;

  /// No description provided for @procurementRateLabel.
  ///
  /// In en, this message translates to:
  /// **'Procurement Rate'**
  String get procurementRateLabel;

  /// No description provided for @createdLabel.
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get createdLabel;

  /// No description provided for @farmerIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Farmer ID'**
  String get farmerIdLabel;

  /// No description provided for @saleIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Sale ID'**
  String get saleIdLabel;

  /// No description provided for @totalPayoutAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Total Payout Amount'**
  String get totalPayoutAmountLabel;

  /// No description provided for @reviewAndApproveLabel.
  ///
  /// In en, this message translates to:
  /// **'Review & Approve'**
  String get reviewAndApproveLabel;

  /// No description provided for @updateYieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Update Yield'**
  String get updateYieldLabel;

  /// No description provided for @ratesPerQuintalLabel.
  ///
  /// In en, this message translates to:
  /// **'Rates per quintal'**
  String get ratesPerQuintalLabel;

  /// No description provided for @gradeShortLabel.
  ///
  /// In en, this message translates to:
  /// **'GRADE {grade}'**
  String gradeShortLabel(String grade);

  /// No description provided for @seedPurchasesUpper.
  ///
  /// In en, this message translates to:
  /// **'SEED PURCHASES'**
  String get seedPurchasesUpper;

  /// No description provided for @grainSalesUpper.
  ///
  /// In en, this message translates to:
  /// **'GRAIN SALES'**
  String get grainSalesUpper;

  /// No description provided for @bookingsUpper.
  ///
  /// In en, this message translates to:
  /// **'BOOKINGS'**
  String get bookingsUpper;

  /// No description provided for @creditsTitle.
  ///
  /// In en, this message translates to:
  /// **'Credits'**
  String get creditsTitle;

  /// No description provided for @creditLedgerEntries.
  ///
  /// In en, this message translates to:
  /// **'Credit ledger entries'**
  String get creditLedgerEntries;

  /// No description provided for @addCreditLabel.
  ///
  /// In en, this message translates to:
  /// **'Add Credit'**
  String get addCreditLabel;

  /// No description provided for @totalInvoicesLabel.
  ///
  /// In en, this message translates to:
  /// **'Total Invoices'**
  String get totalInvoicesLabel;

  /// No description provided for @allRecordsLabel.
  ///
  /// In en, this message translates to:
  /// **'All records'**
  String get allRecordsLabel;

  /// No description provided for @collectedLabel.
  ///
  /// In en, this message translates to:
  /// **'Collected'**
  String get collectedLabel;

  /// No description provided for @inflowCreditsLabel.
  ///
  /// In en, this message translates to:
  /// **'Inflow / Credits'**
  String get inflowCreditsLabel;

  /// No description provided for @payoutsLabel.
  ///
  /// In en, this message translates to:
  /// **'Payouts'**
  String get payoutsLabel;

  /// No description provided for @outflowDebitsLabel.
  ///
  /// In en, this message translates to:
  /// **'Outflow / Debits'**
  String get outflowDebitsLabel;

  /// No description provided for @pendingLabel.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get pendingLabel;

  /// No description provided for @unpaidBillsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} unpaid bills'**
  String unpaidBillsCount(int count);

  /// No description provided for @moreFilterLabel.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get moreFilterLabel;

  /// No description provided for @translationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Translation unavailable'**
  String get translationUnavailable;

  /// No description provided for @newRegistrationLabel.
  ///
  /// In en, this message translates to:
  /// **'New registration'**
  String get newRegistrationLabel;

  /// No description provided for @profileUpdateLabel.
  ///
  /// In en, this message translates to:
  /// **'Profile update'**
  String get profileUpdateLabel;

  /// No description provided for @requestedChangesTitle.
  ///
  /// In en, this message translates to:
  /// **'Requested Changes'**
  String get requestedChangesTitle;

  /// No description provided for @currentValueLabel.
  ///
  /// In en, this message translates to:
  /// **'Current value'**
  String get currentValueLabel;

  /// No description provided for @requestedValueLabel.
  ///
  /// In en, this message translates to:
  /// **'Requested value'**
  String get requestedValueLabel;

  /// No description provided for @addedLabel.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get addedLabel;

  /// No description provided for @clearedLabel.
  ///
  /// In en, this message translates to:
  /// **'Cleared'**
  String get clearedLabel;

  /// No description provided for @rejectReasonTitle.
  ///
  /// In en, this message translates to:
  /// **'Reject Profile Update'**
  String get rejectReasonTitle;

  /// No description provided for @rejectReasonHint.
  ///
  /// In en, this message translates to:
  /// **'Enter reason for rejection...'**
  String get rejectReasonHint;

  /// No description provided for @approveUpdateAction.
  ///
  /// In en, this message translates to:
  /// **'Approve Update'**
  String get approveUpdateAction;

  /// No description provided for @rejectUpdateAction.
  ///
  /// In en, this message translates to:
  /// **'Reject Update'**
  String get rejectUpdateAction;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'hi', 'te'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'hi':
      return AppLocalizationsHi();
    case 'te':
      return AppLocalizationsTe();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
