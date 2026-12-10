import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../domain/entities/billing_metrics.dart';

/// Grid of metric cards summarizing the Billing & Invoices ledger.
class BillingMetricsGrid extends StatelessWidget {
  final BillingMetrics metrics;
  final bool isLoading;

  const BillingMetricsGrid({
    super.key,
    required this.metrics,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 260;
        final cardWidth = isNarrow
            ? constraints.maxWidth
            : (constraints.maxWidth - 10) / 2;

        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            SizedBox(
              width: cardWidth,
              child: _MetricCard(
                title: context.l10n.totalInvoicesLabel,
                value: isLoading ? '...' : metrics.displayTotalInvoices,
                subtitle: context.l10n.allRecordsLabel,
                icon: Icons.receipt_long_rounded,
                iconColor: AppColors.adminNavyDeep,
                iconBgColor: AppColors.infoBg,
              ),
            ),
            SizedBox(
              width: cardWidth,
              child: _MetricCard(
                title: context.l10n.collectedLabel,
                value: isLoading ? '...' : metrics.displayTotalCollected,
                subtitle: context.l10n.inflowCreditsLabel,
                icon: Icons.arrow_downward_rounded,
                iconColor: AppColors.good,
                iconBgColor: AppColors.goodBg,
              ),
            ),
            SizedBox(
              width: cardWidth,
              child: _MetricCard(
                title: context.l10n.payoutsLabel,
                value: isLoading ? '...' : metrics.displayTotalPayouts,
                subtitle: context.l10n.outflowDebitsLabel,
                icon: Icons.arrow_upward_rounded,
                iconColor: AppColors.bad,
                iconBgColor: AppColors.badBg,
              ),
            ),
            SizedBox(
              width: cardWidth,
              child: _MetricCard(
                title: context.l10n.pendingLabel,
                value: isLoading ? '...' : metrics.displayPendingAmount,
                subtitle: context.l10n.unpaidBillsCount(metrics.pendingCount),
                icon: Icons.hourglass_top_rounded,
                iconColor: AppColors.warn,
                iconBgColor: AppColors.warnBg,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final Color iconBgColor;

  const _MetricCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.iconBgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.manrope(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: iconBgColor,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 16, color: iconColor),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: GoogleFonts.manrope(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.text,
              ),
              maxLines: 1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: GoogleFonts.manrope(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: AppColors.textFaint,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
