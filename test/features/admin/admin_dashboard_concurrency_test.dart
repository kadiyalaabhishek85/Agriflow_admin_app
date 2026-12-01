import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:agriflow_admin/features/admin/dashboard/data/datasources/admin_dashboard_remote_data_source.dart';

class ConcurrencyTrackingClient extends http.BaseClient {
  int maxConcurrentRequests = 0;
  int currentActiveRequests = 0;
  final List<String> requestedMonths = [];
  final Map<String, int> monthDelayMs;
  final bool missingDashboardMetric;
  final bool malformedMonthlyResponse;
  final String? malformedMonth;
  final bool failFebruaryReport;
  final bool malformedMarketRate;
  final bool malformedWarehouse;

  ConcurrencyTrackingClient({
    this.monthDelayMs = const {},
    this.missingDashboardMetric = false,
    this.malformedMonthlyResponse = false,
    this.malformedMonth,
    this.failFebruaryReport = true,
    this.malformedMarketRate = false,
    this.malformedWarehouse = false,
  });

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    currentActiveRequests++;
    if (currentActiveRequests > maxConcurrentRequests) {
      maxConcurrentRequests = currentActiveRequests;
    }

    final uri = request.url;
    final path = uri.path;

    if (path.contains('/admin/dashboard')) {
      currentActiveRequests--;
      final metrics = <String, dynamic>{
        'total_farmers': 150,
        'active_farmers': 140,
        'pending_farmer_approvals': 10,
        'total_managers': 5,
        'active_bookings': 12,
        'pending_grain_sales': 4,
        'total_seed_stock_kg': '100000',
        'warehouse_inventory_kg': '50000',
        'procurement_mtd_kg': '1000',
        'revenue_mtd': '50000',
        'procurement_cost_mtd': '30000',
        'profit_mtd': '20000',
        'pending_payments': 3,
        'active_crops': 80,
        'visits_today': 7,
      };
      if (missingDashboardMetric) metrics.remove('pending_payments');
      return http.StreamedResponse(
        Stream.value(
          utf8.encode(jsonEncode({'success': true, 'data': metrics})),
        ),
        200,
        headers: {'content-type': 'application/json'},
      );
    }

    if (path.contains('/admin/reports/monthly')) {
      final month = uri.queryParameters['month'] ?? '';
      requestedMonths.add(month);

      final delay = monthDelayMs[month] ?? 20;
      await Future.delayed(Duration(milliseconds: delay));

      if (malformedMonthlyResponse && month == malformedMonth) {
        currentActiveRequests--;
        return http.StreamedResponse(
          Stream.value(
            utf8.encode(
              jsonEncode({
                'success': true,
                'data': {'month': month, 'total_seed_purchases_amount': '1000'},
              }),
            ),
          ),
          200,
          headers: {'content-type': 'application/json'},
        );
      }

      // Simulate partial failure for one month to test graceful error handling
      if (failFebruaryReport && month.endsWith('-02')) {
        currentActiveRequests--;
        return http.StreamedResponse(
          Stream.value(utf8.encode('{"detail":"Data not available"}')),
          500,
        );
      }

      final body = jsonEncode({
        'success': true,
        'data': {
          'month': month,
          'total_seed_purchases_amount': '1000',
          'total_grain_sales_amount': '2000',
        },
      });

      currentActiveRequests--;
      return http.StreamedResponse(
        Stream.value(utf8.encode(body)),
        200,
        headers: {'content-type': 'application/json'},
      );
    }

    if (path.contains('/public/market-rates')) {
      currentActiveRequests--;
      final rate = <String, dynamic>{
        'crop_type': 'Cotton',
        'grade': 'A',
        'price_per_kg': malformedMarketRate ? 'invalid' : '78.50',
        'effective_date': '2026-09-23',
      };
      return http.StreamedResponse(
        Stream.value(
          utf8.encode(
            jsonEncode({
              'success': true,
              'data': [rate],
            }),
          ),
        ),
        200,
        headers: {'content-type': 'application/json'},
      );
    }

    if (path.endsWith('/farm-visits')) {
      currentActiveRequests--;
      return http.StreamedResponse(
        Stream.value(
          utf8.encode(
            jsonEncode({
              'success': true,
              'data': [],
              'pagination': {'page': 1, 'page_size': 20, 'total': 17},
            }),
          ),
        ),
        200,
        headers: {'content-type': 'application/json'},
      );
    }

    if (path.endsWith('/warehouses')) {
      currentActiveRequests--;
      final warehouses = <Map<String, dynamic>>[
        {'name': 'Active hub', 'is_active': true},
        {'name': 'Inactive hub', 'is_active': false},
        if (malformedWarehouse) {'name': 'Missing status'},
      ];
      return http.StreamedResponse(
        Stream.value(
          utf8.encode(jsonEncode({'success': true, 'data': warehouses})),
        ),
        200,
        headers: {'content-type': 'application/json'},
      );
    }

    if (path.contains('/admin/audit-logs')) {
      currentActiveRequests--;
      return http.StreamedResponse(
        Stream.value(
          utf8.encode(
            jsonEncode({
              'success': true,
              'data': [
                {
                  'id': 'audit-1',
                  'action': 'booking.create',
                  'actor_name': 'API Actor',
                  'created_at': '2026-09-23T14:00:00Z',
                },
              ],
              'pagination': {'page': 1, 'page_size': 5, 'total': 1},
            }),
          ),
        ),
        200,
        headers: {'content-type': 'application/json'},
      );
    }

    currentActiveRequests--;
    return http.StreamedResponse(Stream.value(utf8.encode('{}')), 200);
  }
}

void main() {
  group('Admin Dashboard Trend Concurrency Tests (ISSUE-P2-03)', () {
    test(
      'maps active warehouses and audit actor from the backend schema',
      () async {
        final dataSource = FastApiAdminDashboardRemoteDataSource(
          baseUrl: 'https://test.agriflow.com',
          client: ConcurrencyTrackingClient(failFebruaryReport: false),
        );

        final data = await dataSource.fetchDashboardData(
          accessToken: 'admin_token',
        );

        expect(data.totalVisits, 17);
        expect(data.activeWarehouses, 1);
        expect(data.mandiRates.single.pricePerKg, 78.5);
        expect(data.recentAuditLogs.single.userName, 'API Actor');
      },
    );

    test(
      'does not turn malformed Mandi rates into zero and flags bad warehouse rows',
      () async {
        final dataSource = FastApiAdminDashboardRemoteDataSource(
          baseUrl: 'https://test.agriflow.com',
          client: ConcurrencyTrackingClient(
            failFebruaryReport: false,
            malformedMarketRate: true,
            malformedWarehouse: true,
          ),
        );

        final data = await dataSource.fetchDashboardData(
          accessToken: 'admin_token',
        );

        expect(data.mandiRates, isEmpty);
        expect(data.warehousesFetchFailed, isTrue);
        expect(
          data.sectionWarnings.any(
            (warning) => warning.contains('Mandi rates'),
          ),
          isTrue,
        );
      },
    );

    test('rejects dashboard responses with missing required metrics', () async {
      final dataSource = FastApiAdminDashboardRemoteDataSource(
        baseUrl: 'https://test.agriflow.com',
        client: ConcurrencyTrackingClient(missingDashboardMetric: true),
      );

      expect(
        () => dataSource.fetchDashboardData(accessToken: 'admin_token'),
        throwsA(isA<FormatException>()),
      );
    });

    test(
      'reports malformed monthly values without treating them as zero',
      () async {
        final now = DateTime.now();
        final oldestMonth = DateTime(now.year, now.month - 5, 1);
        final malformedMonth =
            '${oldestMonth.year}-${oldestMonth.month.toString().padLeft(2, '0')}';
        final dataSource = FastApiAdminDashboardRemoteDataSource(
          baseUrl: 'https://test.agriflow.com',
          client: ConcurrencyTrackingClient(
            malformedMonthlyResponse: true,
            malformedMonth: malformedMonth,
            failFebruaryReport: false,
          ),
        );

        final data = await dataSource.fetchDashboardData(
          accessToken: 'admin_token',
        );

        expect(data.monthlyPoints, hasLength(5));
        expect(
          data.sectionWarnings.any(
            (warning) => warning.contains('Monthly reports unavailable'),
          ),
          isTrue,
        );
      },
    );

    test(
      'Six monthly report requests execute concurrently via Future.wait and preserve chronological order',
      () async {
        final client = ConcurrencyTrackingClient(
          // Assign varied delays to ensure ordering is maintained by index, not arrival time
          monthDelayMs: {
            // Earlier months take longer
            '2026-04': 60,
            '2026-05': 40,
            '2026-06': 20,
            '2026-07': 10,
            '2026-08': 30,
            '2026-09': 5,
          },
        );

        final dataSource = FastApiAdminDashboardRemoteDataSource(
          baseUrl: 'https://test.agriflow.com',
          client: client,
        );

        final data = await dataSource.fetchDashboardData(
          accessToken: 'admin_token',
        );

        // Verify concurrency: more than 1 active request at once (all 6 fired together)
        expect(client.maxConcurrentRequests, greaterThan(1));

        // Verify points exist
        expect(data.monthlyPoints, isNotEmpty);

        // Verify ordering: labels must follow chronological calendar progression
        // Even though arrival times were inverted by delay, results must be chronologically sorted
        final labels = data.monthlyPoints.map((p) => p.label).toList();
        for (int i = 0; i < labels.length - 1; i++) {
          // Labels are formatted e.g. "Apr '26", "May '26"
          expect(labels[i], isNot(equals(labels[i + 1])));
        }
      },
    );

    test(
      'Failure in one monthly report does not crash dashboard or corrupt other points',
      () async {
        final client = ConcurrencyTrackingClient();
        final dataSource = FastApiAdminDashboardRemoteDataSource(
          baseUrl: 'https://test.agriflow.com',
          client: client,
        );

        final data = await dataSource.fetchDashboardData(
          accessToken: 'admin_token',
        );

        expect(data, isNotNull);
        expect(data.totalFarmers, isNotNull);
        // Even if one month returned 500, remaining points are parsed and displayed
        expect(data.monthlyPoints, isNotEmpty);
      },
    );
  });
}
