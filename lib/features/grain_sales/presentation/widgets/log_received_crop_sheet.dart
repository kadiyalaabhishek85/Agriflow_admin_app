import 'package:flutter/material.dart';
import 'package:reactive_forms/reactive_forms.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/forms/business_form_validation.dart';
import '../../../../core/widgets/sheet_drag_handle.dart';

/// Modal bottom sheet for logging received crop procurement.
class LogReceivedCropSheet extends StatefulWidget {
  final Map<String, ({String name, String phone, String? village})> farmers;
  final bool isSubmitting;
  final String? Function()? errorMessage;
  final Future<bool> Function({
    required String farmerId,
    required String grainType,
    required String grade,
    required double rawMaterialKg,
    required double goodMaterialKg,
    required double wastageKg,
  })
  onSubmit;

  const LogReceivedCropSheet({
    super.key,
    required this.farmers,
    required this.isSubmitting,
    required this.onSubmit,
    this.errorMessage,
  });

  static Future<bool?> show({
    required BuildContext context,
    required Map<String, ({String name, String phone, String? village})>
    farmers,
    required bool isSubmitting,
    String? Function()? errorMessage,
    required Future<bool> Function({
      required String farmerId,
      required String grainType,
      required String grade,
      required double rawMaterialKg,
      required double goodMaterialKg,
      required double wastageKg,
    })
    onSubmit,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => LogReceivedCropSheet(
        farmers: farmers,
        isSubmitting: isSubmitting,
        errorMessage: errorMessage,
        onSubmit: onSubmit,
      ),
    );
  }

  @override
  State<LogReceivedCropSheet> createState() => _LogReceivedCropSheetState();
}

class _LogReceivedCropSheetState extends State<LogReceivedCropSheet> {
  late final FormGroup _form;
  final Map<String, FocusNode> _focusNodes = {
    'farmer_id': FocusNode(),
    'grain_type': FocusNode(),
    'custom_grain_type': FocusNode(),
    'grade': FocusNode(),
    'raw_material_qtl': FocusNode(),
    'good_material_qtl': FocusNode(),
    'wastage_qtl': FocusNode(),
  };
  bool _submitting = false;
  String? _localError;

  final List<String> _grainTypes = const [
    'Rice',
    'Wheat',
    'Maize',
    'Cotton',
    'Groundnut',
    'Sugarcane',
    'Other',
  ];

  final List<String> _grades = const ['A', 'B', 'C'];

  @override
  void initState() {
    super.initState();
    _form = FormGroup({
      'farmer_id': FormControl<String>(
        value: widget.farmers.isNotEmpty ? widget.farmers.keys.first : null,
        validators: [BusinessFormValidation.trimmedText(isRequired: true)],
      ),
      'grain_type': FormControl<String>(
        value: 'Rice',
        validators: [Validators.required],
      ),
      'custom_grain_type': FormControl<String>(),
      'grade': FormControl<String>(
        value: 'A',
        validators: [Validators.required],
      ),
      'raw_material_qtl': FormControl<String>(
        validators: [
          BusinessFormValidation.decimal(
            decimalPlaces: 2,
            isRequired: true,
            minimum: 0.000001,
          ),
        ],
      ),
      'good_material_qtl': FormControl<String>(
        validators: [
          BusinessFormValidation.decimal(
            decimalPlaces: 2,
            isRequired: true,
            minimum: 0,
          ),
        ],
      ),
      'wastage_qtl': FormControl<String>(
        validators: [
          BusinessFormValidation.decimal(
            decimalPlaces: 2,
            isRequired: true,
            minimum: 0,
          ),
          BusinessFormValidation.sumEquals(
            firstControl: 'good_material_qtl',
            secondControl: 'wastage_qtl',
            totalControl: 'raw_material_qtl',
          ),
        ],
      ),
    });
    _form.control('grain_type').valueChanges.listen((value) {
      final customType = _form.control('custom_grain_type');
      if (value == 'Other') {
        customType.setValidators([
          BusinessFormValidation.trimmedText(
            isRequired: true,
            minLength: 2,
            maxLength: 80,
          ),
        ]);
      } else {
        customType.reset();
        customType.clearValidators();
      }
      customType.updateValueAndValidity();
    });
    _form.control('raw_material_qtl').valueChanges.listen((_) {
      _updateWastage();
    });
    _form.control('good_material_qtl').valueChanges.listen((_) {
      _updateWastage();
    });
    _form.control('wastage_qtl').updateValueAndValidity();
  }

  @override
  void dispose() {
    _form.dispose();
    for (final focusNode in _focusNodes.values) {
      focusNode.dispose();
    }
    super.dispose();
  }

  void _updateWastage() {
    final raw = double.tryParse(
      _form.control('raw_material_qtl').value?.toString().trim() ?? '',
    );
    final good = double.tryParse(
      _form.control('good_material_qtl').value?.toString().trim() ?? '',
    );
    if (raw != null && good != null && raw > 0 && good >= 0 && raw >= good) {
      _form.control('wastage_qtl').value = (raw - good).toStringAsFixed(2);
    } else {
      _form.control('wastage_qtl').updateValueAndValidity();
    }
  }

  void _clearServerError(AbstractControl<dynamic> control) {
    BusinessFormValidation.clearServerError(control);
    if (_localError != null) setState(() => _localError = null);
  }

  void _onGrainTypeChanged(AbstractControl<dynamic> control) {
    _clearServerError(control);
    if (mounted) setState(() {});
  }

  String _sumMismatchMessage() {
    String quantity(String field) {
      final value = double.tryParse(
        _form.control(field).value?.toString().trim() ?? '',
      );
      return value?.toStringAsFixed(1) ?? '';
    }

    return 'Good Quantity (${quantity('good_material_qtl')}) + Wastage '
        '(${quantity('wastage_qtl')}) must equal Raw Quantity '
        '(${quantity('raw_material_qtl')}).';
  }

  void _focusFirstInvalid() {
    final field = BusinessFormValidation.firstInvalidControl(_form, const [
      'farmer_id',
      'grain_type',
      'custom_grain_type',
      'grade',
      'raw_material_qtl',
      'good_material_qtl',
      'wastage_qtl',
    ]);
    if (field != null) _focusNodes[field]?.requestFocus();
  }

  Future<void> _handleSubmit() async {
    _form.control('wastage_qtl').updateValueAndValidity();
    if (!_form.valid) {
      _focusFirstInvalid();
      return;
    }

    final farmerId = _form.control('farmer_id').value as String;
    final selectedGrainType = _form.control('grain_type').value as String;
    final grainType = selectedGrainType == 'Other'
        ? (_form.control('custom_grain_type').value as String).trim()
        : selectedGrainType;
    final grade = _form.control('grade').value as String;
    final rawQtl = double.parse(
      _form.control('raw_material_qtl').value.toString().trim(),
    );
    final goodQtl = double.parse(
      _form.control('good_material_qtl').value.toString().trim(),
    );
    final wastageQtl = double.parse(
      _form.control('wastage_qtl').value.toString().trim(),
    );

    setState(() {
      _submitting = true;
      _localError = null;
    });

    // Convert Quintals to Kilograms for backend (1 Qtl = 100 Kg)
    final success = await widget.onSubmit(
      farmerId: farmerId.trim(),
      grainType: grainType.trim(),
      grade: grade.trim(),
      rawMaterialKg: rawQtl * 100.0,
      goodMaterialKg: goodQtl * 100.0,
      wastageKg: wastageQtl * 100.0,
    );

    if (!mounted) return;
    setState(() => _submitting = false);

    if (success) {
      Navigator.of(context).pop(true);
    } else {
      final errorMessage =
          widget.errorMessage?.call() ??
          'Failed to save procurement entry. Please try again.';
      final formError = BusinessFormValidation.applyServerMessage(
        _form,
        errorMessage,
        fieldOrder: const [
          'farmer_id',
          'grain_type',
          'custom_grain_type',
          'grade',
          'raw_material_kg',
          'good_material_kg',
          'wastage_kg',
        ],
      );
      setState(() => _localError = formError);
      _focusFirstInvalid();
    }
  }

  @override
  Widget build(BuildContext context) {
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
      child: ReactiveForm(
        formGroup: _form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SheetDragHandle(),
              const SizedBox(height: 16),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'NEW PROCUREMENT INTAKE',
                          style: AppTypography.eyebrow(
                            color: AppColors.canopyDeep,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Log Received Crop',
                          style: AppTypography.titleLarge(
                            color: AppColors.text,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _submitting
                        ? null
                        : () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Farmer Selection
              Text(
                'Farmer *',
                style: AppTypography.bodySmall(
                  color: AppColors.text,
                ).copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              if (widget.farmers.isNotEmpty)
                ReactiveDropdownField<String>(
                  formControlName: 'farmer_id',
                  focusNode: _focusNodes['farmer_id'],
                  isExpanded: true,
                  decoration: InputDecoration(
                    fillColor: AppColors.surfaceAlt,
                    filled: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.line),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.line),
                    ),
                  ),
                  items: widget.farmers.entries.map((entry) {
                    return DropdownMenuItem<String>(
                      value: entry.key,
                      child: Text(
                        '${entry.value.name} (${entry.value.phone})',
                        style: AppTypography.bodySmall(color: AppColors.text),
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (control) {
                    _clearServerError(control);
                  },
                )
              else
                ReactiveTextField<String>(
                  key: const Key('grain_farmer_id'),
                  formControlName: 'farmer_id',
                  focusNode: _focusNodes['farmer_id'],
                  decoration: InputDecoration(
                    hintText: 'Enter farmer ID',
                    fillColor: AppColors.surfaceAlt,
                    filled: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.line),
                    ),
                  ),
                  validationMessages: {
                    ValidationMessage.required: (_) => 'Farmer ID required',
                  },
                  onChanged: _clearServerError,
                ),

              const SizedBox(height: 14),

              // Crop Type & Grade Row
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Crop Type *',
                          style: AppTypography.bodySmall(
                            color: AppColors.text,
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        ReactiveDropdownField<String>(
                          key: const Key('grain_type_dropdown'),
                          formControlName: 'grain_type',
                          focusNode: _focusNodes['grain_type'],
                          decoration: InputDecoration(
                            fillColor: AppColors.surfaceAlt,
                            filled: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: AppColors.line,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: AppColors.line,
                              ),
                            ),
                          ),
                          items: _grainTypes.map((t) {
                            return DropdownMenuItem(value: t, child: Text(t));
                          }).toList(),
                          onChanged: _onGrainTypeChanged,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Grade *',
                          style: AppTypography.bodySmall(
                            color: AppColors.text,
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        ReactiveDropdownField<String>(
                          formControlName: 'grade',
                          focusNode: _focusNodes['grade'],
                          decoration: InputDecoration(
                            fillColor: AppColors.surfaceAlt,
                            filled: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: AppColors.line,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: AppColors.line,
                              ),
                            ),
                          ),
                          items: _grades.map((g) {
                            return DropdownMenuItem(
                              value: g,
                              child: Text('Grade $g'),
                            );
                          }).toList(),
                          onChanged: _clearServerError,
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              if (_form.control('grain_type').value == 'Other') ...[
                const SizedBox(height: 14),
                Text(
                  'Specify Crop Type *',
                  style: AppTypography.bodySmall(
                    color: AppColors.text,
                  ).copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                ReactiveTextField<String>(
                  key: const Key('grain_custom_type'),
                  formControlName: 'custom_grain_type',
                  focusNode: _focusNodes['custom_grain_type'],
                  maxLength: 80,
                  decoration: InputDecoration(
                    hintText: 'Enter the crop type',
                    fillColor: AppColors.surfaceAlt,
                    filled: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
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
                    BusinessFormValidation.server: (error) => error.toString(),
                  },
                  onChanged: _clearServerError,
                ),
              ],

              const SizedBox(height: 14),

              // Quantities Row (Raw, Good, Wastage) in Quintals
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Raw Quantity (Quintals) *',
                          style: AppTypography.bodySmall(
                            color: AppColors.text,
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        ReactiveTextField<String>(
                          key: const Key('grain_raw_quantity'),
                          formControlName: 'raw_material_qtl',
                          focusNode: _focusNodes['raw_material_qtl'],
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            hintText: 'e.g. 10.0',
                            fillColor: AppColors.surfaceAlt,
                            filled: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: AppColors.line,
                              ),
                            ),
                          ),
                          validationMessages: {
                            BusinessFormValidation.requiredTrimmed: (_) =>
                                'Required',
                            ValidationMessage.number: (_) =>
                                'Enter a number with up to 2 decimals.',
                            BusinessFormValidation.minValue: (_) =>
                                'Must be greater than 0.',
                            BusinessFormValidation.server: (error) =>
                                error.toString(),
                          },
                          onChanged: _clearServerError,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Good Quantity (Quintals) *',
                          style: AppTypography.bodySmall(
                            color: AppColors.text,
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        ReactiveTextField<String>(
                          key: const Key('grain_good_quantity'),
                          formControlName: 'good_material_qtl',
                          focusNode: _focusNodes['good_material_qtl'],
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            hintText: 'e.g. 9.5',
                            fillColor: AppColors.surfaceAlt,
                            filled: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: AppColors.line,
                              ),
                            ),
                          ),
                          validationMessages: {
                            BusinessFormValidation.requiredTrimmed: (_) =>
                                'Required',
                            ValidationMessage.number: (_) =>
                                'Enter a non-negative number with up to 2 decimals.',
                            BusinessFormValidation.minValue: (_) =>
                                'Must be zero or greater.',
                            BusinessFormValidation.server: (error) =>
                                error.toString(),
                          },
                          onChanged: _clearServerError,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Wastage (Quintals) *',
                          style: AppTypography.bodySmall(
                            color: AppColors.text,
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        ReactiveTextField<String>(
                          key: const Key('grain_wastage_quantity'),
                          formControlName: 'wastage_qtl',
                          focusNode: _focusNodes['wastage_qtl'],
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            hintText: 'e.g. 0.5',
                            fillColor: AppColors.surfaceAlt,
                            filled: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: AppColors.line,
                              ),
                            ),
                          ),
                          validationMessages: {
                            BusinessFormValidation.requiredTrimmed: (_) =>
                                'Required',
                            ValidationMessage.number: (_) =>
                                'Enter a non-negative number with up to 2 decimals.',
                            BusinessFormValidation.minValue: (_) =>
                                'Must be zero or greater.',
                            BusinessFormValidation.sumMismatch: (_) =>
                                _sumMismatchMessage(),
                            BusinessFormValidation.server: (error) =>
                                error.toString(),
                          },
                          onChanged: _clearServerError,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (_localError != null) ...[
                const SizedBox(height: 14),
                Container(
                  key: const Key('log_crop_error_banner'),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.alert.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.alert.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Text(
                    _localError!,
                    style: AppTypography.bodySmall(color: AppColors.alert),
                  ),
                ),
              ],
              const SizedBox(height: 20),

              // Submit Button
              ElevatedButton(
                onPressed: (widget.isSubmitting || _submitting)
                    ? null
                    : _handleSubmit,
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
                child: (widget.isSubmitting || _submitting)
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
                          const Icon(Icons.add_task_rounded, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            'Save Procurement Entry',
                            style: AppTypography.titleSmall(
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
