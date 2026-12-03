import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'billing_receipt_data.dart';

/// Builds the downloadable invoice-receipt PDF from verified
/// [BillingReceiptData] only. Pure function: no I/O, no platform calls —
/// unit testable. [fontBytes] must be a Unicode TTF (Noto Sans) because the
/// PDF standard fonts cannot render the ₹ (U+20B9) currency glyph.
Future<Uint8List> buildReceiptPdf(
  BillingReceiptData data, {
  required Uint8List fontBytes,
  Uint8List? logoBytes,
  bool compress = true,
}) async {
  final font = pw.Font.ttf(ByteData.sublistView(fontBytes));
  final doc = pw.Document(compress: compress);
  final logo = logoBytes == null ? null : pw.MemoryImage(logoBytes);

  pw.Widget row(String label, String value, {PdfColor? valueColor}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 5),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 138,
            child: pw.Text(
              label,
              style: pw.TextStyle(
                font: font,
                fontSize: 11,
                color: PdfColors.grey700,
              ),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value,
              style: pw.TextStyle(
                font: font,
                fontSize: 11,
                color: valueColor ?? PdfColors.grey900,
              ),
            ),
          ),
        ],
      ),
    );
  }

  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      build: (context) {
        final children = <pw.Widget>[
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: PdfColors.green50,
              borderRadius: pw.BorderRadius.circular(12),
              border: pw.Border.all(color: PdfColors.green200),
            ),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                if (logo != null) ...[
                  pw.Container(
                    width: 58,
                    height: 58,
                    padding: const pw.EdgeInsets.all(4),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.white,
                      borderRadius: pw.BorderRadius.circular(8),
                    ),
                    child: pw.Image(logo, fit: pw.BoxFit.contain),
                  ),
                  pw.SizedBox(width: 14),
                ],
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'SRI SIVA SAI SEEDS',
                        style: pw.TextStyle(
                          font: font,
                          fontSize: 19,
                          color: PdfColors.grey900,
                        ),
                      ),
                      pw.SizedBox(height: 3),
                      pw.Text(
                        'Payment Records',
                        style: pw.TextStyle(
                          font: font,
                          fontSize: 11,
                          color: PdfColors.grey700,
                        ),
                      ),
                      pw.SizedBox(height: 7),
                      pw.Text(
                        'INVOICE RECEIPT',
                        style: pw.TextStyle(
                          font: font,
                          fontSize: 12,
                          color: PdfColors.green800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 18),
          row('Invoice Number:', data.invoiceNumber),
          row(
            'Status:',
            data.status,
            valueColor: data.status == 'COMPLETED'
                ? PdfColors.green800
                : data.status == 'FAILED'
                ? PdfColors.red800
                : PdfColors.orange800,
          ),
          row('Transaction Type:', data.category),
          row('Date & Time:', data.dateTime),
          row('Farmer / Account:', data.farmerName),
          if (data.phone != null) row('Phone:', data.phone!),
          if (data.referenceId != null) row('Reference ID:', data.referenceId!),
          pw.SizedBox(height: 10),
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey100,
              borderRadius: pw.BorderRadius.circular(10),
              border: pw.Border.all(color: PdfColors.grey300),
            ),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'RECORDED AMOUNT',
                        style: pw.TextStyle(
                          font: font,
                          fontSize: 10,
                          color: PdfColors.grey700,
                        ),
                      ),
                      pw.SizedBox(height: 5),
                      pw.Text(
                        data.direction,
                        style: pw.TextStyle(
                          font: font,
                          fontSize: 10,
                          color: PdfColors.grey700,
                        ),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(width: 8),
                pw.Text(
                  data.amount,
                  style: pw.TextStyle(
                    font: font,
                    fontSize: 20,
                    color: PdfColors.green800,
                  ),
                ),
              ],
            ),
          ),
          if (data.description != null) ...[
            pw.SizedBox(height: 16),
            row('Description:', data.description!),
          ],
          pw.SizedBox(height: 24),
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.only(top: 10),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                top: pw.BorderSide(color: PdfColors.grey300, width: 0.8),
              ),
            ),
            child: pw.Text(
              'This receipt reflects the transaction amount in the recorded ledger.',
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(
                font: font,
                fontSize: 9,
                color: PdfColors.grey600,
              ),
            ),
          ),
        ];

        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: children,
        );
      },
    ),
  );

  return doc.save();
}
