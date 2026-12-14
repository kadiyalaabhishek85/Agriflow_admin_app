import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/localization/localized_display.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../domain/entities/billing_transaction_item.dart';

/// Presentation card representing a single Billing Transaction / Invoice.
class BillingCard extends StatelessWidget {
  final BillingTransactionItem item;
  final VoidCallback onTap;
  final VoidCallback? onPay;

  const BillingCard({
    super.key,
    required this.item,
    required this.onTap,
    this.onPay,
  });

  @override
  Widget build(BuildContext context) {
    final isCredit = item.isCredit;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: Invoice Number, Category Badge, Status Pill
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceAlt,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          item.displayInvoiceNumber,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.manrope(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _localizedRefType(context, item.referenceType),
                        style: GoogleFonts.manrope(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textFaint,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    StatusPill.fromStatus(item.status),
                  ],
                ),
                const SizedBox(height: 12),

                // Middle Row: Farmer Info and Amount
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Farmer Avatar
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: isCredit ? AppColors.goodBg : AppColors.badBg,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        item.farmerInitials,
                        style: GoogleFonts.manrope(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: isCredit ? AppColors.good : AppColors.bad,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Farmer Name & Date
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            LocalizedDisplay.personOrStaffName(
                              context,
                              item.displayFarmerName,
                            ),
                            style: GoogleFonts.manrope(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.text,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Icon(
                                isCredit
                                    ? Icons.arrow_downward_rounded
                                    : Icons.arrow_upward_rounded,
                                size: 13,
                                color: isCredit
                                    ? AppColors.good
                                    : AppColors.bad,
                              ),
                              const SizedBox(width: 3),
                              Expanded(
                                child: Text.rich(
                                  TextSpan(
                                    children: [
                                      TextSpan(
                                        text: isCredit
                                            ? '${context.l10n.creditLabel} • '
                                            : '${context.l10n.debitLabel} • ',
                                        style: GoogleFonts.manrope(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: isCredit
                                              ? AppColors.good
                                              : AppColors.bad,
                                        ),
                                      ),
                                      TextSpan(
                                        text: LocalizedDisplay.formatDateTime(
                                          context,
                                          item.createdAt,
                                          pattern: 'dd MMM yyyy',
                                        ),
                                        style: GoogleFonts.manrope(
                                          fontSize: 11.5,
                                          color: AppColors.textFaint,
                                        ),
                                      ),
                                    ],
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Amount
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          item.displayAmount,
                          style: GoogleFonts.manrope(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: isCredit ? AppColors.good : AppColors.text,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                // Description if present
                if (item.description != null &&
                    item.description!.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      LocalizedDisplay.freeText(
                        context,
                        item.description!,
                        recordKey: 'billing-desc-${item.id}',
                      ),
                      style: GoogleFonts.manrope(
                        fontSize: 11,
                        color: AppColors.textMuted,
                        fontStyle: FontStyle.italic,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                if (item.paymentProofUrl != null &&
                    item.paymentProofUrl!.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(
                      item.paymentProofUrl!.trim(),
                      width: double.infinity,
                      height: 110,
                      fit: BoxFit.cover,
                      loadingBuilder: (context, child, progress) {
                        if (progress == null) return child;
                        return Container(
                          width: double.infinity,
                          height: 110,
                          color: AppColors.surfaceAlt,
                          alignment: Alignment.center,
                          child: const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.canopy,
                            ),
                          ),
                        );
                      },
                      errorBuilder: (_, _, _) => Container(
                        width: double.infinity,
                        height: 80,
                        color: AppColors.surfaceAlt,
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.receipt_long_outlined,
                          size: 22,
                          color: AppColors.textFaint,
                        ),
                      ),
                    ),
                  ),
                ],

                // Action Row (if pending and onPay callback available)
                if (item.isPending && onPay != null) ...[
                  const SizedBox(height: 10),
                  const Divider(height: 1, color: AppColors.line),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: onPay,
                      icon: const Icon(
                        Icons.check_circle_outline_rounded,
                        size: 16,
                      ),
                      label: Text(
                        'Mark Paid / Settle',
                        style: GoogleFonts.manrope(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.canopyDeep,
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _localizedRefType(BuildContext context, String? refType) {
    final norm = (refType ?? '').trim().toLowerCase();
    if (norm == 'seed_purchase') return context.l10n.seedPurchaseLabel;
    if (norm == 'grain_sale') return context.l10n.grainSalePayoutLabel;
    return LocalizedDisplay.entityType(context, refType);
  }
}
