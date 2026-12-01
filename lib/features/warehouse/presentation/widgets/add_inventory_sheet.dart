import 'package:flutter/material.dart';
import 'package:reactive_forms/reactive_forms.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/forms/business_form_validation.dart';
import '../../../../core/widgets/sheet_drag_handle.dart';

/// Modal bottom sheet for logging incoming grain inventory stock intake.
class AddInventorySheet extends StatefulWidget {
  final String warehouseId;
  final String warehouseName;
  final double? availableCapacityKg;
  final String? Function()? errorMessage;
  final Future<bool> Function({
    required String warehouseId,
    required String grainType,
    required double quantityKg,
  })
  onAdd;

  const AddInventorySheet({
    super.key,
    required this.warehouseId,
    required this.warehouseName,
    this.availableCapacityKg,
    this.errorMessage,
    required this.onAdd,
  });

  @override
  State<AddInventorySheet> createState() => _AddInventorySheetState();
}

class _AddInventorySheetState extends State<AddInventorySheet> {
  late final FormGroup _form;
  final _grainTypeFocusNode = FocusNode();
  final _customTypeFocusNode = FocusNode();
  final _quantityFocusNode = FocusNode();
  bool _isSubmitting = false;

  String? _serverError;

  final List<String> _commonGrainTypes = const [
    'Rice',
    'Wheat',
    'Maize',
    'Cotton',
    'Groundnut',
    'Sugarcane',
    'Other Seeds',
  ];

  @override
  void initState() {
    super.initState();
    _form = FormGroup({
      'grain_type': FormControl<String>(
        value: 'Rice',
        validators: [Validators.required],
      ),
      'custom_grain_type': FormControl<String>(),
      'quantity_qtl': FormControl<String>(
        validators: [
          BusinessFormValidation.decimal(
            decimalPlaces: 2,
            isRequired: true,
            minimum: 0.000001,
            maximum: widget.availableCapacityKg == null
                ? null
                : widget.availableCapacityKg! / 100,
          ),
        ],
      ),
    });
    _form.control('grain_type').valueChanges.listen((value) {
      final customType = _form.control('custom_grain_type');
      if (value == 'Other Seeds') {
        customType.setValidators([
          BusinessFormValidation.trimmedText(
            isRequired: true,
            minLength: 2,
            maxLength: 80,
          ),
        ]);
      } else {
        customType.clearValidators();
      }
      customType.updateValueAndValidity();
    });
  }

  @override
  void dispose() {
    _form.dispose();
    _grainTypeFocusNode.dispose();
    _customTypeFocusNode.dispose();
    _quantityFocusNode.dispose();
    super.dispose();
  }

  void _focusFirstInvalid() {
    final field = BusinessFormValidation.firstInvalidControl(_form, const [
      'grain_type',
      'custom_grain_type',
      'quantity_qtl',
    ]);
    if (field == 'grain_type') _grainTypeFocusNode.requestFocus();
    if (field == 'custom_grain_type') _customTypeFocusNode.requestFocus();
    if (field == 'quantity_qtl') _quantityFocusNode.requestFocus();
  }

  void _onGrainTypeChanged(AbstractControl<dynamic> control) {
    BusinessFormValidation.clearServerError(control);
    if (mounted) setState(() {});
  }

  Future<void> _handleSubmit() async {
    if (!_form.valid) {
      _focusFirstInvalid();
      return;
    }

    final qtl = double.parse(
      _form.control('quantity_qtl').value.toString().trim(),
    );
    final selectedType = _form.control('grain_type').value as String;
    final finalGrainType = selectedType == 'Other Seeds'
        ? (_form.control('custom_grain_type').value as String).trim()
        : selectedType.trim();

    final quantityKg = qtl * 100.0; // 1 Qtl = 100 Kg

    setState(() {
      _isSubmitting = true;
      _serverError = null;
    });

    final success = await widget.onAdd(
      warehouseId: widget.warehouseId,
      grainType: finalGrainType,
      quantityKg: quantityKg,
    );

    if (mounted) {
      if (success) {
        setState(() => _isSubmitting = false);
        Navigator.of(context).pop();
        return;
      }
      final message =
          widget.errorMessage?.call() ??
          'Failed to add grain stock. Please try again.';
      final formError = BusinessFormValidation.applyServerMessage(
        _form,
        message,
        fieldOrder: const ['grain_type', 'custom_grain_type', 'quantity_qtl'],
        serverFieldAliases: const {'quantity_kg': 'quantity_qtl'},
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
                  // Handle
                  SheetDragHandle(margin: const EdgeInsets.only(bottom: 16)),

                  // Title
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Log Incoming Grain Stock',
                              style: AppTypography.titleMedium(
                                color: AppColors.text,
                              ).copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Destination: ${widget.warehouseName}',
                              style: AppTypography.caption(
                                color: AppColors.textMuted,
                              ),
                              maxLines: 1,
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

                  // Grain Type Dropdown
                  Text(
                    'Grain / Seed Crop Type *',
                    style: AppTypography.caption(
                      color: AppColors.text,
                    ).copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    constraints: const BoxConstraints(minHeight: 52),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: ReactiveDropdownField<String>(
                      formControlName: 'grain_type',
                      focusNode: _grainTypeFocusNode,
                      isExpanded: true,
                      icon: const Icon(
                        Icons.keyboard_arrow_down,
                        color: AppColors.textMuted,
                      ),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(vertical: 12),
                      ),
                      validationMessages: {
                        ValidationMessage.required: (_) =>
                            'Select a crop type.',
                        BusinessFormValidation.server: (error) =>
                            error.toString(),
                      },
                      items: _commonGrainTypes.map((type) {
                        return DropdownMenuItem<String>(
                          value: type,
                          child: Text(
                            type,
                            style: AppTypography.bodySmall(
                              color: AppColors.text,
                            ),
                          ),
                        );
                      }).toList(),
                      onChanged: _onGrainTypeChanged,
                    ),
                  ),

                  if (_form.control('grain_type').value == 'Other Seeds') ...[
                    const SizedBox(height: 14),
                    Text(
                      'Custom Seed / Crop Type *',
                      style: AppTypography.caption(
                        color: AppColors.text,
                      ).copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    ReactiveTextField<String>(
                      formControlName: 'custom_grain_type',
                      focusNode: _customTypeFocusNode,
                      maxLength: 80,
                      decoration: InputDecoration(
                        hintText: 'e.g. Sunflower, Mustard, Barley',
                        filled: true,
                        fillColor: AppColors.surfaceAlt,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            AppColors.radiusSm,
                          ),
                          borderSide: const BorderSide(color: AppColors.line),
                        ),
                      ),
                      validationMessages: {
                        BusinessFormValidation.requiredTrimmed: (_) =>
                            'Please specify the crop type.',
                        BusinessFormValidation.minLengthTrimmed: (_) =>
                            'Crop type must be at least 2 characters.',
                        BusinessFormValidation.maxLengthTrimmed: (_) =>
                            'Crop type cannot exceed 80 characters.',
                        BusinessFormValidation.server: (error) =>
                            error.toString(),
                      },
                      onChanged: BusinessFormValidation.clearServerError,
                    ),
                  ],

                  const SizedBox(height: 14),

                  // Quantity in Quintals
                  Text(
                    'Quantity (Quintals) *',
                    style: AppTypography.caption(
                      color: AppColors.text,
                    ).copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  ReactiveTextField<String>(
                    key: const Key('warehouse_inventory_quantity'),
                    formControlName: 'quantity_qtl',
                    focusNode: _quantityFocusNode,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      hintText: widget.availableCapacityKg != null
                          ? 'Max ${(widget.availableCapacityKg! / 100.0).clamp(0.0, double.infinity).toStringAsFixed(1)} Qtl available'
                          : 'e.g. 50 (equivalent to 5,000 kg)',
                      filled: true,
                      fillColor: AppColors.surfaceAlt,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppColors.radiusSm),
                        borderSide: const BorderSide(color: AppColors.line),
                      ),
                    ),
                    validationMessages: {
                      BusinessFormValidation.requiredTrimmed: (_) =>
                          'Quantity is required.',
                      ValidationMessage.number: (_) =>
                          'Enter a positive quantity with up to 2 decimals.',
                      BusinessFormValidation.minValue: (_) =>
                          'Quantity must be greater than 0.',
                      BusinessFormValidation.maxValue: (_) =>
                          'Exceeds available warehouse space '
                          '(${(widget.availableCapacityKg! / 100).toStringAsFixed(1)} Qtl available).',
                      BusinessFormValidation.server: (error) =>
                          error.toString(),
                    },
                    onChanged: BusinessFormValidation.clearServerError,
                  ),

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
                            backgroundColor: AppColors.canopy,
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
                                  'Add Inventory',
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
}
