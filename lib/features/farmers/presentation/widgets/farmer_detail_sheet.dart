import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/utils/app_dates.dart';
import '../../../../core/widgets/sheet_drag_handle.dart';
import '../../../../core/widgets/squircle_icon_button.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../domain/entities/farmer_detail_extras.dart';
import '../../domain/entities/farmer_item.dart';

/// Bottom sheet displaying farmer profile with Summary first and bottom
/// section filters (Agriculture, Documents, Transactions, Bank Details).
class FarmerDetailSheet extends StatefulWidget {
  final FarmerItem farmer;
  final bool isAdmin;
  final bool isSubmitting;
  final bool isLoadingDetail;
  final FarmerDetailExtrasState detailExtras;
  final VoidCallback? onApprove;
  final VoidCallback? onReject;
  final VoidCallback? onApproveProfileChange;
  final Future<void> Function(String? reason)? onRejectProfileChange;
  final VoidCallback? onSuspend;
  final VoidCallback? onActivate;
  final VoidCallback? onEdit;
  final bool isUploadingDocument;
  final Future<bool> Function({
    required String docType,
    required List<int> fileBytes,
    required String fileName,
    String contentType,
  })?
  onUploadDocument;
  final void Function(String phone)? onCallFarmer;
  final void Function(FarmerDetailSection section)? onSectionSelected;
  final VoidCallback? onRefreshDetail;

  const FarmerDetailSheet({
    super.key,
    required this.farmer,
    required this.isAdmin,
    this.isSubmitting = false,
    this.isLoadingDetail = false,
    this.isUploadingDocument = false,
    this.detailExtras = const FarmerDetailExtrasState(),
    this.onApprove,
    this.onReject,
    this.onApproveProfileChange,
    this.onRejectProfileChange,
    this.onSuspend,
    this.onActivate,
    this.onEdit,
    this.onUploadDocument,
    this.onCallFarmer,
    this.onSectionSelected,
    this.onRefreshDetail,
  });

  @override
  State<FarmerDetailSheet> createState() => _FarmerDetailSheetState();
}

class _FarmerDetailSheetState extends State<FarmerDetailSheet> {
  FarmerDetailSection _activeSection = FarmerDetailSection.summary;
  final ImagePicker _imagePicker = ImagePicker();

  String _inferContentType(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.pdf')) return 'application/pdf';
    return 'image/jpeg';
  }

  Future<void> _openUploadDocumentDialog(BuildContext context) async {
    if (widget.onUploadDocument == null || widget.isUploadingDocument) return;
    String selectedType = 'aadhaar';

    final choice = await showModalBottomSheet<({String docType, ImageSource source})>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Upload / Update Document',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      key: const Key('farmer_doc_type_dropdown'),
                      initialValue: selectedType,
                      decoration: InputDecoration(
                        labelText: 'Document Type',
                        filled: true,
                        fillColor: AppColors.surfaceAlt,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.line),
                        ),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'aadhaar',
                          child: Text('Aadhaar Card'),
                        ),
                        DropdownMenuItem(
                          value: 'passbook',
                          child: Text('Bank Passbook'),
                        ),
                        DropdownMenuItem(
                          value: 'land',
                          child: Text('Land Ownership'),
                        ),
                        DropdownMenuItem(
                          value: 'avatar',
                          child: Text('Profile Photo'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setModalState(() => selectedType = value);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => Navigator.of(sheetCtx).pop((
                              docType: selectedType,
                              source: ImageSource.camera,
                            )),
                            icon: const Icon(Icons.photo_camera_outlined),
                            label: const Text('Camera'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => Navigator.of(sheetCtx).pop((
                              docType: selectedType,
                              source: ImageSource.gallery,
                            )),
                            icon: const Icon(Icons.photo_library_outlined),
                            label: const Text('Gallery'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (choice == null || !mounted) return;
    try {
      final picked = await _imagePicker.pickImage(
        source: choice.source,
        maxWidth: 1800,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;
      final bytes = await picked.readAsBytes();
      if (bytes.isEmpty || !mounted) return;
      final ok = await widget.onUploadDocument!(
        docType: choice.docType,
        fileBytes: bytes,
        fileName: picked.name.isNotEmpty
            ? picked.name
            : '${choice.docType}.jpg',
        contentType: _inferContentType(picked.name),
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'Farmer document uploaded successfully.'
                : 'Could not upload farmer document.',
          ),
          backgroundColor: ok ? AppColors.good : AppColors.bad,
        ),
      );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not read selected document image.'),
          backgroundColor: AppColors.bad,
        ),
      );
    }
  }

  void _selectSection(FarmerDetailSection section) {
    setState(() => _activeSection = section);
    widget.onSectionSelected?.call(section);
  }

  Future<void> _handlePhoneTap(BuildContext context) async {
    final rawPhone = widget.farmer.phone.trim();
    if (rawPhone.isEmpty) return;

    if (widget.onCallFarmer != null) {
      widget.onCallFarmer!(rawPhone);
      return;
    }

    final cleanPhone = rawPhone.replaceAll(RegExp(r'[^\d+]'), '');
    if (cleanPhone.isEmpty) return;

    final uri = Uri(scheme: 'tel', path: cleanPhone);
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

  Future<void> _openDocumentUrl(BuildContext context, String? rawUrl) async {
    final trimmed = rawUrl?.trim() ?? '';
    if (trimmed.isEmpty) return;
    final uri = Uri.tryParse(trimmed);
    if (uri == null) return;
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to open document link.'),
            backgroundColor: AppColors.text,
          ),
        );
      }
    }
  }

  String _orNotProvided(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? 'Not provided' : trimmed;
  }

  @override
  Widget build(BuildContext context) {
    final farmer = widget.farmer;
    final maxHeight = MediaQuery.of(context).size.height * 0.88;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SheetDragHandle(margin: const EdgeInsets.only(bottom: 12)),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'FARMER PROFILE',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                            color: AppColors.textFaint,
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (widget.onSectionSelected != null ||
                                widget.onRefreshDetail != null) ...[
                              SquircleIconButton(
                                key: const Key('farmer_detail_refresh_btn'),
                                icon: const Icon(
                                  Icons.refresh_rounded,
                                  size: 18,
                                  color: AppColors.canopyDeep,
                                ),
                                size: 32,
                                onTap: () {
                                  if (widget.onSectionSelected != null) {
                                    widget.onSectionSelected!(_activeSection);
                                  } else {
                                    widget.onRefreshDetail?.call();
                                  }
                                },
                              ),
                              const SizedBox(width: 8),
                            ],
                            SquircleIconButton(
                              icon: const Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: AppColors.textMuted,
                              ),
                              size: 32,
                              onTap: () => Navigator.of(context).pop(),
                            ),
                          ],
                        ),
                      ],
                    ),
                    if (widget.isLoadingDetail)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: LinearProgressIndicator(
                          minHeight: 2,
                          color: AppColors.canopy,
                          backgroundColor: AppColors.surfaceAlt,
                        ),
                      ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Centered Avatar & Name
                      Center(
                        child: Column(
                          children: [
                            Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                color: const Color(0xFFE5F6EA),
                                borderRadius: BorderRadius.circular(32),
                                border: Border.all(
                                  color: AppColors.canopyLight.withValues(
                                    alpha: 0.5,
                                  ),
                                  width: 1.5,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                farmer.initials,
                                style: const TextStyle(
                                  color: AppColors.canopyDeep,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 22,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              farmer.name,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.text,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 4),
                            StatusPill.fromStatus(farmer.status),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildActiveSectionContent(context),
                    ],
                  ),
                ),
              ),
              _buildBottomFilterBar(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActiveSectionContent(BuildContext context) {
    switch (_activeSection) {
      case FarmerDetailSection.summary:
        return _buildSummarySection(context);
      case FarmerDetailSection.agriculture:
        return _buildAgricultureSection();
      case FarmerDetailSection.documents:
        return _buildDocumentsSection(context);
      case FarmerDetailSection.transactions:
        return _buildTransactionsSection();
      case FarmerDetailSection.bank:
        return _buildBankSection();
    }
  }

  Widget _buildSummarySection(BuildContext context) {
    final farmer = widget.farmer;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _buildDetailCard(
                label: 'PHONE',
                value: farmer.phone,
                icon: Icons.phone_outlined,
                onTap: farmer.phone.trim().isNotEmpty
                    ? () => _handlePhoneTap(context)
                    : null,
                actionIcon: farmer.phone.trim().isNotEmpty
                    ? Icons.open_in_new_rounded
                    : null,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildDetailCard(
                label: 'LAND SIZE',
                value: farmer.landAcresDisplay,
                icon: Icons.landscape_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildDetailCard(
                label: 'EMAIL',
                value: _orNotProvided(farmer.email),
                icon: Icons.email_outlined,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildDetailCard(
                label: 'JOINED',
                value: farmer.formattedJoinedDate,
                icon: Icons.calendar_today_outlined,
              ),
            ),
          ],
        ),
        if (farmer.villageOrAddress.isNotEmpty) ...[
          const SizedBox(height: 10),
          _buildDetailCard(
            label: 'VILLAGE / ADDRESS',
            value: farmer.villageOrAddress,
            icon: Icons.location_on_outlined,
          ),
        ],
        const SizedBox(height: 16),
        ElevatedButton.icon(
          key: const Key('farmer_call_btn'),
          onPressed: farmer.phone.trim().isNotEmpty
              ? () => _handlePhoneTap(context)
              : null,
          icon: const Icon(Icons.phone_forwarded_rounded, size: 18),
          label: Text(
            'Call ${farmer.name.split(' ').first} (${farmer.phone})',
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.canopy,
            foregroundColor: Colors.white,
            disabledBackgroundColor: AppColors.line,
            padding: const EdgeInsets.symmetric(vertical: 13),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 0,
          ),
        ),
        if (widget.isAdmin && widget.onEdit != null) ...[
          const SizedBox(height: 10),
          OutlinedButton.icon(
            key: const Key('farmer_edit_profile_btn'),
            onPressed: widget.isSubmitting ? null : widget.onEdit,
            icon: const Icon(
              Icons.edit_outlined,
              size: 16,
              color: AppColors.canopy,
            ),
            label: const Text(
              'Edit Profile',
              style: TextStyle(color: AppColors.canopy),
            ),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.line),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
        if (farmer.pendingProfileRequest != null) ...[
          const SizedBox(height: 16),
          _buildRequestedChangesSection(context, farmer.pendingProfileRequest!),
        ],
        if (widget.isAdmin &&
            farmer.pendingProfileRequest != null &&
            widget.onApproveProfileChange != null &&
            widget.onRejectProfileChange != null) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: widget.isSubmitting
                      ? null
                      : () => _showRejectProfileChangeDialog(context),
                  icon: const Icon(Icons.close, size: 18, color: AppColors.bad),
                  label: Text(
                    context.l10n.rejectUpdateAction,
                    style: const TextStyle(color: AppColors.bad),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(
                      color: AppColors.bad.withValues(alpha: 0.3),
                    ),
                    backgroundColor: AppColors.bad.withValues(alpha: 0.06),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: widget.isSubmitting
                      ? null
                      : widget.onApproveProfileChange,
                  icon: const Icon(Icons.check, size: 18),
                  label: Text(context.l10n.approveUpdateAction),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.good,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),
        ] else if (widget.isAdmin &&
            farmer.isPending &&
            widget.onApprove != null &&
            widget.onReject != null) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: widget.isSubmitting ? null : widget.onReject,
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: AppColors.bad,
                  ),
                  label: const Text(
                    'Reject',
                    style: TextStyle(color: AppColors.bad),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.badBg),
                    backgroundColor: AppColors.badBg.withValues(alpha: 0.3),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: widget.isSubmitting ? null : widget.onApprove,
                  icon: const Icon(Icons.check_rounded, size: 16),
                  label: const Text('Approve'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.good,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),
        ],
        if (widget.isAdmin &&
            farmer.isActive &&
            widget.onSuspend != null) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: widget.isSubmitting ? null : widget.onSuspend,
            icon: const Icon(
              Icons.block_outlined,
              size: 16,
              color: AppColors.warn,
            ),
            label: const Text(
              'Suspend Farmer Account',
              style: TextStyle(color: AppColors.warn),
            ),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.warnBg),
              padding: const EdgeInsets.symmetric(vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
        if (widget.isAdmin &&
            (farmer.isSuspended || farmer.isRejected) &&
            widget.onActivate != null) ...[
          const SizedBox(height: 8),
          ElevatedButton.icon(
            key: const Key('farmer_activate_btn'),
            onPressed: widget.isSubmitting ? null : widget.onActivate,
            icon: const Icon(Icons.check_circle_outline_rounded, size: 16),
            label: const Text('Activate Farmer Account'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.good,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildAgricultureSection() {
    final farmer = widget.farmer;
    final profile = farmer.profile;
    final extras = widget.detailExtras;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSectionHeading('AGRICULTURE PROFILE'),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _buildDetailCard(
                label: 'LAND SIZE',
                value: farmer.landAcresDisplay,
                icon: Icons.landscape_outlined,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildDetailCard(
                label: 'SOIL TYPE',
                value: _orNotProvided(profile?.soilType),
                icon: Icons.terrain_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildDetailCard(
                label: 'IRRIGATION',
                value: _orNotProvided(profile?.irrigationType),
                icon: Icons.water_drop_outlined,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildDetailCard(
                label: 'PRIMARY CROP',
                value: _orNotProvided(profile?.primaryCrop),
                icon: Icons.grass_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildDetailCard(
                label: 'SECONDARY CROP',
                value: _orNotProvided(profile?.secondaryCrop),
                icon: Icons.eco_outlined,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildDetailCard(
                label: 'VILLAGE / FARM',
                value: _orNotProvided(profile?.address),
                icon: Icons.location_on_outlined,
              ),
            ),
          ],
        ),
        if (widget.isAdmin && widget.onEdit != null) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            key: const Key('farmer_edit_agriculture_btn'),
            onPressed: widget.isSubmitting ? null : widget.onEdit,
            icon: const Icon(
              Icons.edit_outlined,
              size: 16,
              color: AppColors.canopyDeep,
            ),
            label: const Text(
              'Edit Agriculture Data',
              style: TextStyle(color: AppColors.canopyDeep),
            ),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.line),
              padding: const EdgeInsets.symmetric(vertical: 11),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        _buildSectionHeading('REGISTERED CROPS'),
        const SizedBox(height: 8),
        if (extras.isLoadingCrops)
          _buildSectionLoading('Loading crop records...')
        else if (extras.cropsError != null)
          _buildSectionError(
            extras.cropsError!,
            onRetry: () => _selectSection(FarmerDetailSection.agriculture),
          )
        else if (extras.crops.isEmpty)
          _buildSectionEmpty('No registered crops found for this farmer.')
        else
          ...extras.crops.map(
            (crop) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF9FAF7),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          crop.cropType,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.text,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${crop.acres} acres · Month ${crop.currentMonth}'
                          '${crop.sowingDate.isNotEmpty ? ' · Sown ${AppDates.dayMonthYear(crop.sowingDate)}' : ''}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  StatusPill.fromStatus(crop.status),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildDocumentsSection(BuildContext context) {
    final extras = widget.detailExtras;
    final aadhaarNumber = extras.bankDetails?.aadhaarNumber;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSectionHeading('AADHAAR & KYC DETAILS'),
        const SizedBox(height: 8),
        _buildDetailCard(
          label: 'AADHAAR NUMBER',
          value: (aadhaarNumber != null && aadhaarNumber.trim().isNotEmpty)
              ? aadhaarNumber.trim()
              : widget.isAdmin
                  ? (extras.isLoadingBankDetails
                        ? 'Loading...'
                        : 'Not provided')
                  : 'Visible to Admin only',
          icon: Icons.badge_outlined,
        ),
        const SizedBox(height: 16),
        _buildSectionHeading('UPLOADED DOCUMENTS'),
        if (widget.isAdmin &&
            (widget.onUploadDocument != null || widget.onEdit != null)) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              if (widget.onUploadDocument != null)
                Expanded(
                  child: ElevatedButton.icon(
                    key: const Key('farmer_upload_document_btn'),
                    onPressed: widget.isUploadingDocument
                        ? null
                        : () => _openUploadDocumentDialog(context),
                    icon: widget.isUploadingDocument
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.upload_file_rounded, size: 16),
                    label: Text(
                      widget.isUploadingDocument
                          ? 'Uploading...'
                          : 'Upload Document',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.canopyDeep,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              if (widget.onUploadDocument != null && widget.onEdit != null)
                const SizedBox(width: 8),
              if (widget.onEdit != null)
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('farmer_edit_documents_btn'),
                    onPressed: widget.isSubmitting ? null : widget.onEdit,
                    icon: const Icon(
                      Icons.edit_outlined,
                      size: 16,
                      color: AppColors.canopyDeep,
                    ),
                    label: const Text(
                      'Edit Farmer Data',
                      style: TextStyle(color: AppColors.canopyDeep),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.line),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
        const SizedBox(height: 8),
        if (extras.isLoadingDocuments)
          _buildSectionLoading('Loading farmer documents...')
        else if (extras.documentsError != null)
          _buildSectionError(
            extras.documentsError!,
            onRetry: () => _selectSection(FarmerDetailSection.documents),
          )
        else if (extras.documents.isEmpty)
          _buildSectionEmpty('No documents uploaded by this farmer yet.')
        else
          ...extras.documents.map(
            (doc) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF9FAF7),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.description_outlined,
                    size: 20,
                    color: AppColors.canopyDeep,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          doc.displayType,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: AppColors.text,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${doc.formattedSize} · ${AppDates.dayMonthYearOf(doc.createdAt)}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (doc.url != null && doc.url!.trim().isNotEmpty)
                    TextButton.icon(
                      onPressed: () => _openDocumentUrl(context, doc.url),
                      icon: const Icon(Icons.open_in_new_rounded, size: 15),
                      label: const Text('View'),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildTransactionsSection() {
    final extras = widget.detailExtras;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSectionHeading('TRANSACTION DETAILS'),
        const SizedBox(height: 8),
        if (extras.isLoadingTransactions)
          _buildSectionLoading('Loading farmer transactions...')
        else if (extras.transactionsError != null)
          _buildSectionError(
            extras.transactionsError!,
            onRetry: () => _selectSection(FarmerDetailSection.transactions),
          )
        else if (extras.transactions.isEmpty)
          _buildSectionEmpty('No transactions recorded for this farmer yet.')
        else
          ...extras.transactions.map((txn) {
            final title = (txn.invoiceNumber != null &&
                    txn.invoiceNumber!.trim().isNotEmpty)
                ? txn.invoiceNumber!.trim()
                : txn.referenceType.replaceAll('_', ' ').toUpperCase();
            final sign = txn.isCredit ? '+' : '-';
            final color = txn.isCredit ? AppColors.good : AppColors.bad;
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF9FAF7),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: AppColors.text,
                          ),
                        ),
                      ),
                      Text(
                        '$sign₹${txn.amountNumeric.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${txn.direction.toUpperCase()} · ${AppDates.dayMonthYearOf(txn.createdAt)}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                      StatusPill.fromStatus(txn.status),
                    ],
                  ),
                  if (txn.description != null &&
                      txn.description!.trim().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      txn.description!.trim(),
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildBankSection() {
    final profile = widget.farmer.profile;
    final extras = widget.detailExtras;
    final reveal = extras.bankDetails;

    final bankName = reveal?.bankName ?? profile?.bankName;
    final accountNumber = reveal?.accountNumber ?? profile?.accountNumber;
    final ifsc = reveal?.ifscCode ?? profile?.ifscCode;
    final upi = reveal?.upiId ?? profile?.upiId;
    final accountHolder = reveal?.accountHolderName;
    final branchName = reveal?.branchName;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildSectionHeading('BANK DETAILS'),
            if (profile != null) StatusPill.fromStatus(profile.bankStatus),
          ],
        ),
        const SizedBox(height: 8),
        if (extras.isLoadingBankDetails) ...[
          _buildSectionLoading('Loading verified bank details...'),
          const SizedBox(height: 8),
        ] else if (extras.bankDetailsError != null) ...[
          _buildSectionError(
            extras.bankDetailsError!,
            onRetry: () => _selectSection(FarmerDetailSection.bank),
          ),
          const SizedBox(height: 8),
        ],
        if (accountHolder != null && accountHolder.trim().isNotEmpty) ...[
          _buildDetailCard(
            label: 'ACCOUNT HOLDER',
            value: accountHolder.trim(),
            icon: Icons.person_outline_rounded,
          ),
          const SizedBox(height: 10),
        ],
        Row(
          children: [
            Expanded(
              child: _buildDetailCard(
                label: 'BANK NAME',
                value: _orNotProvided(bankName),
                icon: Icons.account_balance_outlined,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildDetailCard(
                label: 'ACCOUNT NUMBER',
                value: _orNotProvided(accountNumber),
                icon: Icons.credit_card_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildDetailCard(
                label: 'IFSC CODE',
                value: _orNotProvided(ifsc),
                icon: Icons.qr_code_2_outlined,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildDetailCard(
                label: 'UPI ID',
                value: _orNotProvided(upi),
                icon: Icons.payments_outlined,
              ),
            ),
          ],
        ),
        if (branchName != null && branchName.trim().isNotEmpty) ...[
          const SizedBox(height: 10),
          _buildDetailCard(
            label: 'BRANCH NAME',
            value: branchName.trim(),
            icon: Icons.location_city_outlined,
          ),
        ],
        if (!widget.isAdmin || extras.bankDetailsForbidden) ...[
          const SizedBox(height: 10),
          Text(
            'Account number is masked. Full unmasked reveal is restricted to Super Admin.',
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textMuted,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
        if (extras.bankChangeRequests.isNotEmpty) ...[
          const SizedBox(height: 16),
          _buildSectionHeading('SUBMITTED BANK CHANGE REQUESTS'),
          const SizedBox(height: 8),
          ...extras.bankChangeRequests.map(
            (req) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF9FAF7),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          _orNotProvided(req.bankName),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: AppColors.text,
                          ),
                        ),
                      ),
                      StatusPill.fromStatus(req.status),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'A/C: ${_orNotProvided(req.accountNumber)} · IFSC: ${_orNotProvided(req.ifscCode)}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildBottomFilterBar() {
    const flexBySection = {
      FarmerDetailSection.summary: 8,
      FarmerDetailSection.agriculture: 10,
      FarmerDetailSection.documents: 10,
      FarmerDetailSection.transactions: 11,
      FarmerDetailSection.bank: 11,
    };

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surfaceAlt,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
      child: Row(
        children: [
          for (var i = 0; i < FarmerDetailSection.values.length; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(
              flex: flexBySection[FarmerDetailSection.values[i]] ?? 10,
              child: Builder(
                builder: (_) {
                  final section = FarmerDetailSection.values[i];
                  final selected = _activeSection == section;
                  return GestureDetector(
                    key: Key('farmer_detail_tab_${section.name}'),
                    onTap: () => _selectSection(section),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.adminNavyDeep
                            : AppColors.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: selected
                              ? AppColors.adminNavyDeep
                              : AppColors.line,
                        ),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          section.label,
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: selected
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: selected
                                ? Colors.white
                                : AppColors.textMuted,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSectionHeading(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.0,
        color: AppColors.textFaint,
      ),
    );
  }

  Widget _buildSectionLoading(String message) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAF7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.canopy,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionEmpty(String message) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAF7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line),
      ),
      child: Text(
        message,
        style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted),
      ),
    );
  }

  Widget _buildSectionError(String error, {required VoidCallback onRetry}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.badBg.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.badBg),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, size: 18, color: AppColors.bad),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              error,
              style: const TextStyle(fontSize: 12, color: AppColors.bad),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }

  Widget _buildDetailCard({
    required String label,
    required String value,
    required IconData icon,
    VoidCallback? onTap,
    IconData? actionIcon,
  }) {
    final cardContent = Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAF7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: onTap != null
              ? AppColors.canopy.withValues(alpha: 0.3)
              : AppColors.line,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(
                      icon,
                      size: 12,
                      color: onTap != null
                          ? AppColors.canopyDeep
                          : AppColors.textFaint,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: onTap != null
                              ? AppColors.canopyDeep
                              : AppColors.textFaint,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (actionIcon != null)
                Icon(actionIcon, size: 12, color: AppColors.canopyDeep),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: onTap != null ? AppColors.canopyDeep : AppColors.text,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );

    if (onTap != null) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: cardContent,
        ),
      );
    }

    return cardContent;
  }

  Widget _buildRequestedChangesSection(
    BuildContext context,
    PendingProfileChangeRequest request,
  ) {
    final l10n = context.l10n;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.warn.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.pending_actions_rounded,
                size: 16,
                color: AppColors.warn,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l10n.requestedChangesTitle,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
              ),
              StatusPill(
                type: PillType.warn,
                label: l10n.profileUpdateLabel,
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...request.diffs.map((diff) {
            final isAdded = diff.changeType == 'added';
            final isCleared = diff.changeType == 'cleared';
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          diff.label,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.text,
                          ),
                        ),
                      ),
                      if (isAdded || isCleared)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: (isAdded ? AppColors.good : AppColors.bad)
                                .withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            isAdded ? l10n.addedLabel : l10n.clearedLabel,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: isAdded ? AppColors.good : AppColors.bad,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.currentValueLabel,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              diff.currentValue ?? '—',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                        child: Icon(
                          Icons.arrow_forward_rounded,
                          size: 14,
                          color: AppColors.textMuted,
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.requestedValueLabel,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppColors.canopyDeep,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              diff.requestedValue ?? l10n.clearedLabel,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppColors.canopyDeep,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Future<void> _showRejectProfileChangeDialog(BuildContext context) async {
    final l10n = context.l10n;
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.rejectReasonTitle),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: l10n.rejectReasonHint,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.bad,
              foregroundColor: Colors.white,
            ),
            child: Text(l10n.rejectUpdateAction),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      final reason = controller.text.trim();
      await widget.onRejectProfileChange?.call(reason.isEmpty ? null : reason);
    }
    controller.dispose();
  }
}
