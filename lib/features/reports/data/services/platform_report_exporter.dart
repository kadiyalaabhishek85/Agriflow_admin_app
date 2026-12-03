import 'package:flutter/foundation.dart'
    show FlutterError, TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_file_dialog/flutter_file_dialog.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../seed_purchase/domain/services/seed_invoice_web_saver.dart';
import '../../domain/entities/monthly_report.dart';
import '../../domain/report_export/report_export_builder.dart';
import '../../domain/services/report_exporter.dart';

typedef ReportPdfBuilderFn =
    Future<Uint8List> Function(
      MonthlyReport report,
      String monthLabel,
      Uint8List fontBytes,
      Uint8List? logoBytes,
    );
typedef ReportCsvBuilderFn =
    Uint8List Function(MonthlyReport report, String monthLabel);
typedef ReportFileSaverFn =
    Future<String?> Function(Uint8List bytes, String fileName, String mimeType);
typedef ReportFileOpenerFn =
    Future<bool> Function(String location, String mimeType);
typedef ReportFontLoaderFn = Future<Uint8List> Function();
typedef ReportLogoLoaderFn = Future<Uint8List?> Function();

/// Cross-platform (Web + Android) exporter for Monthly Reports (PDF & CSV).
class PlatformReportExporter implements ReportExporter {
  final ReportPdfBuilderFn buildPdf;
  final ReportCsvBuilderFn buildCsv;
  final ReportFileSaverFn saveFile;
  final ReportFileOpenerFn openFile;
  final ReportFontLoaderFn loadFont;
  final ReportLogoLoaderFn loadLogo;
  final bool autoOpenOnMobile;

  PlatformReportExporter({
    ReportPdfBuilderFn? buildPdf,
    ReportCsvBuilderFn? buildCsv,
    ReportFileSaverFn? saveFile,
    ReportFileOpenerFn? openFile,
    ReportFontLoaderFn? loadFont,
    ReportLogoLoaderFn? loadLogo,
    bool? autoOpenOnMobile,
  }) : buildPdf = buildPdf ?? _defaultBuildPdf,
       buildCsv = buildCsv ?? buildMonthlyReportCsv,
       saveFile = saveFile ?? _defaultSaveFile,
       openFile = openFile ?? _defaultOpenFile,
       loadFont = loadFont ?? _loadFontFromBundle,
       loadLogo = loadLogo ?? _loadLogoFromBundle,
       autoOpenOnMobile =
           autoOpenOnMobile ??
           (!kIsWeb &&
               (defaultTargetPlatform == TargetPlatform.android ||
                   defaultTargetPlatform == TargetPlatform.iOS));

  @override
  Future<ReportExportResult> export({
    required MonthlyReport report,
    required String monthLabel,
    required ReportExportFormat format,
  }) async {
    final safeMonth = report.month.replaceAll(RegExp(r'[^0-9A-Za-z_-]'), '_');
    final isPdf = format == ReportExportFormat.pdf;
    final fileName = isPdf
        ? 'AgriFlow_Report_$safeMonth.pdf'
        : 'AgriFlow_Report_$safeMonth.csv';
    final mimeType = isPdf ? 'application/pdf' : 'text/csv';

    final Uint8List bytes;
    try {
      if (isPdf) {
        final fontBytes = await loadFont();
        final logoBytes = await loadLogo();
        bytes = await buildPdf(report, monthLabel, fontBytes, logoBytes);
      } else {
        bytes = buildCsv(report, monthLabel);
      }
      if (bytes.isEmpty) {
        return const ReportExportResult(
          success: false,
          message: ReportMessages.buildFailure,
        );
      }
    } catch (_) {
      return const ReportExportResult(
        success: false,
        message: ReportMessages.buildFailure,
      );
    }

    try {
      final location = await saveFile(bytes, fileName, mimeType);
      if (location == null) {
        return const ReportExportResult(
          success: false,
          message: ReportMessages.cancelled,
        );
      }
      var message = isPdf
          ? ReportMessages.pdfExportSuccess
          : ReportMessages.csvExportSuccess;
      if (autoOpenOnMobile) {
        try {
          if (!await openFile(location, mimeType)) {
            message = isPdf
                ? ReportMessages.pdfSavedButNotOpened
                : ReportMessages.csvSavedButNotOpened;
          }
        } on PlatformException {
          message = isPdf
              ? ReportMessages.pdfSavedButNotOpened
              : ReportMessages.csvSavedButNotOpened;
        } on MissingPluginException {
          message = isPdf
              ? ReportMessages.pdfSavedButNotOpened
              : ReportMessages.csvSavedButNotOpened;
        }
      }
      return ReportExportResult(
        success: true,
        message: message,
        location: location,
      );
    } on PlatformException catch (e) {
      if (e.code.toLowerCase().contains('permission')) {
        return const ReportExportResult(
          success: false,
          message: ReportMessages.permissionDenied,
        );
      }
      return const ReportExportResult(
        success: false,
        message: ReportMessages.saveFailure,
      );
    } catch (_) {
      return const ReportExportResult(
        success: false,
        message: ReportMessages.saveFailure,
      );
    }
  }

  static Future<Uint8List> _defaultBuildPdf(
    MonthlyReport report,
    String monthLabel,
    Uint8List fontBytes,
    Uint8List? logoBytes,
  ) {
    return buildMonthlyReportPdf(
      report,
      monthLabel,
      fontBytes: fontBytes,
      logoBytes: logoBytes,
    );
  }

  static Future<String?> _defaultSaveFile(
    Uint8List bytes,
    String fileName,
    String mimeType,
  ) {
    if (kIsWeb) {
      return saveInvoiceBytesOnWeb(bytes, fileName, mimeType: mimeType);
    }
    return FlutterFileDialog.saveFile(
      params: SaveFileDialogParams(
        data: bytes,
        fileName: fileName,
        mimeTypesFilter: <String>[mimeType],
      ),
    );
  }

  static Future<bool> _defaultOpenFile(String location, String mimeType) async {
    final parsed = Uri.tryParse(location);
    if (parsed == null) return false;
    final uri = parsed.hasScheme ? parsed : Uri.file(location);
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  static Future<Uint8List> _loadFontFromBundle() async {
    final data = await rootBundle.load('assets/fonts/NotoSans-Regular.ttf');
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  static Future<Uint8List?> _loadLogoFromBundle() async {
    try {
      final data = await rootBundle.load(
        'assets/images/sri_siva_sai_seeds_logo.png',
      );
      return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    } on FlutterError {
      return null;
    }
  }
}
