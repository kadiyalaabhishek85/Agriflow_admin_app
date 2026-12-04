import 'dart:convert';

import 'package:agriflow_admin/features/grain_sales/data/datasources/grain_sale_remote_data_source.dart';
import 'package:agriflow_admin/features/grain_sales/presentation/widgets/update_yield_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('UpdateYieldSheet live calculation and amount adjustment', () {
    testWidgets(
      'displays live calculation, recalculates total on rate/kg edits, supports manual total override + reset',
      (tester) async {
        double? submittedGood;
        double? submittedWastage;
        double? submittedRate;
        double? submittedTotal;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: UpdateYieldSheet(
                  goodMaterialKg: '3000.00',
                  wastageKg: '2000.00',
                  pricePerKg: '300.00',
                  totalAmount: '900000.00',
                  isSubmitting: false,
                  onSubmit: ({
                    required goodMaterialKg,
                    required wastageKg,
                  }) async => true,
                  onSubmitWithAmount: ({
                    required goodMaterialKg,
                    required wastageKg,
                    pricePerKg,
                    totalAmount,
                  }) async {
                    submittedGood = goodMaterialKg;
                    submittedWastage = wastageKg;
                    submittedRate = pricePerKg;
                    submittedTotal = totalAmount;
                    return true;
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Initial calculation summary
        expect(
          find.byKey(const Key('update_yield_calculation_summary')),
          findsOneWidget,
        );
        expect(find.text('5000.00 kg (50.00 qtl)'), findsOneWidget);
        expect(find.text('₹300.00/kg (₹30000/qtl)'), findsOneWidget);
        expect(find.text('3000.00 kg × ₹300.00'), findsOneWidget);
        expect(
          tester
              .widget<Text>(
                find.byKey(const Key('update_yield_calculated_total_text')),
              )
              .data,
          '₹900000.00',
        );

        // Edit Rate -> Total Amount recalculates automatically
        await tester.enterText(
          find.byKey(const Key('update_yield_rate_per_kg')),
          '320',
        );
        await tester.pumpAndSettle();

        expect(find.text('3000.00 kg × ₹320.00'), findsOneWidget);
        expect(
          tester
              .widget<Text>(
                find.byKey(const Key('update_yield_calculated_total_text')),
              )
              .data,
          '₹960000.00',
        );

        // Manually override Total Amount -> effective rate & reset button appear
        await tester.enterText(
          find.byKey(const Key('update_yield_total_amount')),
          '975000',
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('update_yield_reset_amount_btn')),
          findsOneWidget,
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(const Key('update_yield_calculated_total_text')),
              )
              .data,
          '₹975000.00',
        );

        // Reset restores Rate * Good Material
        await tester.ensureVisible(
          find.byKey(const Key('update_yield_reset_amount_btn')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('update_yield_reset_amount_btn')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('update_yield_reset_amount_btn')),
          findsNothing,
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(const Key('update_yield_calculated_total_text')),
              )
              .data,
          '₹960000.00',
        );

        // Adjust Total Amount again and submit
        await tester.ensureVisible(
          find.byKey(const Key('update_yield_total_amount')),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('update_yield_total_amount')),
          '970000',
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const Key('update_yield_submit_btn')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('update_yield_submit_btn')));
        await tester.pumpAndSettle();

        expect(submittedGood, 3000.0);
        expect(submittedWastage, 2000.0);
        expect(submittedRate, 323.33);
        expect(submittedTotal, 970000.0);
      },
    );

    testWidgets(
      'rejects zero values with Zeros cannot be accepted alert and blocks submission',
      (tester) async {
        var submitted = false;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: UpdateYieldSheet(
                  goodMaterialKg: '0.00',
                  wastageKg: '0.00',
                  pricePerKg: '0.00',
                  totalAmount: '0.00',
                  isSubmitting: false,
                  onSubmit: ({
                    required goodMaterialKg,
                    required wastageKg,
                  }) async {
                    submitted = true;
                    return true;
                  },
                  onSubmitWithAmount: ({
                    required goodMaterialKg,
                    required wastageKg,
                    pricePerKg,
                    totalAmount,
                  }) async {
                    submitted = true;
                    return true;
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('update_yield_good_kg')),
          '0',
        );
        await tester.enterText(
          find.byKey(const Key('update_yield_wastage_kg')),
          '0',
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const Key('update_yield_submit_btn')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('update_yield_submit_btn')));
        await tester.pumpAndSettle();

        expect(submitted, isFalse);
        expect(
          find.textContaining('Zeros cannot be accepted'),
          findsAtLeastNWidgets(1),
        );
      },
    );
  });

  group('FastApiGrainSaleRemoteDataSource optional amount overrides', () {
    test('updateGrainYieldWithAmount includes price_per_kg and total_amount when provided', () async {
      Map<String, dynamic>? capturedJson;
      final client = MockClient((request) async {
        expect(request.method, 'PATCH');
        expect(request.url.path, '/api/v1/grain-sales/sale-42/yield');
        capturedJson = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'data': {
              'id': 'sale-42',
              'farmer_id': 'farmer-1',
              'grain_type': 'Cotton',
              'grade': 'B',
              'raw_material_kg': 5000.0,
              'good_material_kg': 3000.0,
              'wastage_kg': 2000.0,
              'price_per_kg': 320.0,
              'total_amount': 960000.0,
              'status': 'received',
              'created_at': '2026-12-01T17:17:00Z',
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final ds = FastApiGrainSaleRemoteDataSource(client: client);
      final updated = await ds.updateGrainYieldWithAmount(
        accessToken: 'token',
        saleId: 'sale-42',
        goodMaterialKg: 3000.0,
        wastageKg: 2000.0,
        pricePerKg: 320.0,
        totalAmount: 960000.0,
      );

      expect(capturedJson, {
        'good_material_kg': 3000.0,
        'wastage_kg': 2000.0,
        'price_per_kg': 320.0,
        'total_amount': 960000.0,
      });
      expect(updated.pricePerKg, '320.0');
      expect(updated.totalAmount, '960000.0');
    });

    test('reviewGrainSaleWithAmount sends price_per_kg and total_amount when provided', () async {
      Map<String, dynamic>? capturedJson;
      final client = MockClient((request) async {
        expect(request.method, 'PATCH');
        expect(request.url.path, '/api/v1/grain-sales/sale-42/review');
        capturedJson = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'data': {
              'id': 'sale-42',
              'farmer_id': 'farmer-1',
              'grain_type': 'Cotton',
              'grade': 'B',
              'raw_material_kg': 5000.0,
              'good_material_kg': 3000.0,
              'wastage_kg': 2000.0,
              'price_per_kg': 315.0,
              'total_amount': 945000.0,
              'status': 'approved',
              'created_at': '2026-12-01T17:17:00Z',
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final ds = FastApiGrainSaleRemoteDataSource(client: client);
      final approved = await ds.reviewGrainSaleWithAmount(
        accessToken: 'token',
        saleId: 'sale-42',
        bookingSlotId: 'slot-1',
        goodQuantityKg: 3000.0,
        badQuantityKg: 2000.0,
        approve: true,
        pricePerKg: 315.0,
        totalAmount: 945000.0,
      );

      expect(capturedJson, {
        'booking_slot_id': 'slot-1',
        'good_quantity_kg': 3000.0,
        'bad_quantity_kg': 2000.0,
        'approve': true,
        'price_per_kg': 315.0,
        'total_amount': 945000.0,
      });
      expect(approved.status, 'approved');
      expect(approved.totalAmount, '945000.0');
    });
  });
}
