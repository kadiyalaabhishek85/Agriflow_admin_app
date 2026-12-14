import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../data/services/android_receipt_downloader.dart';
import '../../domain/entities/billing_transaction_item.dart';
import '../../domain/receipt/billing_receipt_data.dart';
import '../../domain/services/receipt_downloader.dart';
import '../../../../core/widgets/sheet_drag_handle.dart';

/// Modal bottom sheet displaying a verified Invoice / Transaction Receipt.
class BillingReceiptSheet extends StatefulWidget {
  final BillingTransactionItem item;
  final VoidCallback? onPay;

  /// Injectable export service; defaults to the production Android
  /// downloader. Tests pass a fake so no platform channel is touched.
  final ReceiptDownloader? downloader;

  const BillingReceiptSheet({
    super.key,
    required this.item,
    this.onPay,
    this.downloader,
  });

  static Future<void> show(
    BuildContext context, {
    required BillingTransactionItem item,
    VoidCallback? onPay,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => BillingReceiptSheet(item: item, onPay: onPay),
    );
  }

  @override
  State<BillingReceiptSheet> createState() => _BillingReceiptSheetState();
}

class _BillingReceiptSheetState extends State<BillingReceiptSheet> {
  bool _isDownloading = false;
  String? _statusMessage;
  String? _statusLocation;
  bool _statusIsError = false;

  BillingReceiptData get _data => BillingReceiptData.from(widget.item);

  Future<void> _openInvoicePreview() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (ctx) => _InvoicePreviewPage(
          item: widget.item,
          data: _data,
          onDownload: _downloadReceipt,
        ),
      ),
    );
  }

  /// Generates the receipt PDF from verified data and saves it through the
  /// SAF system picker (Android/iOS) or browser download (Web).
  /// Duplicate taps are ignored while in flight.
  Future<void> _downloadReceipt() async {
    if (_isDownloading) return;
    setState(() {
      _isDownloading = true;
      _statusMessage = null;
      _statusLocation = null;
    });

    final downloader = widget.downloader ?? AndroidReceiptDownloader();
    ReceiptDownloadResult result;
    try {
      result = await downloader.download(data: _data);
    } catch (_) {
      result = const ReceiptDownloadResult(
        success: false,
        message: ReceiptMessages.saveFailure,
      );
    }

    if (!mounted) return;
    setState(() {
      _isDownloading = false;
      _statusIsError = !result.success;
      _statusMessage = result.message;
      _statusLocation = result.success ? result.location : null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isCredit = widget.item.isCredit;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        top: 20,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      // Scrollable so the Download/Copy actions stay reachable on short
      // screens (320x568) even when the receipt content exceeds the height.
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Drag handle
            SheetDragHandle(),
            const SizedBox(height: 16),

            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppColors.canopyLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.receipt_long_rounded,
                          color: AppColors.canopy,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Invoice Receipt',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.manrope(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.text,
                              ),
                            ),
                            Text(
                              'Payment Records',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.manrope(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 20,
                    color: AppColors.textMuted,
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  splashRadius: 20,
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Amount Card
            Container(
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
              decoration: BoxDecoration(
                color: isCredit ? AppColors.goodBg : AppColors.badBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isCredit
                      ? AppColors.good.withValues(alpha: 0.2)
                      : AppColors.bad.withValues(alpha: 0.2),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        isCredit
                            ? Icons.arrow_downward_rounded
                            : Icons.arrow_upward_rounded,
                        size: 18,
                        color: isCredit ? AppColors.good : AppColors.bad,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        isCredit ? 'CREDIT / RECEIVED' : 'DEBIT / PAYOUT',
                        style: GoogleFonts.manrope(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isCredit ? AppColors.good : AppColors.bad,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.item.displayAmount,
                    style: GoogleFonts.manrope(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 6),
                  StatusPill.fromStatus(widget.item.status),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Receipt Metadata Fields
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(
                children: [
                  _ReceiptRow(
                    label: 'Invoice Number',
                    value: widget.item.displayInvoiceNumber,
                  ),
                  const Divider(height: 14, color: AppColors.line),
                  _ReceiptRow(
                    label: 'Date & Time',
                    value: widget.item.formattedDate,
                  ),
                  const Divider(height: 14, color: AppColors.line),
                  _ReceiptRow(
                    label: 'Category',
                    value: widget.item.displayReferenceType,
                  ),
                  const Divider(height: 14, color: AppColors.line),
                  _ReceiptRow(
                    label: 'Farmer / Account',
                    value: widget.item.displayFarmerName,
                  ),
                  if (widget.item.enrichedFarmerPhone != null) ...[
                    const Divider(height: 14, color: AppColors.line),
                    _ReceiptRow(
                      label: 'Phone',
                      value: widget.item.enrichedFarmerPhone!,
                    ),
                  ],
                  if (widget.item.referenceId != null) ...[
                    const Divider(height: 14, color: AppColors.line),
                    _ReceiptRow(
                      label: 'Reference ID',
                      value: widget.item.referenceId!.length > 12
                          ? widget.item.referenceId!.substring(0, 12)
                          : widget.item.referenceId!,
                    ),
                  ],
                  if (widget.item.description != null &&
                      widget.item.description!.isNotEmpty) ...[
                    const Divider(height: 14, color: AppColors.line),
                    _ReceiptRow(
                      label: 'Description',
                      value: widget.item.description!,
                    ),
                  ],
                ],
              ),
            ),
            if (widget.item.paymentProofUrl != null &&
                widget.item.paymentProofUrl!.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  widget.item.paymentProofUrl!.trim(),
                  width: double.infinity,
                  height: 170,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return Container(
                      width: double.infinity,
                      height: 170,
                      color: AppColors.surfaceAlt,
                      alignment: Alignment.center,
                      child: const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.canopy,
                        ),
                      ),
                    );
                  },
                  errorBuilder: (_, _, _) => Container(
                    width: double.infinity,
                    height: 100,
                    color: AppColors.surfaceAlt,
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.receipt_long_outlined,
                      size: 26,
                      color: AppColors.textFaint,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),

            // Actions — Preview and Download are both available at all times;
            // Settle appears only for pending transactions.
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('preview_invoice_btn'),
                    onPressed: _openInvoicePreview,
                    icon: const Icon(Icons.visibility_rounded, size: 16),
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Preview Invoice',
                        maxLines: 1,
                        style: GoogleFonts.manrope(fontWeight: FontWeight.w700),
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.text,
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                        horizontal: 10,
                      ),
                      side: const BorderSide(color: AppColors.line),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isDownloading ? null : _downloadReceipt,
                    icon: _isDownloading
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.download_rounded, size: 16),
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _isDownloading ? 'Saving...' : 'Download Receipt',
                        maxLines: 1,
                        style: GoogleFonts.manrope(fontWeight: FontWeight.w700),
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.canopy,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: AppColors.canopy.withValues(
                        alpha: 0.6,
                      ),
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                        horizontal: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (widget.item.isPending && widget.onPay != null) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    widget.onPay!();
                  },
                  icon: const Icon(
                    Icons.check_circle_outline_rounded,
                    size: 18,
                  ),
                  label: Text(
                    'Settle / Pay',
                    style: GoogleFonts.manrope(fontWeight: FontWeight.w700),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.canopy,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
            if (_statusMessage != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: _statusIsError ? AppColors.badBg : AppColors.goodBg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: (_statusIsError ? AppColors.bad : AppColors.good)
                        .withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      _statusIsError
                          ? Icons.error_outline_rounded
                          : Icons.check_circle_rounded,
                      size: 18,
                      color: _statusIsError ? AppColors.bad : AppColors.good,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _statusMessage!,
                            style: GoogleFonts.manrope(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: _statusIsError
                                  ? AppColors.bad
                                  : AppColors.good,
                            ),
                          ),
                          if (_statusLocation != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              _statusLocation!,
                              style: GoogleFonts.manrope(
                                fontSize: 11,
                                color: AppColors.textMuted,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  final String label;
  final String value;

  const _ReceiptRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.manrope(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            style: GoogleFonts.manrope(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
            textAlign: TextAlign.end,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _InvoicePreviewPage extends StatelessWidget {
  final BillingTransactionItem item;
  final BillingReceiptData data;
  final Future<void> Function() onDownload;

  const _InvoicePreviewPage({
    required this.item,
    required this.data,
    required this.onDownload,
  });

  @override
  Widget build(BuildContext context) {
    final isCredit = item.isCredit;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: AppColors.text),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Invoice Preview',
          style: GoogleFonts.manrope(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.text,
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () async {
              Navigator.of(context).pop();
              await onDownload();
            },
            icon: const Icon(Icons.download_rounded, size: 18),
            label: const Text('Download'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.line),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.asset(
                      'assets/images/sri_siva_sai_seeds_logo.png',
                      width: 44,
                      height: 44,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.canopyLight,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.eco_rounded,
                          color: AppColors.canopy,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sri Siva Sai Seeds',
                          style: GoogleFonts.manrope(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.text,
                          ),
                        ),
                        Text(
                          'OFFICIAL INVOICE RECEIPT',
                          style: GoogleFonts.manrope(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                            color: AppColors.canopyDeep,
                          ),
                        ),
                      ],
                    ),
                  ),
                  StatusPill.fromStatus(item.status),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(height: 1, color: AppColors.line),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isCredit ? AppColors.goodBg : AppColors.badBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          data.direction.toUpperCase(),
                          style: GoogleFonts.manrope(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: isCredit ? AppColors.good : AppColors.bad,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          data.invoiceNumber,
                          style: GoogleFonts.manrope(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.text,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      data.amount,
                      style: GoogleFonts.manrope(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: AppColors.text,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _ReceiptRow(label: 'Date & Time', value: data.dateTime),
              const Divider(height: 16, color: AppColors.line),
              _ReceiptRow(label: 'Transaction Type', value: data.category),
              const Divider(height: 16, color: AppColors.line),
              _ReceiptRow(label: 'Farmer / Account', value: data.farmerName),
              if (data.phone != null) ...[
                const Divider(height: 16, color: AppColors.line),
                _ReceiptRow(label: 'Phone', value: data.phone!),
              ],
              if (data.referenceId != null) ...[
                const Divider(height: 16, color: AppColors.line),
                _ReceiptRow(label: 'Reference ID', value: data.referenceId!),
              ],
              const Divider(height: 16, color: AppColors.line),
              _ReceiptRow(label: 'Transaction ID', value: data.transactionId),
              if (data.description != null) ...[
                const Divider(height: 16, color: AppColors.line),
                _ReceiptRow(label: 'Description', value: data.description!),
              ],
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.line),
                ),
                child: Text(
                  'Generated from verified AgriFlow transaction ledger (${data.status}).',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.manrope(
                    fontSize: 11,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
