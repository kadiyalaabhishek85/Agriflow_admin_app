import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/localization/localized_display.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../domain/entities/farm_visit_item.dart';
import '../../../../core/widgets/sheet_drag_handle.dart';

class FarmVisitDetailSheet extends StatelessWidget {
  final FarmVisitItem item;
  final VoidCallback onReschedule;
  final VoidCallback onComplete;

  const FarmVisitDetailSheet({
    super.key,
    required this.item,
    required this.onReschedule,
    required this.onComplete,
  });

  static Future<void> show(
    BuildContext context, {
    required FarmVisitItem item,
    required VoidCallback onReschedule,
    required VoidCallback onComplete,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FarmVisitDetailSheet(
        item: item,
        onReschedule: onReschedule,
        onComplete: onComplete,
      ),
    );
  }

  String _formatDate(BuildContext context, String? dateStr) {
    return LocalizedDisplay.formatDate(
      context,
      dateStr,
      pattern: 'dd MMMM yyyy',
      fallback: context.l10n.notSet,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditable = item.isEditable;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(
        top: 16,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            SheetDragHandle(),
            const SizedBox(height: 16),

            // Header Row: Status + Visit ID + Close button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    StatusPill.fromStatus(item.status),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceAlt,
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Text(
                        context.l10n.monthNumber(item.visitMonth),
                        style: AppTypography.caption(
                          color: AppColors.textMuted,
                        ).copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(
                    Icons.close,
                    size: 20,
                    color: AppColors.textMuted,
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Farmer Info Section
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.canopy.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    item.farmerInitials,
                    style: AppTypography.titleLarge(
                      color: AppColors.canopyDeep,
                    ).copyWith(fontWeight: FontWeight.w800),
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
                        style: AppTypography.titleLarge(
                          color: AppColors.text,
                        ).copyWith(fontWeight: FontWeight.w800),
                      ),
                      if (item.enrichedFarmerPhone != null &&
                          item.enrichedFarmerPhone!.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            const Icon(
                              Icons.phone_outlined,
                              size: 14,
                              color: AppColors.textMuted,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              item.enrichedFarmerPhone!,
                              style: AppTypography.bodySmall(
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 14,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            LocalizedDisplay.location(
                              context,
                              item.displayVillage,
                            ),
                            style: AppTypography.bodySmall(
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Crop Details Card matching HTML
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                border: Border.all(color: const Color(0xFFCDEBD6)),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        context.l10n.cropLabel,
                        style: AppTypography.bodySmall(
                          color: AppColors.textMuted,
                        ).copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        LocalizedDisplay.cropName(
                          context,
                          item.displayCropName,
                          cropId: item.cropId,
                        ),
                        style: AppTypography.bodyMedium(
                          color: AppColors.text,
                        ).copyWith(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  if (item.enrichedCropAcres != null &&
                      item.enrichedCropAcres!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          context.l10n.acresLabel,
                          style: AppTypography.bodySmall(
                            color: AppColors.textMuted,
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          context.l10n.acresValue(item.enrichedCropAcres!),
                          style: AppTypography.bodyMedium(
                            color: AppColors.text,
                          ).copyWith(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Schedule Card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFEAF2FC),
                border: Border.all(color: const Color(0xFFD3E3F7)),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        context.l10n.scheduledDateLabel,
                        style: AppTypography.bodySmall(
                          color: AppColors.textMuted,
                        ).copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        _formatDate(context, item.scheduledDate),
                        style: AppTypography.bodyMedium(
                          color: AppColors.adminNavy,
                        ).copyWith(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  if (item.rescheduledDate != null) ...[
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          context.l10n.rescheduledDateLabel,
                          style: AppTypography.bodySmall(
                            color: AppColors.textMuted,
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          _formatDate(context, item.rescheduledDate),
                          style: AppTypography.bodyMedium(
                            color: AppColors.amber,
                          ).copyWith(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        context.l10n.fieldOfficerLabel,
                        style: AppTypography.bodySmall(
                          color: AppColors.textMuted,
                        ).copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        LocalizedDisplay.personOrStaffName(
                          context,
                          item.displayStaffName,
                        ),
                        style: AppTypography.bodyMedium(
                          color: AppColors.text,
                        ).copyWith(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  if (item.actualDate != null) ...[
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          context.l10n.actualDateLabel,
                          style: AppTypography.bodySmall(
                            color: AppColors.textMuted,
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          _formatDate(context, item.actualDate),
                          style: AppTypography.bodyMedium(
                            color: AppColors.good,
                          ).copyWith(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Report / Observations / Field Photo if completed
            _buildReportAndPhotoSection(context),

            // Action Buttons
            if (isEditable) ...[
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onReschedule,
                      icon: const Icon(Icons.edit_calendar, size: 16),
                      label: Text(context.l10n.rescheduleAction),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        foregroundColor: AppColors.canopy,
                        side: const BorderSide(color: AppColors.canopy),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: onComplete,
                      icon: const Icon(Icons.check_circle_outline, size: 16),
                      label: Text(context.l10n.completeAction),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        backgroundColor: AppColors.good,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ] else ...[
              Center(
                child: Text(
                  item.isCompleted
                      ? context.l10n.visitMarkedComplete
                      : context.l10n.visitStatusNote(
                          translateApiStatus(context.l10n, item.status),
                        ),
                  style: AppTypography.bodySmall(
                    color: AppColors.textMuted,
                  ).copyWith(fontStyle: FontStyle.italic),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildReportAndPhotoSection(BuildContext context) {
    final cleanNotes = item.cleanReportNotes;
    final photoUrl = item.fieldPhotoUrl;
    final photoExpired = item.hasExpiredFieldPhoto;
    final visitLocation = item.visitLocation;

    if (cleanNotes == null &&
        photoUrl == null &&
        !photoExpired &&
        visitLocation == null) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (cleanNotes != null && cleanNotes.isNotEmpty) ...[
          _VisitReportNoteBlock(
            visitId: item.id,
            rawNotes: cleanNotes,
          ),
          const SizedBox(height: 16),
        ],
        if (photoExpired || (photoUrl != null && photoUrl.isNotEmpty)) ...[
          Text(
            context.l10n.fieldPhoto,
            style: AppTypography.titleSmall(
              color: AppColors.text,
            ).copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Container(
            key: const Key('farm_visit_detail_field_photo'),
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.line),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (photoExpired)
                  SizedBox(
                    height: 120,
                    child: Center(
                      child: Text(context.l10n.fieldPhotoLinkExpired),
                    ),
                  )
                else if (photoUrl != null)
                  GestureDetector(
                    onTap: () => _openFullScreenImage(context, photoUrl),
                    child: Image.network(
                      photoUrl,
                      width: double.infinity,
                      height: 200,
                      fit: BoxFit.cover,
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return Container(
                          height: 160,
                          color: AppColors.surfaceAlt,
                          alignment: Alignment.center,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: AppColors.canopy,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                context.l10n.loadingFieldPhoto,
                                style: AppTypography.caption(
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          height: 120,
                          color: AppColors.surfaceAlt,
                          padding: const EdgeInsets.all(16),
                          alignment: Alignment.center,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.broken_image_outlined,
                                size: 32,
                                color: AppColors.textFaint,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                context.l10n.fieldPhotoUnavailable,
                                style: AppTypography.bodySmall(
                                  color: AppColors.textMuted,
                                ).copyWith(fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (visitLocation != null && visitLocation.isNotEmpty) ...[
          Text(
            context.l10n.visitLocation,
            style: AppTypography.titleSmall(
              color: AppColors.text,
            ).copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFCDEBD6)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.my_location_rounded,
                  size: 16,
                  color: AppColors.canopyDeep,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    LocalizedDisplay.location(context, visitLocation),
                    style: AppTypography.bodySmall(
                      color: AppColors.canopyDeep,
                    ).copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }

  void _openFullScreenImage(BuildContext context, String url) {
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => Dialog(
        backgroundColor: Colors.black87,
        insetPadding: const EdgeInsets.all(12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            InteractiveViewer(
              minScale: 0.8,
              maxScale: 4.0,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.network(
                  url,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32.0),
                      child: Text(
                        context.l10n.fieldPhotoUnavailable,
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => Navigator.of(dialogCtx).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VisitReportNoteBlock extends StatefulWidget {
  final String visitId;
  final String rawNotes;

  const _VisitReportNoteBlock({
    required this.visitId,
    required this.rawNotes,
  });

  @override
  State<_VisitReportNoteBlock> createState() => _VisitReportNoteBlockState();
}

class _VisitReportNoteBlockState extends State<_VisitReportNoteBlock> {
  bool _showOriginal = false;

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final l10n = context.l10n;
    final translated = LocalizedDisplay.freeText(
      context,
      widget.rawNotes,
      recordKey: 'visit_${widget.visitId}',
    );
    final hasDifference = lang != 'en' && translated != widget.rawNotes;
    final displayNotes = _showOriginal ? widget.rawNotes : translated;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              l10n.visitReport,
              style: AppTypography.titleSmall(
                color: AppColors.text,
              ).copyWith(fontWeight: FontWeight.w800),
            ),
            if (hasDifference)
              TextButton(
                onPressed: () => setState(() => _showOriginal = !_showOriginal),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  _showOriginal ? l10n.showTranslated : l10n.showOriginal,
                  style: AppTypography.caption(
                    color: AppColors.canopyDeep,
                  ).copyWith(fontWeight: FontWeight.w700),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surfaceAlt,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.line),
          ),
          child: Text(
            displayNotes,
            style: AppTypography.bodyMedium(color: AppColors.text),
          ),
        ),
      ],
    );
  }
}
