import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:reactive_forms/reactive_forms.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/forms/business_form_validation.dart';
import '../../../../core/widgets/sheet_drag_handle.dart';

typedef SubmitTransactionCallback =
    Future<String?> Function({
      required String farmerId,
      required double amount,
      required String direction,
      required String referenceType,
      String? description,
    });

/// Modal bottom sheet for "+ Add Bill / Record Transaction".
class LogTransactionSheet extends StatefulWidget {
  final Map<String, ({String name, String phone, String? village})> farmers;
  final SubmitTransactionCallback? onSubmit;
  final String? fixedDirection;

  const LogTransactionSheet({
    super.key,
    required this.farmers,
    this.onSubmit,
    this.fixedDirection,
  });

  static Future<bool?> show(
    BuildContext context, {
    required Map<String, ({String name, String phone, String? village})>
    farmers,
    SubmitTransactionCallback? onSubmit,
    String? fixedDirection,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => LogTransactionSheet(
        farmers: farmers,
        onSubmit: onSubmit,
        fixedDirection: fixedDirection,
      ),
    );
  }

  @override
  State<LogTransactionSheet> createState() => _LogTransactionSheetState();
}

class _LogTransactionSheetState extends State<LogTransactionSheet> {
  late final FormGroup _form;
  final Map<String, FocusNode> _focusNodes = {
    'farmer_id': FocusNode(),
    'direction': FocusNode(),
    'reference_type': FocusNode(),
    'amount': FocusNode(),
    'description': FocusNode(),
  };
  bool _isSubmitting = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _form = FormGroup({
      'farmer_id': FormControl<String>(
        validators: [BusinessFormValidation.trimmedText(isRequired: true)],
      ),
      'direction': FormControl<String>(
        value: widget.fixedDirection ?? 'credit',
        validators: [
          Validators.oneOf(['credit', 'debit']),
        ],
      ),
      'reference_type': FormControl<String>(
        value: 'billing',
        validators: [
          Validators.oneOf(['billing', 'seed_purchase', 'grain_sale', 'other']),
        ],
      ),
      'amount': FormControl<String>(
        validators: [
          BusinessFormValidation.decimal(
            decimalPlaces: 2,
            isRequired: true,
            minimum: 0.01,
          ),
        ],
      ),
      'description': FormControl<String>(
        validators: [BusinessFormValidation.trimmedText(maxLength: 1000)],
      ),
    });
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
      'farmer_id',
      'direction',
      'reference_type',
      'amount',
      'description',
    ]);
    if (field != null) _focusNodes[field]?.requestFocus();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;

    if (!_form.valid) {
      _focusFirstInvalid();
      return;
    }
    final farmerId = (_form.control('farmer_id').value as String).trim();
    if (!widget.farmers.containsKey(farmerId)) {
      _form.control('farmer_id').setErrors({
        ..._form.control('farmer_id').errors,
        BusinessFormValidation.server: 'Please select a farmer account.',
      });
      _focusNodes['farmer_id']?.requestFocus();
      return;
    }

    final onSubmit = widget.onSubmit;
    if (onSubmit == null) {
      setState(() => _errorText = 'Transaction submission is not configured.');
      return;
    }
    final parsedAmount = double.parse(
      _form.control('amount').value.toString().trim(),
    );

    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });

    final desc = (_form.control('description').value as String?)?.trim() ?? '';
    final err = await onSubmit(
      farmerId: farmerId,
      amount: parsedAmount,
      direction: _form.control('direction').value as String,
      referenceType: _form.control('reference_type').value as String,
      description: desc.isEmpty ? null : desc,
    );

    if (!mounted) return;
    if (err == null) {
      Navigator.of(context).pop(true);
    } else {
      final formError = BusinessFormValidation.applyServerMessage(
        _form,
        err,
        fieldOrder: const [
          'farmer_id',
          'direction',
          'reference_type',
          'amount',
          'description',
        ],
      );
      setState(() {
        _isSubmitting = false;
        _errorText = formError;
      });
      _focusFirstInvalid();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        top: 20,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: ReactiveForm(
          formGroup: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SheetDragHandle(),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppColors.canopyLight,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.add_card_rounded,
                            color: AppColors.canopy,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.fixedDirection == 'credit'
                                    ? 'Record Credit'
                                    : 'Record Transaction',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.manrope(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.text,
                                ),
                              ),
                              Text(
                                'Create manual bill / invoice',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.manrope(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 20,
                      color: AppColors.textMuted,
                    ),
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _label('Select Farmer'),
              const SizedBox(height: 6),
              _dropdownContainer(
                ReactiveDropdownField<String>(
                  formControlName: 'farmer_id',
                  focusNode: _focusNodes['farmer_id'],
                  isExpanded: true,
                  hint: Text(
                    widget.farmers.isEmpty
                        ? 'No farmer accounts available'
                        : 'Choose farmer account...',
                    style: GoogleFonts.manrope(
                      fontSize: 13,
                      color: AppColors.textFaint,
                    ),
                  ),
                  items: widget.farmers.entries.map((entry) {
                    return DropdownMenuItem<String>(
                      value: entry.key,
                      child: Text(
                        entry.value.phone.isNotEmpty
                            ? '${entry.value.name} (${entry.value.phone})'
                            : entry.value.name,
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                  validationMessages: {
                    BusinessFormValidation.requiredTrimmed: (_) =>
                        'Please select a farmer account.',
                    BusinessFormValidation.server: (error) => error.toString(),
                  },
                  onChanged: BusinessFormValidation.clearServerError,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Direction'),
                        const SizedBox(height: 6),
                        _dropdownContainer(
                          ReactiveDropdownField<String>(
                            formControlName: 'direction',
                            focusNode: _focusNodes['direction'],
                            isExpanded: true,
                            readOnly: widget.fixedDirection != null,
                            items: const [
                              DropdownMenuItem(
                                value: 'credit',
                                child: Text('Credit (Inflow)'),
                              ),
                              DropdownMenuItem(
                                value: 'debit',
                                child: Text('Debit (Payout)'),
                              ),
                            ],
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.symmetric(
                                vertical: 12,
                              ),
                            ),
                            validationMessages: {
                              ValidationMessage.oneOf: (_) =>
                                  'Choose a transaction direction.',
                            },
                            onChanged: BusinessFormValidation.clearServerError,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Type'),
                        const SizedBox(height: 6),
                        _dropdownContainer(
                          ReactiveDropdownField<String>(
                            formControlName: 'reference_type',
                            focusNode: _focusNodes['reference_type'],
                            isExpanded: true,
                            items: const [
                              DropdownMenuItem(
                                value: 'billing',
                                child: Text('Service Bill'),
                              ),
                              DropdownMenuItem(
                                value: 'seed_purchase',
                                child: Text('Seed Sale'),
                              ),
                              DropdownMenuItem(
                                value: 'grain_sale',
                                child: Text('Grain Purchase'),
                              ),
                              DropdownMenuItem(
                                value: 'other',
                                child: Text('Other'),
                              ),
                            ],
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.symmetric(
                                vertical: 12,
                              ),
                            ),
                            validationMessages: {
                              ValidationMessage.oneOf: (_) =>
                                  'Choose a transaction type.',
                            },
                            onChanged: BusinessFormValidation.clearServerError,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _label('Amount (₹)'),
              const SizedBox(height: 6),
              ReactiveTextField<String>(
                key: const Key('transaction_amount'),
                formControlName: 'amount',
                focusNode: _focusNodes['amount'],
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  hintText: 'e.g. 5000',
                  prefixIcon: const Icon(
                    Icons.currency_rupee_rounded,
                    size: 18,
                  ),
                  filled: true,
                  fillColor: AppColors.surfaceAlt,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.line),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                ),
                validationMessages: {
                  BusinessFormValidation.requiredTrimmed: (_) =>
                      'Amount is required.',
                  ValidationMessage.number: (_) =>
                      'Enter an amount with up to 2 decimal places.',
                  BusinessFormValidation.minValue: (_) =>
                      'Amount must be greater than ₹0.',
                  BusinessFormValidation.server: (error) => error.toString(),
                },
                onChanged: BusinessFormValidation.clearServerError,
              ),
              const SizedBox(height: 14),
              _label('Description / Memo'),
              const SizedBox(height: 6),
              ReactiveTextField<String>(
                formControlName: 'description',
                focusNode: _focusNodes['description'],
                maxLines: 3,
                maxLength: 1000,
                decoration: InputDecoration(
                  hintText: 'e.g. Custom service fee or transport charge',
                  filled: true,
                  fillColor: AppColors.surfaceAlt,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.line),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                ),
                validationMessages: {
                  BusinessFormValidation.maxLengthTrimmed: (_) =>
                      'Description cannot exceed 1000 characters.',
                  BusinessFormValidation.server: (error) => error.toString(),
                },
                onChanged: BusinessFormValidation.clearServerError,
              ),
              const SizedBox(height: 20),
              if (_errorText != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.badBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.bad.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    _errorText!,
                    style: GoogleFonts.manrope(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.bad,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              ElevatedButton(
                onPressed: _isSubmitting ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.canopy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      )
                    : Text(
                        'Submit Record',
                        style: GoogleFonts.manrope(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Text(
    text,
    style: GoogleFonts.manrope(
      fontSize: 12,
      fontWeight: FontWeight.w700,
      color: AppColors.text,
    ),
  );

  Widget _dropdownContainer(Widget child) => Container(
    constraints: const BoxConstraints(minHeight: 52),
    padding: const EdgeInsets.symmetric(horizontal: 12),
    decoration: BoxDecoration(
      color: AppColors.surfaceAlt,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.line),
    ),
    child: child,
  );
}
