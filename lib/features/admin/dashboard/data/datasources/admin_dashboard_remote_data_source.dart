import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:agriflow_admin/core/network/api_client.dart';
import 'package:agriflow_admin/features/auth/domain/entities/auth_exception.dart';
import 'package:agriflow_admin/features/dashboard/shared/presentation/widgets/dashboard_chart_card.dart';
import 'package:agriflow_admin/features/dashboard/shared/presentation/widgets/dashboard_mandi_strip.dart';
import 'package:agriflow_admin/features/admin/dashboard/domain/entities/admin_dashboard_data.dart';

abstract class AdminDashboardRemoteDataSource {
  Future<AdminDashboardData> fetchDashboardData({required String accessToken});
}

class FastApiAdminDashboardRemoteDataSource
    implements AdminDashboardRemoteDataSource {
  static const String defaultBaseUrl = ApiClient.defaultBaseUrl;
  static const String apiPrefix = '/api/v1';

  final String baseUrl;
  final http.Client client;
  final ApiClient? apiClient;

  FastApiAdminDashboardRemoteDataSource({
    String? baseUrl,
    http.Client? client,
    this.apiClient,
  }) : baseUrl = ApiClient.normalizeBaseUrl(
         baseUrl ?? apiClient?.baseUrl ?? defaultBaseUrl,
       ),
       client = client ?? http.Client();

  Future<http.Response> _get(
    String path, {
    required String accessToken,
    Map<String, dynamic>? queryParams,
    Duration timeout = const Duration(seconds: 20),
    bool authenticated = true,
  }) async {
    final uri = _uri(path, queryParams);
    final authClient = apiClient;
    if (authenticated && authClient != null) {
      return authClient.get(uri, timeout: timeout);
    }
    return client
        .get(uri, headers: authenticated ? _headers(token: accessToken) : null)
        .timeout(timeout);
  }

  Uri _uri(String path, [Map<String, dynamic>? queryParams]) {
    final base = Uri.parse('$baseUrl$apiPrefix$path');
    if (queryParams != null && queryParams.isNotEmpty) {
      return base.replace(queryParameters: queryParams);
    }
    return base;
  }

  Map<String, String> _headers({required String token}) => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    'Authorization': 'Bearer $token',
  };

  @override
  Future<AdminDashboardData> fetchDashboardData({
    required String accessToken,
  }) async {
    try {
      // 1. Fetch Primary Admin Dashboard KPI Metrics
      final dashboardResponse = await _get(
        '/admin/dashboard',
        accessToken: accessToken,
        timeout: const Duration(seconds: 35),
      );

      final dashboardJson = _parseResponse(dashboardResponse);
      final summaryData = dashboardJson['data'];
      const requiredDashboardFields = [
        'total_farmers',
        'active_farmers',
        'pending_farmer_approvals',
        'total_managers',
        'active_bookings',
        'pending_grain_sales',
        'total_seed_stock_kg',
        'warehouse_inventory_kg',
        'procurement_mtd_kg',
        'revenue_mtd',
        'procurement_cost_mtd',
        'profit_mtd',
        'pending_payments',
        'active_crops',
        'visits_today',
      ];
      if (summaryData is! Map<String, dynamic>) {
        throw const FormatException(
          'Dashboard response is missing its data object.',
        );
      }
      final invalidDashboardFields = requiredDashboardFields.where((field) {
        final value = summaryData[field];
        return value == null || num.tryParse(value.toString()) == null;
      }).toList();
      if (invalidDashboardFields.isNotEmpty) {
        throw FormatException(
          'Dashboard response has missing or invalid metrics: ${invalidDashboardFields.join(', ')}.',
        );
      }

      final sectionWarnings = <String>[];

      // 2. Fetch Mandi Rates
      List<MandiRateItem> mandiRates = [];
      try {
        final ratesResponse = await _get(
          '/public/market-rates',
          accessToken: accessToken,
          authenticated: false,
          timeout: const Duration(seconds: 20),
        );
        if (ratesResponse.statusCode == 200) {
          final ratesJson = jsonDecode(ratesResponse.body);
          if (ratesJson is Map<String, dynamic> && ratesJson['data'] is List) {
            var invalidRate = false;
            for (final item in ratesJson['data'] as List) {
              if (item is! Map<String, dynamic>) {
                invalidRate = true;
                continue;
              }
              final cropType = item['crop_type']?.toString();
              final grade = item['grade']?.toString();
              final price = num.tryParse(
                item['price_per_kg']?.toString() ?? '',
              );
              final effectiveDate = item['effective_date']?.toString();
              if (cropType == null ||
                  cropType.isEmpty ||
                  grade == null ||
                  grade.isEmpty ||
                  price == null ||
                  effectiveDate == null ||
                  DateTime.tryParse(effectiveDate) == null) {
                invalidRate = true;
                continue;
              }
              mandiRates.add(
                MandiRateItem(
                  cropType: cropType,
                  grade: grade,
                  pricePerKg: price.toDouble(),
                  effectiveDate: effectiveDate,
                ),
              );
            }
            if (invalidRate) {
              sectionWarnings.add(
                'Some Mandi rates unavailable (unexpected response)',
              );
            }
          } else {
            sectionWarnings.add(
              'Mandi rates unavailable (unexpected response)',
            );
          }
        } else {
          sectionWarnings.add(
            'Mandi rates unavailable (HTTP ${ratesResponse.statusCode})',
          );
        }
      } catch (_) {
        sectionWarnings.add('Mandi rates unavailable');
      }

      // 3. Fetch Monthly Reports for Trend Chart (current & past 5 months)
      List<MonthlyChartPoint> monthlyPoints = [];
      final unavailableMonths = <String>[];
      bool sawUnauthorized = false;
      try {
        final now = DateTime.now();
        final List<String> months = [];
        for (int i = 5; i >= 0; i--) {
          final d = DateTime(now.year, now.month - i, 1);
          final monthStr = '${d.year}-${d.month.toString().padLeft(2, '0')}';
          months.add(monthStr);
        }

        final reportFutures = months.map((m) async {
          try {
            final repRes = await _get(
              '/admin/reports/monthly',
              accessToken: accessToken,
              queryParams: {'month': m},
              timeout: const Duration(seconds: 20),
            );
            if (repRes.statusCode == 401) {
              sawUnauthorized = true;
              return null;
            }
            if (repRes.statusCode == 200) {
              final repJson = jsonDecode(repRes.body);
              if (repJson is! Map<String, dynamic> ||
                  repJson['data'] is! Map<String, dynamic>) {
                unavailableMonths.add(m);
                return null;
              }
              final rData = repJson['data'] as Map<String, dynamic>;
              final seedValue = rData['total_seed_purchases_amount'];
              final grainValue = rData['total_grain_sales_amount'];
              final seedAmt = num.tryParse(seedValue?.toString() ?? '');
              final grainAmt = num.tryParse(grainValue?.toString() ?? '');
              if (rData['month']?.toString() != m ||
                  seedAmt == null ||
                  grainAmt == null) {
                unavailableMonths.add(m);
                return null;
              }
              final totalMonthRevenue =
                  seedAmt.toDouble() + grainAmt.toDouble();
              final monthLabel = _formatMonthLabel(m);
              return MonthlyChartPoint(
                label: monthLabel,
                value: totalMonthRevenue,
              );
            } else {
              unavailableMonths.add(m);
            }
          } on AuthException {
            rethrow;
          } catch (_) {
            unavailableMonths.add(m);
          }
          return null;
        });

        final results = await Future.wait(reportFutures);
        if (sawUnauthorized) {
          throw const AuthException(
            message: 'Session expired. Please log in again.',
            statusCode: 401,
          );
        }
        for (final pt in results) {
          if (pt != null) {
            monthlyPoints.add(pt);
          }
        }
      } on AuthException {
        rethrow;
      } catch (_) {
        // Recorded below if no points returned
      }

      if (monthlyPoints.isEmpty) {
        sectionWarnings.add('Monthly trend chart unavailable');
      }
      if (unavailableMonths.isNotEmpty) {
        sectionWarnings.add(
          'Monthly reports unavailable for ${unavailableMonths.map(_formatMonthLabel).join(', ')}',
        );
      }

      // 4. Fetch Total Visits count from /farm-visits
      int totalVisitsCount = 0;
      bool visitsFetchFailed = false;
      try {
        final visitsRes = await _get(
          '/farm-visits',
          accessToken: accessToken,
          timeout: const Duration(seconds: 20),
        );
        if (visitsRes.statusCode == 401) {
          throw const AuthException(
            message: 'Session expired. Please log in again.',
            statusCode: 401,
          );
        }
        if (visitsRes.statusCode == 200) {
          final vJson = jsonDecode(visitsRes.body);
          final pagination = vJson is Map<String, dynamic>
              ? vJson['pagination']
              : null;
          final total = pagination is Map<String, dynamic>
              ? pagination['total']
              : null;
          if (total is num) {
            totalVisitsCount = total.toInt();
          } else {
            visitsFetchFailed = true;
            sectionWarnings.add(
              'Farm visits count unavailable (unexpected response)',
            );
          }
        } else {
          visitsFetchFailed = true;
          sectionWarnings.add(
            'Farm visits count unavailable (HTTP ${visitsRes.statusCode})',
          );
        }
      } on AuthException {
        rethrow;
      } catch (_) {
        visitsFetchFailed = true;
        sectionWarnings.add('Farm visits count unavailable');
      }

      // 5. Fetch Active Warehouses count
      int warehousesCount = 0;
      bool warehousesFetchFailed = false;
      try {
        final whRes = await _get(
          '/warehouses',
          accessToken: accessToken,
          timeout: const Duration(seconds: 20),
        );
        if (whRes.statusCode == 401) {
          throw const AuthException(
            message: 'Session expired. Please log in again.',
            statusCode: 401,
          );
        }
        if (whRes.statusCode == 200) {
          final whJson = jsonDecode(whRes.body);
          if (whJson is Map<String, dynamic> && whJson['data'] is List) {
            var invalidWarehouse = false;
            for (final warehouse in whJson['data'] as List) {
              if (warehouse is! Map<String, dynamic> ||
                  warehouse['is_active'] is! bool) {
                invalidWarehouse = true;
                continue;
              }
              if (warehouse['is_active'] == true) warehousesCount++;
            }
            if (invalidWarehouse) {
              warehousesFetchFailed = true;
              sectionWarnings.add(
                'Warehouse count unavailable (unexpected response)',
              );
            }
          } else {
            warehousesFetchFailed = true;
            sectionWarnings.add(
              'Warehouse count unavailable (unexpected response)',
            );
          }
        } else {
          warehousesFetchFailed = true;
          sectionWarnings.add(
            'Warehouse count unavailable (HTTP ${whRes.statusCode})',
          );
        }
      } on AuthException {
        rethrow;
      } catch (_) {
        warehousesFetchFailed = true;
        sectionWarnings.add('Warehouse count unavailable');
      }

      // 6. Fetch Recent Audit Logs
      List<AdminAuditItem> auditLogs = [];
      try {
        final auditRes = await _get(
          '/admin/audit-logs',
          accessToken: accessToken,
          queryParams: {'page': '1', 'page_size': '5'},
          timeout: const Duration(seconds: 20),
        );
        if (auditRes.statusCode == 401) {
          throw const AuthException(
            message: 'Session expired. Please log in again.',
            statusCode: 401,
          );
        }
        if (auditRes.statusCode == 200) {
          final aJson = jsonDecode(auditRes.body);
          if (aJson is Map<String, dynamic> && aJson['data'] is List) {
            auditLogs = (aJson['data'] as List)
                .map(
                  (item) =>
                      AdminAuditItem.fromJson(item as Map<String, dynamic>),
                )
                .toList();
          } else {
            sectionWarnings.add(
              'Recent activity unavailable (unexpected response)',
            );
          }
        } else {
          sectionWarnings.add(
            'Recent activity unavailable (HTTP ${auditRes.statusCode})',
          );
        }
      } on AuthException {
        rethrow;
      } catch (_) {
        sectionWarnings.add('Recent activity unavailable');
      }

      return AdminDashboardData.fromJson(
        summaryJson: summaryData,
        monthlyPoints: monthlyPoints,
        mandiRates: mandiRates,
        recentAuditLogs: auditLogs,
        totalVisits: totalVisitsCount,
        activeWarehouses: warehousesCount,
        sectionWarnings: sectionWarnings,
        visitsFetchFailed: visitsFetchFailed,
        warehousesFetchFailed: warehousesFetchFailed,
      );
    } on SocketException catch (_) {
      throw const AuthException(
        message:
            'Network connection unavailable. Please check your internet connection.',
        isNetworkError: true,
      );
    } on TimeoutException catch (_) {
      throw const AuthException(
        message: 'Server request timed out. Please try again later.',
        isNetworkError: true,
      );
    }
  }

  String _formatMonthLabel(String yyyyMm) {
    try {
      final parts = yyyyMm.split('-');
      if (parts.length == 2) {
        final m = int.tryParse(parts[1]) ?? 1;
        const monthNames = [
          '',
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
        return monthNames[m];
      }
    } catch (_) {}
    return yyyyMm;
  }

  Map<String, dynamic> _parseResponse(http.Response response) {
    Map<String, dynamic> jsonBody;
    try {
      jsonBody = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e) {
      throw AuthException(
        message: 'Unexpected server response (HTTP ${response.statusCode})',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonBody;
    }

    final errorObj = jsonBody['error'];
    String message = 'Dashboard request failed (HTTP ${response.statusCode})';
    String? code;

    if (errorObj is Map<String, dynamic>) {
      message = errorObj['message']?.toString() ?? message;
      code = errorObj['code']?.toString();
    } else if (jsonBody['message'] != null) {
      message = jsonBody['message'].toString();
    }

    throw AuthException(
      message: message,
      errorCode: code,
      statusCode: response.statusCode,
    );
  }
}
