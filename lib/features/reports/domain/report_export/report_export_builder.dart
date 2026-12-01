import 'dart:convert';
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../entities/monthly_report.dart';

/// Builds a formatted A4 PDF report for the selected month using verified
/// [MonthlyReport] metrics. [fontBytes] must contain NotoSans TTF so ₹ renders.
Future<Uint8List> buildMonthlyReportPdf(
  MonthlyReport report,
  String monthLabel, {
  required Uint8List fontBytes,
  Uint8List? logoBytes,
  bool compress = true,
}) async {
  final font = pw.Font.ttf(ByteData.sublistView(fontBytes));
  final logo = logoBytes == null ? null : pw.MemoryImage(logoBytes);
  final doc = pw.Document(compress: compress);

  pw.Widget metricRow(String label, String value) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300, width: 0.6),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
      ),
      child: pw.Row(
        children: [
          pw.Expanded(
            child: pw.Text(
              label,
              style: pw.TextStyle(
                font: font,
                fontSize: 11,
                color: PdfColors.grey700,
              ),
            ),
          ),
          pw.SizedBox(width: 12),
          pw.Text(
            value,
            textAlign: pw.TextAlign.right,
            style: pw.TextStyle(
              font: font,
              fontSize: 13,
              color: PdfColors.grey900,
            ),
          ),
        ],
      ),
    );
  }

  final generatedAt = DateTime.now().toIso8601String().split('T').first;

  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      // A 44pt inset keeps all content within common printer-safe margins.
      margin: const pw.EdgeInsets.all(44),
      build: (context) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              if (logo != null) ...[
                pw.Image(logo, width: 42, height: 42, fit: pw.BoxFit.contain),
                pw.SizedBox(width: 12),
              ],
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'SRI SIVA SAI SEEDS',
                    style: pw.TextStyle(
                      font: font,
                      fontSize: 16,
                      color: PdfColors.grey900,
                    ),
                  ),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    'Monthly Operations Report',
                    style: pw.TextStyle(
                      font: font,
                      fontSize: 10,
                      color: PdfColors.grey600,
                    ),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 12),
          pw.Divider(color: PdfColors.grey400, thickness: 0.8),
          pw.SizedBox(height: 10),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Period: $monthLabel (${report.month})',
                style: pw.TextStyle(
                  font: font,
                  fontSize: 12,
                  color: PdfColors.green900,
                ),
              ),
              pw.Text(
                'Generated: $generatedAt',
                style: pw.TextStyle(
                  font: font,
                  fontSize: 9,
                  color: PdfColors.grey600,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 16),
          metricRow(
            'Seed Purchases',
            MonthlyReport.formatAmount(report.totalSeedPurchasesAmount),
          ),
          pw.SizedBox(height: 8),
          metricRow(
            'Grain Sales',
            MonthlyReport.formatAmount(report.totalGrainSalesAmount),
          ),
          pw.SizedBox(height: 8),
          metricRow(
            'Total Bookings',
            MonthlyReport.formatCount(report.totalBookings),
          ),
          pw.SizedBox(height: 8),
          metricRow(
            'New Farmers',
            MonthlyReport.formatCount(report.newFarmers),
          ),
          pw.SizedBox(height: 20),
          pw.Divider(color: PdfColors.grey400, thickness: 0.8),
          pw.SizedBox(height: 6),
          pw.Center(
            child: pw.Text(
              'AgriFlow · Monthly Operations Report',
              style: pw.TextStyle(
                font: font,
                fontSize: 9,
                color: PdfColors.grey600,
              ),
            ),
          ),
        ],
      ),
    ),
  );

  return doc.save();
}

String _csvCell(String raw) {
  if (raw.contains(',') || raw.contains('"') || raw.contains('\n')) {
    return '"${raw.replaceAll('"', '""')}"';
  }
  return raw;
}

/// Builds a UTF-8 CSV export from the verified [MonthlyReport].
Uint8List buildMonthlyReportCsv(MonthlyReport report, String monthLabel) {
  final buffer = StringBuffer()
    ..writeln(
      'Month,Period Label,Seed Purchases (INR),Grain Sales (INR),Total Bookings,New Farmers',
    )
    ..writeln(
      [
        _csvCell(report.month),
        _csvCell(monthLabel),
        _csvCell(report.totalSeedPurchasesAmount),
        _csvCell(report.totalGrainSalesAmount),
        '${report.totalBookings}',
        '${report.newFarmers}',
      ].join(','),
    );
  return Uint8List.fromList(utf8.encode(buffer.toString()));
}
