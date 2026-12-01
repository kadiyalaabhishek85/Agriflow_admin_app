import 'package:flutter/material.dart';
import 'package:reactive_forms/reactive_forms.dart';
import 'package:agriflow_admin/core/constants/app_colors.dart';
import 'package:agriflow_admin/core/constants/app_typography.dart';
import 'package:agriflow_admin/core/forms/business_form_validation.dart';
import 'package:agriflow_admin/core/widgets/sheet_drag_handle.dart';

/// Modal bottom sheet for recording crop inspection on a delivered booking
/// via POST /api/v1/bookings/{booking_id}/inspect.
class InspectBookingSheet extends StatefulWidget {
  final bool isSubmitting;
  final double expectedQuantityKg;
  final Future<bool> Function({
    required double goodQuantityKg,
    required double badQuantityKg,
    String? rejectionReason,
    String? notes,
  })
  onSubmit;
  final String? Function()? errorMessage;

  const InspectBookingSheet({
    super.key,
    required this.isSubmitting,
    required this.expectedQuantityKg,
    required this.onSubmit,
    this.errorMessage,
  });

  static Future<bool?> show({
    required BuildContext context,
    required bool isSubmitting,
    required double expectedQuantityKg,
    required Future<bool> Function({
      required double goodQuantityKg,
      required double badQuantityKg,
      String? rejectionReason,
      String? notes,
    })
    onSubmit,
    String? Function()? errorMessage,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => InspectBookingSheet(
        isSubmitting: isSubmitting,
        expectedQuantityKg: expectedQuantityKg,
        onSubmit: onSubmit,
        errorMessage: errorMessage,
      ),
    );
  }

  @override
  State<InspectBookingSheet> createState() => _InspectBookingSheetState();
}

class _InspectBookingSheetState extends State<InspectBookingSheet> {
  late final FormGroup _form;
  final _goodFocusNode = FocusNode();
  final _badFocusNode = FocusNode();
  final _reasonFocusNode = FocusNode();
  final _notesFocusNode = FocusNode();
  bool _submitting = false;
  String? _localError;

  @override
  void initState() {
    super.initState();
    _form = FormGroup({
      'good_quantity_kg': FormControl<String>(
        validators: [
          BusinessFormValidation.decimal(
            decimalPlaces: 2,
            isRequired: true,
            minimum: 0,
          ),
        ],
      ),
      'bad_quantity_kg': FormControl<String>(
        validators: [
          BusinessFormValidation.decimal(
            decimalPlaces: 2,
            isRequired: true,
            minimum: 0,
          ),
          BusinessFormValidation.sumEqualsValue(
            firstControl: 'good_quantity_kg',
            secondControl: 'bad_quantity_kg',
            total: widget.expectedQuantityKg,
          ),
        ],
      ),
      'rejection_reason': FormControl<String>(),
      'notes': FormControl<String>(),
    });
    _form.control('bad_quantity_kg').updateValueAndValidity();
    _form.control('good_quantity_kg').valueChanges.listen((_) {
      _form.control('bad_quantity_kg').updateValueAndValidity();
    });
  }

  @override
  void dispose() {
    _form.dispose();
    _goodFocusNode.dispose();
    _badFocusNode.dispose();
    _reasonFocusNode.dispose();
    _notesFocusNode.dispose();
    super.dispose();
  }

  void _focusFirstInvalid() {
    final field = BusinessFormValidation.firstInvalidControl(_form, const [
      'good_quantity_kg',
      'bad_quantity_kg',
      'rejection_reason',
      'notes',
    ]);
    switch (field) {
      case 'good_quantity_kg':
        _goodFocusNode.requestFocus();
      case 'bad_quantity_kg':
        _badFocusNode.requestFocus();
      case 'rejection_reason':
        _reasonFocusNode.requestFocus();
      case 'notes':
        _notesFocusNode.requestFocus();
    }
  }

  Future<void> _handleSubmit() async {
    _form.control('bad_quantity_kg').updateValueAndValidity();
    if (!_form.valid) {
      _focusFirstInvalid();
      return;
    }
    final good = double.parse(
      _form.control('good_quantity_kg').value.toString().trim(),
    );
    final bad = double.parse(
      _form.control('bad_quantity_kg').value.toString().trim(),
    );
    final rejectionReason = (_form.control('rejection_reason').value as String?)
        ?.trim();
    final notes = (_form.control('notes').value as String?)?.trim();

    setState(() {
      _submitting = true;
      _localError = null;
    });
    final success = await widget.onSubmit(
      goodQuantityKg: good,
      badQuantityKg: bad,
      rejectionReason: rejectionReason == null || rejectionReason.isEmpty
          ? null
          : rejectionReason,
      notes: notes == null || notes.isEmpty ? null : notes,
    );
    if (!mounted) return;
    setState(() => _submitting = false);

    if (success) {
      Navigator.of(context).pop(true);
      return;
    }
    final message =
        widget.errorMessage?.call() ?? 'Could not record inspection.';
    final formError = BusinessFormValidation.applyServerMessage(
      _form,
      message,
      fieldOrder: const [
        'good_quantity_kg',
        'bad_quantity_kg',
        'rejection_reason',
        'notes',
      ],
    );
    setState(() => _localError = formError);
    _focusFirstInvalid();
  }

  InputDecoration _decoration(String hint) {
    return InputDecoration(
      hintText: hint,
      fillColor: AppColors.surfaceAlt,
      filled: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.line),
      ),
    );
  }

  Widget _label(String text) {
    return Text(
      text,
      style: AppTypography.bodySmall(
        color: AppColors.text,
      ).copyWith(fontWeight: FontWeight.w700),
    );
  }

  @override
  Widget build(BuildContext context) {
    final busy = _submitting || widget.isSubmitting;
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
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CROP INSPECTION',
                        style: AppTypography.eyebrow(
                          color: AppColors.canopyDeep,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Record Inspection',
                        style: AppTypography.titleLarge(color: AppColors.text),
                      ),
                    ],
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
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Good Quantity (kg) *'),
                        const SizedBox(height: 6),
                        ReactiveTextField<String>(
                          formControlName: 'good_quantity_kg',
                          focusNode: _goodFocusNode,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: _decoration('e.g. 950.0'),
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
                          onChanged: BusinessFormValidation.clearServerError,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Bad Quantity (kg) *'),
                        const SizedBox(height: 6),
                        ReactiveTextField<String>(
                          formControlName: 'bad_quantity_kg',
                          focusNode: _badFocusNode,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: _decoration('e.g. 50.0'),
                          validationMessages: {
                            BusinessFormValidation.requiredTrimmed: (_) =>
                                'Required',
                            ValidationMessage.number: (_) =>
                                'Enter a non-negative number with up to 2 decimals.',
                            BusinessFormValidation.minValue: (_) =>
                                'Must be zero or greater.',
                            BusinessFormValidation.sumMismatch: (_) =>
                                'Good and bad quantities must equal the booked quantity (${widget.expectedQuantityKg} kg).',
                            BusinessFormValidation.server: (error) =>
                                error.toString(),
                          },
                          onChanged: BusinessFormValidation.clearServerError,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _label('Rejection Reason'),
              const SizedBox(height: 6),
              ReactiveTextField<String>(
                formControlName: 'rejection_reason',
                focusNode: _reasonFocusNode,
                decoration: _decoration('Optional — if quality is rejected'),
                onChanged: BusinessFormValidation.clearServerError,
              ),
              const SizedBox(height: 14),
              _label('Notes'),
              const SizedBox(height: 6),
              ReactiveTextField<String>(
                formControlName: 'notes',
                focusNode: _notesFocusNode,
                maxLines: 3,
                decoration: _decoration('Optional observations'),
                onChanged: BusinessFormValidation.clearServerError,
              ),
              if (_localError != null) ...[
                const SizedBox(height: 12),
                Container(
                  key: const Key('inspect_booking_error'),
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
              const SizedBox(height: 24),
              ElevatedButton(
                key: const Key('inspect_booking_submit_btn'),
                onPressed: busy ? null : _handleSubmit,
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
                          const Icon(Icons.fact_check_outlined, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            'Submit Inspection',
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
