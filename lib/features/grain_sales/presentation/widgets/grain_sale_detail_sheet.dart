import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/localization/localized_display.dart';
import '../../../../core/widgets/detail_row.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../domain/entities/grain_sale_item.dart';
import '../../../../core/widgets/sheet_drag_handle.dart';

/// Modal bottom sheet displaying complete grain sale transaction details.
class GrainSaleDetailSheet extends StatefulWidget {
  final GrainSaleItem item;
  final bool isSubmitting;
  final FutureOr<void> Function()? onPay;
  final FutureOr<void> Function()? onReview;
  final FutureOr<void> Function()? onReject;
  final FutureOr<void> Function()? onUpdateYield;
  final String? Function()? errorMessage;

  const GrainSaleDetailSheet({
    super.key,
    required this.item,
    required this.isSubmitting,
    this.onPay,
    this.onReview,
    this.onReject,
    this.onUpdateYield,
    this.errorMessage,
  });

  static Future<void> show({
    required BuildContext context,
    required GrainSaleItem item,
    required bool isSubmitting,
    FutureOr<void> Function()? onPay,
    FutureOr<void> Function()? onReview,
    FutureOr<void> Function()? onReject,
    FutureOr<void> Function()? onUpdateYield,
    String? Function()? errorMessage,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => GrainSaleDetailSheet(
        item: item,
        isSubmitting: isSubmitting,
        onPay: onPay,
        onReview: onReview,
        onReject: onReject,
        onUpdateYield: onUpdateYield,
        errorMessage: errorMessage,
      ),
    );
  }

  @override
  State<GrainSaleDetailSheet> createState() => _GrainSaleDetailSheetState();
}

class _GrainSaleDetailSheetState extends State<GrainSaleDetailSheet> {
  bool _busy = false;
  String? _actionError;

  Future<void> _runAction(FutureOr<void> Function()? action) async {
    if (action == null || _busy || widget.isSubmitting) return;
    setState(() {
      _busy = true;
      _actionError = null;
    });
    try {
      await action();
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _actionError = widget.errorMessage?.call();
        });
      }
    }
  }

  Future<void> _confirmApproval() async {
    if (widget.onReview == null || _busy || widget.isSubmitting) return;
    final item = widget.item;
    final rawKg = double.tryParse(item.rawMaterialKg) ?? 0;
    final goodKg = double.tryParse(item.goodMaterialKg) ?? 0;
    final wastageKg = double.tryParse(item.wastageKg) ?? 0;
    final quantitiesBalance =
        rawKg > 0 && (goodKg + wastageKg - rawKg).abs() <= 0.01;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        key: const Key('grain_sale_approval_preview'),
        title: const Text('Approval preview'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Read-only preview'),
              const SizedBox(height: 12),
              Text(
                'Raw intake: ${item.rawMaterialKg} kg '
                '(${item.rawMaterialQuintals} qtl)',
              ),
              const SizedBox(height: 6),
              Text(
                'Accepted: ${item.goodMaterialKg} kg '
                '(${item.goodMaterialQuintals} qtl)',
              ),
              const SizedBox(height: 6),
              Text(
                'Wastage: ${item.wastageKg} kg '
                '(${item.wastageQuintals} qtl)',
              ),
              const SizedBox(height: 6),
              Text('Current rate: ${item.displayRate}'),
              const SizedBox(height: 6),
              Text('Current recorded payout: ${item.displayTotalPayout}'),
              const SizedBox(height: 12),
              const Text(
                'Approval uses the backend market rate at approval time. '
                'The final payout may differ from this preview.',
              ),
              if (!quantitiesBalance) ...[
                const SizedBox(height: 12),
                const Text(
                  'Accepted quantity plus wastage must equal raw intake. '
                  'Continue to update the yield before approval.',
                  style: TextStyle(color: AppColors.alert),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            key: const Key('grain_sale_approval_preview_cancel'),
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('grain_sale_approve_confirm_btn'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Update yield and continue'),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      await _runAction(widget.onReview);
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final busy = _busy || widget.isSubmitting;
    final shortId = item.id.length > 8 ? item.id.substring(0, 8) : item.id;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Handle bar
            SheetDragHandle(),
            const SizedBox(height: 16),

            // Header row with ID and Close
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'GRAIN SALE #$shortId',
                        style: AppTypography.eyebrow(
                          color: AppColors.canopyDeep,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Procurement Details',
                        style: AppTypography.titleLarge(color: AppColors.text),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: busy ? null : () => Navigator.of(context).pop(),
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Farmer Profile Card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.canopyLight,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.canopy.withValues(alpha: 0.3),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      item.farmerInitials,
                      style: AppTypography.titleMedium(
                        color: AppColors.canopyDeep,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          LocalizedDisplay.personOrStaffName(
                            context,
                            item.displayFarmerName,
                          ),
                          style: AppTypography.titleSmall(
                            color: AppColors.text,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.enrichedFarmerPhone != null &&
                                  item.enrichedFarmerPhone!.isNotEmpty
                              ? '${item.enrichedFarmerPhone} · ${LocalizedDisplay.location(context, item.displayVillage)}'
                              : LocalizedDisplay.location(
                                  context,
                                  item.displayVillage,
                                ),
                          style: AppTypography.bodySmall(
                            color: AppColors.textMuted,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  StatusPill.fromStatus(item.status),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Procurement Quantities & Grading Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(
                children: [
                  DetailRow(
                    context.l10n.cropTypeLabel,
                    LocalizedDisplay.cropName(context, item.grainType),
                  ),
                  DetailRow(
                    context.l10n.assignedGradeLabel,
                    LocalizedDisplay.grade(context, item.grade),
                  ),
                  const Divider(color: AppColors.line, height: 16),
                  DetailRow(
                    context.l10n.rawIntakeLabel,
                    '${item.rawMaterialKg} kg (${item.rawMaterialQuintals} qtl)',
                  ),
                  DetailRow(
                    context.l10n.goodMaterialLabel,
                    '${item.goodMaterialKg} kg (${item.goodMaterialQuintals} qtl)',
                    valueColor: AppColors.good,
                  ),
                  DetailRow(
                    context.l10n.wastageMoistureLabel,
                    '${item.wastageKg} kg (${item.wastageQuintals} qtl)',
                    valueColor: AppColors.alert,
                  ),
                  const Divider(color: AppColors.line, height: 16),
                  DetailRow(
                    context.l10n.procurementRateLabel,
                    item.displayRate,
                  ),
                  DetailRow(
                    context.l10n.createdLabel,
                    LocalizedDisplay.formatDateTime(
                      context,
                      item.createdAt,
                      pattern: 'dd MMM yyyy, HH:mm',
                    ),
                  ),
                  DetailRow(context.l10n.farmerIdLabel, item.farmerId),
                  if (item.cropId != null) DetailRow('Crop ID', item.cropId!),
                  DetailRow(context.l10n.saleIdLabel, item.id),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Total Payout Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    context.l10n.totalPayoutAmountLabel,
                    style: AppTypography.bodySmall(
                      color: AppColors.textMuted,
                    ).copyWith(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    item.displayTotalPayout,
                    style: AppTypography.monoLarge(color: AppColors.text),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            if (_actionError != null) ...[
              Container(
                key: const Key('grain_sale_detail_error'),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.alert.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.alert.withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  _actionError!,
                  style: AppTypography.bodySmall(color: AppColors.alert),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Actions Section
            if (item.isPaid) ...[
              Container(
                key: const Key('grain_sale_paid_banner'),
                padding: const EdgeInsets.symmetric(
                  vertical: 14,
                  horizontal: 16,
                ),
                decoration: BoxDecoration(
                  color: AppColors.good.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.good.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.good,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'This transaction has been paid.',
                      style: AppTypography.bodySmall(
                        color: AppColors.good,
                      ).copyWith(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ] else if (item.isRejected) ...[
              Container(
                key: const Key('grain_sale_rejected_banner'),
                padding: const EdgeInsets.symmetric(
                  vertical: 14,
                  horizontal: 16,
                ),
                decoration: BoxDecoration(
                  color: AppColors.alert.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.alert.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.cancel_outlined,
                      color: AppColors.alert,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'This procurement was rejected.',
                      style: AppTypography.bodySmall(
                        color: AppColors.alert,
                      ).copyWith(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ] else if (item.isApproved) ...[
              ElevatedButton(
                key: const Key('grain_sale_mark_as_paid_btn'),
                onPressed: (busy || widget.onPay == null)
                    ? null
                    : () => _runAction(widget.onPay),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.canopyDeep,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: AppColors.canopyDeep.withValues(
                    alpha: 0.6,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: busy
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.payment_rounded, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            'Mark as Paid',
                            style: AppTypography.titleSmall(
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
              ),
            ] else if (item.isReceived ||
                item.status.toLowerCase() == 'pending') ...[
              Row(
                children: [
                  if (widget.onReject != null) ...[
                    Expanded(
                      flex: 2,
                      child: OutlinedButton(
                        key: const Key('grain_sale_reject_btn'),
                        onPressed: busy
                            ? null
                            : () => _runAction(widget.onReject),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.alert,
                          side: const BorderSide(color: AppColors.alert),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          context.l10n.rejectLabel,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    flex: 3,
                    child: ElevatedButton(
                      key: const Key('grain_sale_review_approve_btn'),
                      onPressed: (busy || widget.onReview == null)
                          ? null
                          : _confirmApproval,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.canopyDeep,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: AppColors.canopyDeep
                            .withValues(alpha: 0.6),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: busy
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.fact_check_outlined, size: 18),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    context.l10n.reviewAndApproveLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.titleSmall(
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ],
              ),
            ],

            // Yield correction — allowed while the sale is still open
            // (not paid, not rejected); backend enforces final state rules.
            if (widget.onUpdateYield != null &&
                !item.isPaid &&
                !item.isRejected) ...[
              const SizedBox(height: 12),
              OutlinedButton(
                key: const Key('grain_sale_update_yield_btn'),
                onPressed: busy ? null : () => _runAction(widget.onUpdateYield),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.canopyDeep,
                  side: const BorderSide(color: AppColors.canopyDeep),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.scale_rounded, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      context.l10n.updateYieldLabel,
                      style: const TextStyle(fontWeight: FontWeight.w700),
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
