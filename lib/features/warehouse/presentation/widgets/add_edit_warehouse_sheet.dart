import 'package:flutter/material.dart';
import 'package:reactive_forms/reactive_forms.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/forms/business_form_validation.dart';
import '../../domain/entities/warehouse_item.dart';
import '../../../../core/widgets/sheet_drag_handle.dart';

/// Modal bottom sheet for creating or updating a warehouse facility (Admin only).
class AddEditWarehouseSheet extends StatefulWidget {
  final WarehouseItem? warehouse;
  final String? Function()? errorMessage;
  final Future<bool> Function({
    required String name,
    required String address,
    required double totalCapacityKg,
    String? location,
    String? contactNumber,
    String? managerId,
    bool? isActive,
  })
  onSave;

  const AddEditWarehouseSheet({
    super.key,
    this.warehouse,
    this.errorMessage,
    required this.onSave,
  });

  @override
  State<AddEditWarehouseSheet> createState() => _AddEditWarehouseSheetState();
}

class _AddEditWarehouseSheetState extends State<AddEditWarehouseSheet> {
  late final FormGroup _form;
  final Map<String, FocusNode> _focusNodes = {
    'name': FocusNode(),
    'location': FocusNode(),
    'address': FocusNode(),
    'capacity_qtl': FocusNode(),
    'contact_number': FocusNode(),
  };
  late bool _isActive;
  bool _isSubmitting = false;

  String? _serverError;

  bool get isEditing => widget.warehouse != null;

  @override
  void initState() {
    super.initState();
    final w = widget.warehouse;
    _form = FormGroup({
      'name': FormControl<String>(
        value: w?.name ?? '',
        validators: [
          BusinessFormValidation.trimmedText(
            isRequired: true,
            minLength: 2,
            maxLength: 160,
          ),
        ],
      ),
      'location': FormControl<String>(
        value: w?.location ?? '',
        validators: [
          BusinessFormValidation.trimmedText(
            isRequired: true,
            minLength: 2,
          ),
        ],
      ),
      'address': FormControl<String>(
        value: w?.address ?? '',
        validators: [
          BusinessFormValidation.trimmedText(isRequired: true, minLength: 4),
        ],
      ),
      'capacity_qtl': FormControl<String>(
        value: w != null ? w.totalCapacityQtl.toStringAsFixed(2) : '',
        validators: [
          BusinessFormValidation.decimal(
            decimalPlaces: 2,
            isRequired: true,
            minimum: 0.000001,
          ),
        ],
      ),
      'contact_number': FormControl<String>(
        value: w?.contactNumber ?? '',
        validators: [
          BusinessFormValidation.trimmedText(isRequired: true),
        ],
      ),
    });
    _isActive = w?.isActive ?? true;
  }

  @override
  void dispose() {
    _form.dispose();
    for (final focusNode in _focusNodes.values) {
      focusNode.dispose();
    }
    super.dispose();
  }

  void _focusFirstInvalid() {
    final field = BusinessFormValidation.firstInvalidControl(_form, const [
      'name',
      'location',
      'address',
      'capacity_qtl',
      'contact_number',
    ]);
    if (field != null) _focusNodes[field]?.requestFocus();
  }

  Future<void> _handleSubmit() async {
    if (!_form.valid) {
      _focusFirstInvalid();
      return;
    }

    final qtl = double.parse(
      _form.control('capacity_qtl').value.toString().trim(),
    );
    final totalCapacityKg = qtl * 100.0; // 1 Qtl = 100 Kg
    final location = (_form.control('location').value as String).trim();
    final contactNumber = (_form.control('contact_number').value as String)
        .trim();

    setState(() {
      _isSubmitting = true;
      _serverError = null;
    });

    final success = await widget.onSave(
      name: (_form.control('name').value as String).trim(),
      address: (_form.control('address').value as String).trim(),
      totalCapacityKg: totalCapacityKg,
      location: location.isEmpty ? (isEditing ? '' : null) : location,
      contactNumber: contactNumber.isEmpty
          ? (isEditing ? '' : null)
          : contactNumber,
      isActive: isEditing ? _isActive : null,
    );

    if (mounted) {
      if (success) {
        Navigator.of(context).pop();
        return;
      }
      final message =
          widget.errorMessage?.call() ??
          'Failed to save warehouse details. Please try again.';
      final formError = BusinessFormValidation.applyServerMessage(
        _form,
        message,
        fieldOrder: const [
          'name',
          'location',
          'address',
          'capacity_qtl',
          'contact_number',
        ],
        serverFieldAliases: const {'total_capacity_kg': 'capacity_qtl'},
      );
      setState(() {
        _isSubmitting = false;
        _serverError = formError;
      });
      _focusFirstInvalid();
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.9;
    return Material(
      color: AppColors.surface,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppColors.radiusLg),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 16,
            bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
          ),
          child: SingleChildScrollView(
            child: ReactiveForm(
              formGroup: _form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Drag handle
                  SheetDragHandle(margin: const EdgeInsets.only(bottom: 16)),

                  // Title and Subtitle
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isEditing ? 'Edit Warehouse' : 'Add Warehouse',
                              style: AppTypography.titleMedium(
                                color: AppColors.text,
                              ).copyWith(fontWeight: FontWeight.w800),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Enter warehouse facility details below',
                              style: AppTypography.caption(
                                color: AppColors.textMuted,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.close,
                          color: AppColors.textMuted,
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Warehouse Name
                  _label('Warehouse Name *'),
                  const SizedBox(height: 6),
                  ReactiveTextField<String>(
                    formControlName: 'name',
                    focusNode: _focusNodes['name'],
                    maxLength: 160,
                    decoration: _decoration('e.g. Adoni Central Storage'),
                    validationMessages: {
                      BusinessFormValidation.requiredTrimmed: (_) =>
                          'Warehouse name is required.',
                      BusinessFormValidation.minLengthTrimmed: (_) =>
                          'Warehouse name must be at least 2 characters.',
                      BusinessFormValidation.maxLengthTrimmed: (_) =>
                          'Name cannot exceed 160 characters.',
                      BusinessFormValidation.server: (error) =>
                          error.toString(),
                    },
                    onChanged: BusinessFormValidation.clearServerError,
                  ),
                  const SizedBox(height: 14),

                  // Location (City/Town/District)
                  _label('Location / District *'),
                  const SizedBox(height: 6),
                  ReactiveTextField<String>(
                    formControlName: 'location',
                    focusNode: _focusNodes['location'],
                    decoration: _decoration('e.g. Adoni, Kurnool'),
                    validationMessages: {
                      BusinessFormValidation.requiredTrimmed: (_) =>
                          'Location is required.',
                      BusinessFormValidation.minLengthTrimmed: (_) =>
                          'Location must be at least 2 characters.',
                      BusinessFormValidation.server: (error) =>
                          error.toString(),
                    },
                    onChanged: BusinessFormValidation.clearServerError,
                  ),
                  const SizedBox(height: 14),

                  // Physical Address
                  _label('Address *'),
                  const SizedBox(height: 6),
                  ReactiveTextField<String>(
                    formControlName: 'address',
                    focusNode: _focusNodes['address'],
                    decoration: _decoration(
                      'e.g. Plot 12, Industrial Estate, Main Road',
                    ),
                    validationMessages: {
                      BusinessFormValidation.requiredTrimmed: (_) =>
                          'Address is required.',
                      BusinessFormValidation.minLengthTrimmed: (_) =>
                          'Address must be at least 4 characters.',
                      BusinessFormValidation.server: (error) =>
                          error.toString(),
                    },
                    onChanged: BusinessFormValidation.clearServerError,
                  ),
                  const SizedBox(height: 14),

                  // Capacity in Quintals
                  _label('Total Capacity (Quintals) *'),
                  const SizedBox(height: 6),
                  ReactiveTextField<String>(
                    key: const Key('warehouse_capacity_qtl'),
                    formControlName: 'capacity_qtl',
                    focusNode: _focusNodes['capacity_qtl'],
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: _decoration(
                      'e.g. 5000 (equivalent to 500,000 kg)',
                    ),
                    validationMessages: {
                      BusinessFormValidation.requiredTrimmed: (_) =>
                          'Capacity is required.',
                      ValidationMessage.number: (_) =>
                          'Enter a positive capacity with up to 2 decimals.',
                      BusinessFormValidation.minValue: (_) =>
                          'Capacity must be greater than 0.',
                      BusinessFormValidation.server: (error) =>
                          error.toString(),
                    },
                    onChanged: BusinessFormValidation.clearServerError,
                  ),
                  const SizedBox(height: 14),

                  // Contact Number
                  _label('Contact Number *'),
                  const SizedBox(height: 6),
                  ReactiveTextField<String>(
                    formControlName: 'contact_number',
                    focusNode: _focusNodes['contact_number'],
                    keyboardType: TextInputType.phone,
                    decoration: _decoration('e.g. +91 98765 43210'),
                    validationMessages: {
                      BusinessFormValidation.requiredTrimmed: (_) =>
                          'Contact number is required.',
                      BusinessFormValidation.server: (error) =>
                          error.toString(),
                    },
                    onChanged: BusinessFormValidation.clearServerError,
                  ),

                  if (isEditing) ...[
                    const SizedBox(height: 14),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        'Active Facility',
                        style: AppTypography.bodySmall(
                          color: AppColors.text,
                        ).copyWith(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        'Facility accepts incoming bookings and grain intake',
                        style: AppTypography.caption(
                          color: AppColors.textMuted,
                        ),
                      ),
                      value: _isActive,
                      activeThumbColor: AppColors.canopy,
                      onChanged: _isSubmitting
                          ? null
                          : (val) => setState(() => _isActive = val),
                    ),
                  ],

                  if (_serverError != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.badBg,
                        borderRadius: BorderRadius.circular(AppColors.radiusSm),
                        border: Border.all(
                          color: AppColors.bad.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline,
                            size: 16,
                            color: AppColors.bad,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _serverError!,
                              style: AppTypography.caption(
                                color: AppColors.bad,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),

                  // Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppColors.radiusSm,
                              ),
                            ),
                            side: const BorderSide(color: AppColors.line),
                          ),
                          onPressed: _isSubmitting
                              ? null
                              : () => Navigator.of(context).pop(),
                          child: Text(
                            'Cancel',
                            style: AppTypography.bodySmall(
                              color: AppColors.text,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.adminNavy,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppColors.radiusSm,
                              ),
                            ),
                          ),
                          onPressed: _isSubmitting ? null : _handleSubmit,
                          child: _isSubmitting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  isEditing
                                      ? 'Save Changes'
                                      : 'Create Warehouse',
                                  style: AppTypography.bodySmall(
                                    color: Colors.white,
                                  ).copyWith(fontWeight: FontWeight.bold),
                                ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Text(
    text,
    style: AppTypography.bodySmall(
      color: AppColors.textMuted,
      fontWeight: FontWeight.w800,
    ),
  );

  InputDecoration _decoration(String hint) => InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: AppColors.surfaceAlt,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.line),
    ),
  );
}
