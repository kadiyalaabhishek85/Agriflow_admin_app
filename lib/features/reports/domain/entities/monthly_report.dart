import 'package:flutter/foundation.dart';

/// Monthly report entity (`MonthlyReportResponse` from
/// `GET /api/v1/admin/reports/monthly?month=YYYY-MM`).
///
/// Amount fields are strings in the contract; parsed for display only.
@immutable
class MonthlyReport {
  final String month;
  final String totalSeedPurchasesAmount;
  final String totalGrainSalesAmount;
  final int totalBookings;
  final int newFarmers;

  const MonthlyReport({
    required this.month,
    required this.totalSeedPurchasesAmount,
    required this.totalGrainSalesAmount,
    required this.totalBookings,
    required this.newFarmers,
  });

  factory MonthlyReport.fromJson(Map<String, dynamic> json) {
    return MonthlyReport(
      month: (json['month'] as String?) ?? '',
      totalSeedPurchasesAmount:
          (json['total_seed_purchases_amount'] as String?) ?? '0',
      totalGrainSalesAmount:
          (json['total_grain_sales_amount'] as String?) ?? '0',
      totalBookings: (json['total_bookings'] as num?)?.toInt() ?? 0,
      newFarmers: (json['new_farmers'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'month': month,
    'total_seed_purchases_amount': totalSeedPurchasesAmount,
    'total_grain_sales_amount': totalGrainSalesAmount,
    'total_bookings': totalBookings,
    'new_farmers': newFarmers,
  };

  double get seedPurchasesValue =>
      double.tryParse(totalSeedPurchasesAmount) ?? 0;
  double get grainSalesValue => double.tryParse(totalGrainSalesAmount) ?? 0;

  /// Formats a monetary amount with Indian digit grouping and an INR symbol.
  /// Unparseable values are kept visible rather than silently changed to zero.
  static String formatAmount(String raw) {
    final value = double.tryParse(raw);
    if (value == null || !value.isFinite) return raw;

    final negative = value < 0;
    final abs = value.abs();
    final rounded = abs.toStringAsFixed(2);
    final parts = rounded.split('.');
    final intPart = int.tryParse(parts.first) ?? abs.truncate();
    final sign = negative ? '-' : '';
    final decimals = abs == abs.truncateToDouble() ? '' : '.${parts.last}';
    return '₹$sign${_groupIndianDigits(intPart)}$decimals';
  }

  /// Formats a count without a currency symbol, using Indian digit grouping.
  static String formatCount(int value) {
    final sign = value < 0 ? '-' : '';
    return '$sign${_groupIndianDigits(value.abs())}';
  }

  static String _groupIndianDigits(int value) {
    final digits = value.toString();
    if (digits.length <= 3) return digits;

    final chunks = <String>[digits.substring(digits.length - 3)];
    var rest = digits.substring(0, digits.length - 3);
    while (rest.length > 2) {
      chunks.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    chunks.insert(0, rest);
    return chunks.join(',');
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MonthlyReport &&
          other.month == month &&
          other.totalSeedPurchasesAmount == totalSeedPurchasesAmount &&
          other.totalGrainSalesAmount == totalGrainSalesAmount &&
          other.totalBookings == totalBookings &&
          other.newFarmers == newFarmers);

  @override
  int get hashCode => Object.hash(
    month,
    totalSeedPurchasesAmount,
    totalGrainSalesAmount,
    totalBookings,
    newFarmers,
  );
}
