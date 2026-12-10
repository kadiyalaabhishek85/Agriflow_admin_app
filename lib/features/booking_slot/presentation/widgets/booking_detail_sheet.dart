import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:agriflow_admin/core/constants/app_colors.dart';
import 'package:agriflow_admin/core/constants/app_typography.dart';
import 'package:agriflow_admin/core/localization/locale_controller.dart';
import 'package:agriflow_admin/core/localization/localized_display.dart';
import 'package:agriflow_admin/core/widgets/detail_row.dart';
import 'package:agriflow_admin/core/widgets/status_pill.dart';
import 'package:agriflow_admin/features/booking_slot/domain/entities/booking_item.dart';

class BookingDetailSheet extends StatefulWidget {
  final BookingItem item;
  final bool isActionInFlight;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final VoidCallback? onInspect;
  final void Function(String phone)? onCallFarmer;

  const BookingDetailSheet({
    super.key,
    required this.item,
    required this.isActionInFlight,
    required this.onApprove,
    required this.onReject,
    this.onInspect,
    this.onCallFarmer,
  });

  @override
  State<BookingDetailSheet> createState() => _BookingDetailSheetState();
}

class _BookingDetailSheetState extends State<BookingDetailSheet> {
  bool _showMoreDetails = false;

  Future<void> _callPhone(BuildContext context, String rawPhone) async {
    final trimmed = rawPhone.trim();
    if (trimmed.isEmpty) return;
    if (widget.onCallFarmer != null) {
      widget.onCallFarmer!(trimmed);
      return;
    }
    final clean = trimmed.replaceAll(RegExp(r'[^\d+]'), '');
    if (clean.isEmpty) return;
    final uri = Uri(scheme: 'tel', path: clean);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open phone dialer.'),
            backgroundColor: AppColors.text,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final maxHeight = MediaQuery.of(context).size.height * 0.88;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.bookingDetailsTitle,
                    style: AppTypography.eyebrow(color: AppColors.adminNavy),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.id.length > 8 ? item.id.substring(0, 8) : item.id,
                    style: AppTypography.titleMedium(color: AppColors.text)
                        .copyWith(
                          fontWeight: FontWeight.w800,
                          fontFamily: 'RobotoMono',
                        ),
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(
                  Icons.close_rounded,
                  color: AppColors.textMuted,
                ),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: AppColors.line),
          const SizedBox(height: 16),

          // Farmer Info Card
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.canopy.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: Text(
                      item.displayName.isNotEmpty
                          ? item.displayName[0].toUpperCase()
                          : 'F',
                      style: AppTypography.titleMedium(
                        color: AppColors.canopyDeep,
                      ).copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            LocalizedDisplay.personOrStaffName(
                              context,
                              item.displayName,
                            ),
                            style: AppTypography.bodyMedium(
                              color: AppColors.text,
                            ).copyWith(fontWeight: FontWeight.w700),
                          ),
                          if (item.displayPhone.isNotEmpty)
                            Text(
                              item.displayPhone,
                              style: AppTypography.caption(
                                color: AppColors.textMuted,
                              ),
                            ),
                          if (item.enrichedFarmerVillage != null &&
                              item.enrichedFarmerVillage!.trim().isNotEmpty)
                            Text(
                              LocalizedDisplay.location(
                                context,
                                item.enrichedFarmerVillage!.trim(),
                              ),
                              style: AppTypography.caption(
                                color: AppColors.textMuted,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          Text(
                            'ID: ${item.farmerId.length > 8 ? item.farmerId.substring(0, 8) : item.farmerId}',
                            style: AppTypography.caption(
                              color: AppColors.textFaint,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        StatusPill.fromStatus(item.status),
                        if (item.displayPhone.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          InkWell(
                            key: const Key('booking_call_farmer_btn'),
                            onTap: () => _callPhone(context, item.displayPhone),
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.canopy.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.phone_rounded,
                                    size: 13,
                                    color: AppColors.canopyDeep,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    context.l10n.callLabel,
                                    style: AppTypography.caption(
                                      color: AppColors.canopyDeep,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Breakdown Details
          DetailRow(
            context.l10n.grainTypeLabel,
            LocalizedDisplay.cropName(context, item.grainType),
          ),
          DetailRow(
            context.l10n.quantityLabel,
            '${item.quantityQtl.toStringAsFixed(2)} Qtl (${item.quantityKg.toStringAsFixed(1)} kg)',
            emphasis: true,
          ),
          DetailRow(
            context.l10n.bookingDateLabel,
            LocalizedDisplay.formatDate(
              context,
              item.bookingDate,
              pattern: 'dd MMM yyyy',
            ),
          ),
          if (item.enrichedSlotTime != null &&
              item.enrichedSlotTime!.isNotEmpty)
            DetailRow('Slot Time', item.enrichedSlotTime!),
          DetailRow(
            context.l10n.warehouseHubLabel,
            LocalizedDisplay.freeText(
              context,
              item.displayWarehouse,
              recordKey: 'bk-wh-${item.id}',
            ),
          ),
          if (item.displayAddress.isNotEmpty)
            DetailRow(
              context.l10n.locationLabel,
              LocalizedDisplay.location(context, item.displayAddress),
            ),
          if (item.notes != null && item.notes!.isNotEmpty)
            DetailRow(
              'Notes',
              LocalizedDisplay.freeText(
                context,
                item.notes!,
                recordKey: 'bk-notes-${item.id}',
              ),
            ),

          const SizedBox(height: 8),
          InkWell(
            key: const Key('booking_more_details_btn'),
            onTap: () => setState(() => _showMoreDetails = !_showMoreDetails),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _showMoreDetails
                        ? context.l10n.moreDetailsLabel
                        : context.l10n.moreDetailsLabel,
                    style: AppTypography.bodySmall(
                      color: AppColors.adminNavy,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Icon(
                    _showMoreDetails
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    color: AppColors.adminNavy,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
          if (_showMoreDetails) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DetailRow('Booked By', item.displayName),
                  DetailRow(
                    'Contact Number',
                    item.displayPhone.isNotEmpty
                        ? item.displayPhone
                        : 'Not provided',
                  ),
                  DetailRow(
                    'Farmer Address',
                    (item.enrichedFarmerVillage != null &&
                            item.enrichedFarmerVillage!.trim().isNotEmpty)
                        ? item.enrichedFarmerVillage!.trim()
                        : 'Not provided',
                  ),
                  DetailRow('Farmer ID', item.farmerId),
                  DetailRow('Booking ID', item.id),
                  if (item.warehouseSlotId != null &&
                      item.warehouseSlotId!.isNotEmpty)
                    DetailRow('Slot ID', item.warehouseSlotId!),
                  if (item.grainSaleId != null &&
                      item.grainSaleId!.isNotEmpty)
                    DetailRow('Grain Sale ID', item.grainSaleId!),
                  if (item.enrichedWarehouseContact != null &&
                      item.enrichedWarehouseContact!.trim().isNotEmpty)
                    DetailRow(
                      'Warehouse Contact',
                      item.enrichedWarehouseContact!.trim(),
                    ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 20),

          // Actions
          if (item.isPending) ...[
            if (widget.isActionInFlight)
              const Center(
                child: CircularProgressIndicator(color: AppColors.canopy),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: widget.onReject,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.bad,
                        side: const BorderSide(color: Color(0xFFFCA5A5)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(
                        context.l10n.rejectRequestLabel,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: widget.onApprove,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.canopy,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        context.l10n.approveAndConfirmLabel,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
          ] else if (item.isDelivered && widget.onInspect != null) ...[
            if (widget.isActionInFlight)
              const Center(
                child: CircularProgressIndicator(color: AppColors.canopy),
              )
            else
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  key: const Key('booking_inspect_btn'),
                  onPressed: widget.onInspect,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.canopy,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Record Inspection',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
          ],
        ],
      ),
        ),
      ),
    );
  }
}
