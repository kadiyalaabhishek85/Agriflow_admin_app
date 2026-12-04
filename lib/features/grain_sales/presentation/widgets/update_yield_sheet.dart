import 'package:flutter/material.dart';
import 'package:reactive_forms/reactive_forms.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/forms/business_form_validation.dart';
import '../../../../core/widgets/sheet_drag_handle.dart';

/// Modal bottom sheet for correcting grain-sale yield quantities (kg) and
/// optionally adjusting rate / total payout amount via
/// `PATCH /api/v1/grain-sales/{sale_id}/yield`.
class UpdateYieldSheet extends StatefulWidget {
  final String goodMaterialKg;
  final String wastageKg;
  final String? pricePerKg;
  final String? totalAmount;
  final bool isSubmitting;
  final Future<bool> Function({
    required double goodMaterialKg,
    required double wastageKg,
  })
  onSubmit;
  final Future<bool> Function({
    required double goodMaterialKg,
    required double wastageKg,
    double? pricePerKg,
    double? totalAmount,
  })?
  onSubmitWithAmount;
  final String? Function()? errorMessage;

  const UpdateYieldSheet({
    super.key,
    required this.goodMaterialKg,
    required this.wastageKg,
    this.pricePerKg,
    this.totalAmount,
    required this.isSubmitting,
    required this.onSubmit,
    this.onSubmitWithAmount,
    this.errorMessage,
  });

  static Future<bool?> show({
    required BuildContext context,
    required String goodMaterialKg,
    required String wastageKg,
    String? pricePerKg,
    String? totalAmount,
    required bool isSubmitting,
    required Future<bool> Function({
      required double goodMaterialKg,
      required double wastageKg,
    })
    onSubmit,
    Future<bool> Function({
      required double goodMaterialKg,
      required double wastageKg,
      double? pricePerKg,
      double? totalAmount,
    })?
    onSubmitWithAmount,
    String? Function()? errorMessage,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => UpdateYieldSheet(
        goodMaterialKg: goodMaterialKg,
        wastageKg: wastageKg,
        pricePerKg: pricePerKg,
        totalAmount: totalAmount,
        isSubmitting: isSubmitting,
        onSubmit: onSubmit,
        onSubmitWithAmount: onSubmitWithAmount,
        errorMessage: errorMessage,
      ),
    );
  }

  @override
  State<UpdateYieldSheet> createState() => _UpdateYieldSheetState();
}

class _UpdateYieldSheetState extends State<UpdateYieldSheet> {
  late final FormGroup _form;
  final _goodFocusNode = FocusNode();
  final _wastageFocusNode = FocusNode();
  final _rateFocusNode = FocusNode();
  final _amountFocusNode = FocusNode();

  bool _submitting = false;
  String? _lastProgrammaticTotal;
  bool _manualAmountOverride = false;
  bool _rateChanged = false;
  bool _amountChanged = false;
  String? _localError;

  @override
  void initState() {
    super.initState();
    final initialGood = double.tryParse(widget.goodMaterialKg) ?? 0.0;
    final initialRate = double.tryParse(widget.pricePerKg ?? '');
    final initialAmount = double.tryParse(widget.totalAmount ?? '');
    final computedInitialAmount = (initialAmount != null && initialAmount > 0)
        ? initialAmount
        : ((initialRate != null && initialRate > 0 && initialGood > 0)
              ? (initialGood * initialRate)
              : null);

    _form = FormGroup({
      'good_material_kg': FormControl<String>(
        value: widget.goodMaterialKg,
        validators: [
          BusinessFormValidation.decimal(
            decimalPlaces: 2,
            isRequired: true,
            minimum: 0.01,
          ),
        ],
      ),
      'wastage_kg': FormControl<String>(
        value: widget.wastageKg,
        validators: [
          BusinessFormValidation.decimal(
            decimalPlaces: 2,
            isRequired: true,
            minimum: 0.01,
          ),
        ],
      ),
      'price_per_kg': FormControl<String>(
        value: (initialRate != null && initialRate > 0)
            ? initialRate.toStringAsFixed(2)
            : '',
        validators: [
          BusinessFormValidation.decimal(
            decimalPlaces: 2,
            isRequired: false,
            minimum: 0.01,
          ),
        ],
      ),
      'total_amount': FormControl<String>(
        value: computedInitialAmount != null
            ? computedInitialAmount.toStringAsFixed(2)
            : '',
        validators: [
          BusinessFormValidation.decimal(
            decimalPlaces: 2,
            isRequired: false,
            minimum: 0.01,
          ),
        ],
      ),
    });

    _form.control('good_material_kg').valueChanges.listen((_) {
      _recalculateFromRate();
      if (mounted) setState(() => _localError = null);
    });
    _form.control('wastage_kg').valueChanges.listen((_) {
      if (mounted) setState(() => _localError = null);
    });
    _form.control('price_per_kg').valueChanges.listen((_) {
      _rateChanged = true;
      _manualAmountOverride = false;
      _recalculateFromRate();
      if (mounted) setState(() => _localError = null);
    });
    _form.control('total_amount').valueChanges.listen((value) {
      final current = value?.toString().trim();
      if (_lastProgrammaticTotal != null && current == _lastProgrammaticTotal) {
        _lastProgrammaticTotal = null;
        return;
      }
      _lastProgrammaticTotal = null;
      _amountChanged = true;
      _manualAmountOverride = true;
      if (mounted) setState(() => _localError = null);
    });
  }

  void _recalculateFromRate() {
    if (_manualAmountOverride) return;
    final good = _parseDouble('good_material_kg');
    final rate = _parseDouble('price_per_kg');
    if (good == null || rate == null || good <= 0 || rate <= 0) return;

    final computed = (good * rate).toStringAsFixed(2);
    if (_form.control('total_amount').value?.toString() != computed) {
      _lastProgrammaticTotal = computed;
      _form.control('total_amount').value = computed;
    }
  }

  void _resetToRateCalculation() {
    final good = _parseDouble('good_material_kg') ?? 0.0;
    final rate = _parseDouble('price_per_kg') ?? 0.0;
    final computed = (good * rate).toStringAsFixed(2);
    _manualAmountOverride = false;
    _amountChanged = _rateChanged;
    if (_form.control('total_amount').value?.toString() != computed) {
      _lastProgrammaticTotal = computed;
      _form.control('total_amount').value = computed;
    }
    setState(() {});
  }

  double? _parseDouble(String controlName) {
    final raw = _form.control(controlName).value?.toString().trim() ?? '';
    if (raw.isEmpty) return null;
    return double.tryParse(raw);
  }

  @override
  void dispose() {
    _form.dispose();
    _goodFocusNode.dispose();
    _wastageFocusNode.dispose();
    _rateFocusNode.dispose();
    _amountFocusNode.dispose();
    super.dispose();
  }

  void _focusFirstInvalid() {
    final field = BusinessFormValidation.firstInvalidControl(_form, const [
      'good_material_kg',
      'wastage_kg',
      'price_per_kg',
      'total_amount',
    ]);
    if (field == 'good_material_kg') _goodFocusNode.requestFocus();
    if (field == 'wastage_kg') _wastageFocusNode.requestFocus();
    if (field == 'price_per_kg') _rateFocusNode.requestFocus();
    if (field == 'total_amount') _amountFocusNode.requestFocus();
  }

  Future<void> _handleSubmit() async {
    if (!_form.valid) {
      final hasZeroError = const [
        'good_material_kg',
        'wastage_kg',
        'price_per_kg',
        'total_amount',
      ].any((name) => _form.control(name).hasError(BusinessFormValidation.minValue));
      setState(() {
        _localError = hasZeroError
            ? 'Zeros cannot be accepted. Please enter values greater than 0.'
            : null;
      });
      _focusFirstInvalid();
      return;
    }
    final good = double.parse(
      _form.control('good_material_kg').value.toString().trim(),
    );
    final wastage = double.parse(
      _form.control('wastage_kg').value.toString().trim(),
    );
    final rate = _parseDouble('price_per_kg');
    final amount = _parseDouble('total_amount');

    double? submitPricePerKg;
    double? submitTotalAmount;
    if (_amountChanged || _rateChanged) {
      if (_manualAmountOverride && amount != null) {
        submitTotalAmount = double.parse(amount.toStringAsFixed(2));
        submitPricePerKg = good > 0
            ? double.parse((amount / good).toStringAsFixed(2))
            : rate;
      } else if (rate != null) {
        submitPricePerKg = double.parse(rate.toStringAsFixed(2));
        submitTotalAmount = double.parse((good * rate).toStringAsFixed(2));
      } else if (amount != null) {
        submitTotalAmount = double.parse(amount.toStringAsFixed(2));
      }
    }

    setState(() {
      _submitting = true;
      _localError = null;
    });
    final bool success;
    if (widget.onSubmitWithAmount != null) {
      success = await widget.onSubmitWithAmount!(
        goodMaterialKg: good,
        wastageKg: wastage,
        pricePerKg: submitPricePerKg,
        totalAmount: submitTotalAmount,
      );
    } else {
      success = await widget.onSubmit(
        goodMaterialKg: good,
        wastageKg: wastage,
      );
    }
    if (!mounted) return;
    setState(() => _submitting = false);

    if (success) {
      Navigator.of(context).pop(true);
      return;
    }
    final message =
        widget.errorMessage?.call() ??
        'Could not update yield. Please try again.';
    final formError = BusinessFormValidation.applyServerMessage(
      _form,
      message,
      fieldOrder: const [
        'good_material_kg',
        'wastage_kg',
        'price_per_kg',
        'total_amount',
      ],
    );
    setState(() => _localError = formError);
    _focusFirstInvalid();
  }

  InputDecoration _decoration(String hint, {String? prefixText}) {
    return InputDecoration(
      hintText: hint,
      prefixText: prefixText,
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

  Widget _buildCalculationCard() {
    final good = _parseDouble('good_material_kg') ?? 0.0;
    final wastage = _parseDouble('wastage_kg') ?? 0.0;
    final raw = good + wastage;
    final rate = _parseDouble('price_per_kg');
    final typedAmount = _parseDouble('total_amount');

    final computedByRate = (rate != null) ? good * rate : null;
    final finalAmount = _manualAmountOverride
        ? (typedAmount ?? computedByRate ?? 0.0)
        : (computedByRate ?? typedAmount ?? 0.0);
    final effectiveRate = _manualAmountOverride
        ? (good > 0 ? finalAmount / good : (rate ?? 0.0))
        : (rate ?? (good > 0 && finalAmount > 0 ? finalAmount / good : 0.0));

    return Container(
      key: const Key('update_yield_calculation_summary'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'AMOUNT CALCULATION',
                style: AppTypography.eyebrow(color: AppColors.canopyDeep),
              ),
              if (_manualAmountOverride)
                GestureDetector(
                  key: const Key('update_yield_reset_amount_btn'),
                  onTap: _resetToRateCalculation,
                  child: const Text(
                    'Reset to Rate × Kg',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.canopyDeep,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          _calcRow(
            'Raw Intake Total',
            '${raw.toStringAsFixed(2)} kg (${(raw / 100).toStringAsFixed(2)} qtl)',
          ),
          const SizedBox(height: 4),
          _calcRow(
            'Rate per kg / qtl',
            '₹${effectiveRate.toStringAsFixed(2)}/kg (₹${(effectiveRate * 100).toStringAsFixed(0)}/qtl)',
          ),
          const SizedBox(height: 4),
          _calcRow(
            _manualAmountOverride ? 'Formula (Custom)' : 'Formula (Good × Rate)',
            '${good.toStringAsFixed(2)} kg × ₹${effectiveRate.toStringAsFixed(2)}',
          ),
          const Divider(height: 14, color: AppColors.line),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _manualAmountOverride
                    ? 'Adjusted Payout Amount'
                    : 'Total Payout Amount',
                style: AppTypography.bodySmall(
                  color: AppColors.text,
                ).copyWith(fontWeight: FontWeight.w700),
              ),
              Text(
                '₹${finalAmount.toStringAsFixed(2)}',
                key: const Key('update_yield_calculated_total_text'),
                style: AppTypography.titleMedium(
                  color: AppColors.canopyDeep,
                ).copyWith(fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _calcRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            style: AppTypography.caption(color: AppColors.textMuted),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: AppTypography.caption(
            color: AppColors.text,
          ).copyWith(fontWeight: FontWeight.w600),
        ),
      ],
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
                        'YIELD CORRECTION',
                        style: AppTypography.eyebrow(
                          color: AppColors.canopyDeep,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Update Yield Quantities',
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Good Material (kg) *',
                          style: AppTypography.bodySmall(
                            color: AppColors.text,
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        ReactiveTextField<String>(
                          key: const Key('update_yield_good_kg'),
                          formControlName: 'good_material_kg',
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
                                'Zeros cannot be accepted. Enter a value > 0.',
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
                        Text(
                          'Wastage (kg) *',
                          style: AppTypography.bodySmall(
                            color: AppColors.text,
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        ReactiveTextField<String>(
                          key: const Key('update_yield_wastage_kg'),
                          formControlName: 'wastage_kg',
                          focusNode: _wastageFocusNode,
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
                                'Zeros cannot be accepted. Enter a value > 0.',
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
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Rate (₹/kg)',
                          style: AppTypography.bodySmall(
                            color: AppColors.text,
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        ReactiveTextField<String>(
                          key: const Key('update_yield_rate_per_kg'),
                          formControlName: 'price_per_kg',
                          focusNode: _rateFocusNode,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: _decoration(
                            'Market rate',
                            prefixText: '₹ ',
                          ),
                          validationMessages: {
                            ValidationMessage.number: (_) =>
                                'Enter a valid rate.',
                            BusinessFormValidation.minValue: (_) =>
                                'Zeros cannot be accepted. Enter a value > 0.',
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
                        Text(
                          'Total Amount (₹)',
                          style: AppTypography.bodySmall(
                            color: AppColors.text,
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        ReactiveTextField<String>(
                          key: const Key('update_yield_total_amount'),
                          formControlName: 'total_amount',
                          focusNode: _amountFocusNode,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: _decoration(
                            'Auto or custom',
                            prefixText: '₹ ',
                          ),
                          validationMessages: {
                            ValidationMessage.number: (_) =>
                                'Enter a valid amount.',
                            BusinessFormValidation.minValue: (_) =>
                                'Zeros cannot be accepted. Enter a value > 0.',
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
              const SizedBox(height: 12),
              _buildCalculationCard(),
              if (_localError != null) ...[
                const SizedBox(height: 12),
                Container(
                  key: const Key('update_yield_error'),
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
              ElevatedButton(
                key: const Key('update_yield_submit_btn'),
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
                          const Icon(Icons.scale_rounded, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            'Save Yield',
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
