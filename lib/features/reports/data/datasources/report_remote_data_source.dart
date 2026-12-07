import '../../domain/entities/monthly_report.dart';

/// Remote source for admin monthly reports.
abstract class ReportRemoteDataSource {
  /// `GET /api/v1/admin/reports/monthly?month=YYYY-MM` (or `start_date`/`end_date`)
  Future<MonthlyReport> getMonthlyReport({
    required String accessToken,
    required String month,
    String? startDate,
    String? endDate,
  });
}
