import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../l10n/app_localizations.dart';
import '../../l10n/app_localizations_en.dart';
import '../network/api_client.dart';

/// Supported portal languages in AgriFlow Admin & Manager app.
enum AppLanguage {
  en('en', 'English'),
  te('te', 'తెలుగు'),
  hi('hi', 'हिन्दी');

  final String code;
  final String nativeLabel;
  const AppLanguage(this.code, this.nativeLabel);

  Locale get locale => Locale(code);

  static AppLanguage fromCode(String? code) {
    return AppLanguage.values.firstWhere(
      (lang) => lang.code == code,
      orElse: () => AppLanguage.en,
    );
  }
}

/// Manages active [Locale] with [SharedPreferences] persistence and optional
/// backend `preferred_language` sync via `PATCH /api/v1/users/me`.
class LocaleController extends ChangeNotifier {
  static const String _prefsKey = 'agriflow_locale';

  Locale _locale = const Locale('en');
  bool _loaded = false;
  ApiClient? _apiClient;

  Locale get locale => _locale;
  AppLanguage get currentLanguage => AppLanguage.fromCode(_locale.languageCode);
  bool get isLoaded => _loaded;

  void attachApiClient(ApiClient? client) {
    _apiClient = client;
  }

  Future<void> load() async {
    try {
      await Future.wait([
        initializeDateFormatting('en_IN'),
        initializeDateFormatting('te'),
        initializeDateFormatting('hi'),
      ]);
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefsKey);
      if (saved != null && (saved == 'en' || saved == 'te' || saved == 'hi')) {
        _locale = Locale(saved);
      } else {
        _locale = const Locale('en');
      }
    } catch (_) {
      _locale = const Locale('en');
    } finally {
      _loaded = true;
      notifyListeners();
    }
  }

  Future<void> setLocale(
    AppLanguage language, {
    ApiClient? apiClient,
  }) async {
    if (_locale.languageCode == language.code) return;
    _locale = language.locale;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, language.code);
    } catch (_) {
      // Non-fatal if SharedPreferences fails in tests
    }

    final client = apiClient ?? _apiClient;
    if (client != null) {
      try {
        await client.patch(
          '/api/v1/users/me',
          body: {'preferred_language': language.code},
        );
      } catch (_) {
        // Non-blocking: local preference is already active and persisted
      }
    }
  }
}

class LocaleScope extends InheritedNotifier<LocaleController> {
  const LocaleScope({
    super.key,
    required LocaleController controller,
    required super.child,
  }) : super(notifier: controller);

  static LocaleController? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<LocaleScope>()?.notifier;
  }

  static LocaleController of(BuildContext context) {
    final controller = maybeOf(context);
    assert(controller != null, 'No LocaleScope found in widget tree.');
    return controller!;
  }
}

extension AppLocalizationContextX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this) ?? AppLocalizationsEn();
}

/// Ensures ASCII 0-9 digits in every language while translating written month/weekday names.
String formatLocalizedDate(DateTime date, Locale locale, {String pattern = 'dd MMM yyyy'}) {
  final lang = locale.languageCode;
  final targetLocale = lang == 'en' ? 'en_IN' : lang;
  try {
    final formatted = DateFormat(pattern, targetLocale).format(date);
    return _toAsciiDigits(formatted);
  } catch (_) {
    return _toAsciiDigits(DateFormat(pattern).format(date));
  }
}

String _toAsciiDigits(String input) {
  const teluguZero = 0x0C66;
  const devanagariZero = 0x0966;
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    if (rune >= teluguZero && rune <= teluguZero + 9) {
      buffer.writeCharCode('0'.codeUnitAt(0) + (rune - teluguZero));
    } else if (rune >= devanagariZero && rune <= devanagariZero + 9) {
      buffer.writeCharCode('0'.codeUnitAt(0) + (rune - devanagariZero));
    } else {
      buffer.writeCharCode(rune);
    }
  }
  return buffer.toString();
}

String translateApiStatus(AppLocalizations l10n, String? status) {
  switch ((status ?? '').trim().toLowerCase()) {
    case 'all':
      return l10n.statusAll;
    case 'pending':
      return l10n.statusPending;
    case 'pending_review':
      return l10n.statusPendingReview;
    case 'scheduled':
      return l10n.statusScheduled;
    case 'confirmed':
      return l10n.statusConfirmed;
    case 'delivered':
      return l10n.statusDelivered;
    case 'inspected':
      return l10n.statusInspected;
    case 'completed':
      return l10n.statusCompleted;
    case 'cancelled':
      return l10n.statusCancelled;
    case 'approved':
      return l10n.statusApproved;
    case 'rejected':
      return l10n.statusRejected;
    case 'paid':
      return l10n.statusPaid;
    case 'active':
      return l10n.statusActive;
    case 'suspended':
      return l10n.statusSuspended;
    case 'inactive':
      return l10n.statusInactive;
    case 'received':
      return l10n.statusReceived;
    case 'failed':
      return l10n.statusFailed;
    case 'overdue':
      return l10n.statusOverdue;
    case 'in_progress':
    case 'inprogress':
      return l10n.statusInProgress;
    case 'good':
      return l10n.statusGood;
    case 'open':
      return l10n.statusOpen;
    case 'upcoming':
      return l10n.statusUpcoming;
    case 'full':
      return l10n.statusFull;
    case 'bad':
      return l10n.statusBad;
    default:
      return (status ?? '').isEmpty ? l10n.unknown : status!;
  }
}

String translateApiRole(AppLocalizations l10n, String? role) {
  switch ((role ?? '').trim().toLowerCase()) {
    case 'super_admin':
      return l10n.roleSuperAdmin;
    case 'admin':
      return l10n.roleAdmin;
    case 'manager':
      return l10n.roleManager;
    case 'farmer':
      return l10n.roleFarmer;
    default:
      return role ?? l10n.roleManager;
  }
}
