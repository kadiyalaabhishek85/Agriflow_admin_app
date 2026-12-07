import 'package:flutter/foundation.dart';

import '../../../../core/network/error_sanitizer.dart';
import '../../domain/entities/monthly_report.dart';
import '../../domain/entities/reports_exception.dart';
import '../../domain/repositories/report_repository.dart';

/// State management controller for the Monthly Reports module (M7-2).
class ReportController extends ChangeNotifier {
  final ReportRepository repository;
  final String accessToken;

  ReportController({required this.repository, required this.accessToken});

  static const List<String> _monthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  final DateTime _now = DateTime.now();
  MonthlyReport? _report;
  bool _isLoading = false;
  String? _errorMessage;
  late String _month = _formatMonth(_now.year, _now.month);
  DateTime? _customStartDate;
  DateTime? _customEndDate;

  static String _formatMonth(int year, int month) =>
      '$year-${month.toString().padLeft(2, '0')}';

  static String _isoDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static String _displayDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')} ${_monthNames[d.month - 1]} ${d.year}';

  MonthlyReport? get report => _report;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get month => _month;
  DateTime? get customStartDate => _customStartDate;
  DateTime? get customEndDate => _customEndDate;
  bool get isCustomRange =>
      _customStartDate != null && _customEndDate != null;

  /// Human-readable month or custom date range label, e.g. `Sep 2026` or `04 Dec 2026 – 31 Dec 2026`.
  String get monthLabel {
    if (_customStartDate != null && _customEndDate != null) {
      return '${_displayDate(_customStartDate!)} – ${_displayDate(_customEndDate!)}';
    }
    final parts = _month.split('-');
    final year = int.tryParse(parts[0]) ?? 0;
    final monthIndex = (int.tryParse(parts[1]) ?? 1) - 1;
    if (monthIndex < 0 || monthIndex > 11) return _month;
    return '${_monthNames[monthIndex]} $year';
  }

  /// Period subtitle shown inside the report card.
  String periodLabelFor(MonthlyReport report) {
    if (isCustomRange) {
      return 'Period: $monthLabel';
    }
    return 'Period: $monthLabel (${report.month})';
  }

  /// Loads the currently selected month (first render or explicit refresh).
  Future<void> loadReport({bool refresh = false}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _report = await repository.getMonthlyReport(
        accessToken: accessToken,
        month: _month,
        startDate: _customStartDate != null ? _isoDate(_customStartDate!) : null,
        endDate: _customEndDate != null ? _isoDate(_customEndDate!) : null,
      );
    } on ReportsException catch (e) {
      _errorMessage = e.message;
      if (refresh) _report = null;
    } catch (e) {
      _errorMessage = ErrorSanitizer.sanitize(
        e,
        defaultAction: 'Loading report',
      );
      if (refresh) _report = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Moves one month back and reloads the report for that month.
  Future<void> goToPreviousMonth() => _shiftMonth(-1);

  /// Moves one month forward and reloads the report for that month.
  Future<void> goToNextMonth() => _shiftMonth(1);

  /// Jumps directly to a user-selected custom start & end date range and reloads.
  Future<void> setDateRange(DateTime start, DateTime end) async {
    final s = DateTime(start.year, start.month, start.day);
    final e = DateTime(end.year, end.month, end.day);
    _customStartDate = s.isAfter(e) ? e : s;
    _customEndDate = s.isAfter(e) ? s : e;
    _month = _formatMonth(_customStartDate!.year, _customStartDate!.month);
    await loadReport();
  }

  /// Jumps directly to a user-selected custom date's month and reloads.
  Future<void> setCustomDate(DateTime date) async {
    final target = _formatMonth(date.year, date.month);
    _customStartDate = null;
    _customEndDate = null;
    if (target == _month && _report != null) return;
    _month = target;
    await loadReport();
  }

  DateTime get selectedDate {
    if (_customStartDate != null) return _customStartDate!;
    final parts = _month.split('-');
    final year = int.tryParse(parts[0]) ?? _now.year;
    final month = int.tryParse(parts[1]) ?? _now.month;
    return DateTime(year, month, 1);
  }

  Future<void> _shiftMonth(int delta) async {
    _customStartDate = null;
    _customEndDate = null;
    final parts = _month.split('-');
    final year = int.parse(parts[0]);
    final month = int.parse(parts[1]);
    final shifted = DateTime(year, month + delta);
    _month = _formatMonth(shifted.year, shifted.month);
    await loadReport();
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }
}
