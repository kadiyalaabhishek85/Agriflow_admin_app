import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'seed_invoice_data.dart';

/// Builds the downloadable seed-purchase invoice PDF from already-loaded
/// [SeedInvoiceData] only. Pure function: no I/O, no platform calls — unit
/// testable. [fontBytes] must be a Unicode TTF (Noto Sans) because the PDF
/// standard fonts cannot render the ₹ (U+20B9) currency glyph.
Future<Uint8List> buildSeedInvoicePdf(
  SeedInvoiceData data, {
  required Uint8List fontBytes,
  required Uint8List logoBytes,
  bool compress = true,
}) async {
  final font = pw.Font.ttf(ByteData.sublistView(fontBytes));
  final doc = pw.Document(compress: compress);
  final logo = pw.MemoryImage(logoBytes);
  final statusColor = switch (data.paymentStatus) {
    'paid' => PdfColors.green800,
    'failed' => PdfColors.red800,
    _ => PdfColors.orange800,
  };
  final statusBackground = switch (data.paymentStatus) {
    'paid' => PdfColors.green100,
    'failed' => PdfColors.red100,
    _ => PdfColors.orange100,
  };

  pw.Widget detailLine(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 5),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 68,
            child: pw.Text(
              label,
              style: pw.TextStyle(
                font: font,
                fontSize: 8,
                color: PdfColors.grey700,
              ),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value,
              style: pw.TextStyle(
                font: font,
                fontSize: 8.5,
                color: PdfColors.blueGrey900,
              ),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget detailCard(String title, List<pw.Widget> rows) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: PdfColors.blueGrey50,
        borderRadius: pw.BorderRadius.circular(9),
        border: pw.Border.all(color: PdfColors.blueGrey100),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            title.toUpperCase(),
            style: pw.TextStyle(
              font: font,
              fontSize: 8,
              color: PdfColors.blueGrey700,
            ),
          ),
          pw.SizedBox(height: 8),
          ...rows,
        ],
      ),
    );
  }

  pw.Widget tableText(
    String value, {
    bool header = false,
    bool bold = false,
    PdfColor? color,
    pw.TextAlign align = pw.TextAlign.left,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 9),
      child: pw.Text(
        value,
        textAlign: align,
        style: pw.TextStyle(
          font: font,
          fontSize: header ? 8 : 9,
          fontWeight: header || bold
              ? pw.FontWeight.bold
              : pw.FontWeight.normal,
          color: color ?? (header ? PdfColors.white : PdfColors.blueGrey900),
        ),
      ),
    );
  }

  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      build: (context) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Container(
              padding: const pw.EdgeInsets.only(bottom: 12),
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                  bottom: pw.BorderSide(color: PdfColors.green700, width: 1.2),
                ),
              ),
              child: pw.Row(
                children: [
                  pw.Container(
                    width: 54,
                    height: 54,
                    padding: const pw.EdgeInsets.all(2),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.white,
                      borderRadius: pw.BorderRadius.circular(8),
                      border: pw.Border.all(color: PdfColors.grey300),
                    ),
                    child: pw.Image(logo, fit: pw.BoxFit.contain),
                  ),
                  pw.SizedBox(width: 12),
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'Sri Siva Sai Seeds',
                          style: pw.TextStyle(
                            font: font,
                            fontSize: 16,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.blueGrey900,
                          ),
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          'AgriFlow',
                          style: pw.TextStyle(
                            font: font,
                            fontSize: 9,
                            color: PdfColors.blueGrey700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.Text(
                    'PURCHASE INVOICE',
                    style: pw.TextStyle(
                      font: font,
                      fontSize: 8,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.green800,
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 16),
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Expanded(
                  child: pw.Text(
                    'Seed Purchase Invoice',
                    style: pw.TextStyle(
                      font: font,
                      fontSize: 20,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.blueGrey900,
                    ),
                  ),
                ),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: pw.BoxDecoration(
                    color: statusBackground,
                    borderRadius: pw.BorderRadius.circular(12),
                  ),
                  child: pw.Text(
                    data.paymentStatus.toUpperCase(),
                    style: pw.TextStyle(
                      font: font,
                      fontSize: 8,
                      fontWeight: pw.FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 14),
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  child: detailCard('Invoice Details', [
                    detailLine('Invoice No.', data.invoiceNumber),
                    detailLine('Purchase ID', data.purchaseId),
                    detailLine('Order Date', data.orderDate),
                  ]),
                ),
                pw.SizedBox(width: 10),
                pw.Expanded(
                  child: detailCard('Billed To', [
                    detailLine('Farmer', data.farmerName),
                    if (data.farmerPhone.isNotEmpty)
                      detailLine('Phone', data.farmerPhone),
                    detailLine('Farmer ID', data.farmerId),
                  ]),
                ),
              ],
            ),
            pw.SizedBox(height: 16),
            pw.Table(
              border: pw.TableBorder.all(
                color: PdfColors.blueGrey100,
                width: 0.6,
              ),
              columnWidths: const {
                0: pw.FlexColumnWidth(3.2),
                1: pw.FlexColumnWidth(1.7),
                2: pw.FlexColumnWidth(1.6),
                3: pw.FlexColumnWidth(1.4),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(
                    color: PdfColors.blueGrey900,
                  ),
                  children: [
                    tableText('Seed item', header: true),
                    tableText('Quantity', header: true),
                    tableText(
                      'Price per kg',
                      header: true,
                      align: pw.TextAlign.right,
                    ),
                    tableText(
                      'Amount',
                      header: true,
                      align: pw.TextAlign.right,
                    ),
                  ],
                ),
                pw.TableRow(
                  children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(8),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            data.seedName,
                            style: pw.TextStyle(
                              font: font,
                              fontSize: 9,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.blueGrey900,
                            ),
                          ),
                          if (data.seedVariety.isNotEmpty)
                            pw.Padding(
                              padding: const pw.EdgeInsets.only(top: 3),
                              child: pw.Text(
                                'Variety: ${data.seedVariety}',
                                style: pw.TextStyle(
                                  font: font,
                                  fontSize: 8,
                                  color: PdfColors.grey700,
                                ),
                              ),
                            ),
                          pw.Padding(
                            padding: const pw.EdgeInsets.only(top: 3),
                            child: pw.Text(
                              'Seed ID: ${data.seedId}',
                              style: pw.TextStyle(
                                font: font,
                                fontSize: 7,
                                color: PdfColors.grey700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    tableText(data.quantity),
                    tableText(data.pricePerKg, align: pw.TextAlign.right),
                    tableText(
                      data.totalAmount,
                      bold: true,
                      align: pw.TextAlign.right,
                    ),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 18),
            pw.Align(
              alignment: pw.Alignment.centerRight,
              child: pw.Container(
                width: 230,
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: pw.BoxDecoration(
                  color: PdfColors.blueGrey900,
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'Grand total',
                      style: pw.TextStyle(
                        font: font,
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.white,
                      ),
                    ),
                    pw.Text(
                      data.totalAmount,
                      style: pw.TextStyle(
                        font: font,
                        fontSize: 17,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            pw.Spacer(),
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.only(top: 10),
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                  top: pw.BorderSide(color: PdfColors.grey300, width: 0.7),
                ),
              ),
              child: pw.Text(
                'Generated from the AgriFlow seed purchase record.',
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(
                  font: font,
                  fontSize: 8,
                  color: PdfColors.grey600,
                ),
              ),
            ),
          ],
        );
      },
    ),
  );

  return doc.save();
}
