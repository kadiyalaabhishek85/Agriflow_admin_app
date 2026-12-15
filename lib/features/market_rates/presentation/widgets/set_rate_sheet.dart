import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/constants/app_colors.dart';
import '../controllers/market_rates_controller.dart';
import '../../domain/entities/market_rate_item.dart';
import '../../../../core/widgets/sheet_drag_handle.dart';

/// Modal bottom sheet for "Set New Rate" (bulk grade create).
///
/// Sends one `POST /api/v1/market-rates` per filled grade with
/// `effective_date = today`. Empty grades are never submitted, and there is
/// no bulk endpoint in the verified contract.
class SetRateSheet extends StatefulWidget {
  final MarketRatesController controller;
  final String? initialCropType;
  final List<MarketRateItem> initialRates;

  const SetRateSheet({
    super.key,
    required this.controller,
    this.initialCropType,
    this.initialRates = const [],
  });

  /// Crop options mirror the React reference `CROP_TYPES`.
  static const List<String> cropTypes = [
    'Rice',
    'Wheat',
    'Maize',
    'Cotton',
    'Groundnut',
    'Sugarcane',
    'Turmeric',
    'Chili',
  ];

  static const String customCropOption = '__other_custom__';

  static Future<SetRatesResult?> show(
    BuildContext context, {
    required MarketRatesController controller,
    String? initialCropType,
    List<MarketRateItem> initialRates = const [],
  }) {
    return showModalBottomSheet<SetRatesResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SetRateSheet(
        controller: controller,
        initialCropType: initialCropType,
        initialRates: initialRates,
      ),
    );
  }

  @override
  State<SetRateSheet> createState() => _SetRateSheetState();
}

class _SetRateSheetState extends State<SetRateSheet> {
  String? _crop;
  final TextEditingController _customCropController = TextEditingController();
  final Map<String, TextEditingController> _priceControllers = {
    'A': TextEditingController(),
    'B': TextEditingController(),
    'C': TextEditingController(),
  };
  String? _validationError;
  bool _submitting = false;

  bool get _isEditing => widget.initialCropType != null;

  List<String> get _cropOptions {
    final seen = <String, String>{};
    void addCrop(String? raw) {
      if (raw == null) return;
      final trimmed = raw.trim();
      if (trimmed.isEmpty) return;
      final key = trimmed.toLowerCase();
      seen.putIfAbsent(key, () => trimmed);
    }

    for (final c in SetRateSheet.cropTypes) {
      addCrop(c);
    }
    for (final c in widget.controller.cropTypes) {
      addCrop(c);
    }
    for (final r in widget.controller.rates) {
      addCrop(r.cropType);
    }
    addCrop(widget.initialCropType);
    final list = seen.values.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return list;
  }

  static const Map<String, Color> _gradeChipColors = {
    'A': AppColors.canopy,
    'B': AppColors.warn,
    'C': AppColors.textMuted,
  };

  @override
  void initState() {
    super.initState();
    _crop = widget.initialCropType;
    for (final rate in widget.initialRates) {
      final controller = _priceControllers[rate.grade];
      if (controller != null && controller.text.isEmpty) {
        controller.text = rate.pricePerKg.toString();
      }
    }
  }

  @override
  void dispose() {
    _customCropController.dispose();
    for (final controller in _priceControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _validateAndSubmit() async {
    String? error;
    final effectiveCrop = _crop == SetRateSheet.customCropOption
        ? _customCropController.text.trim()
        : (_crop?.trim() ?? '');
    if (effectiveCrop.isEmpty) {
      error = _crop == SetRateSheet.customCropOption
          ? 'Enter a crop name.'
          : 'Select a crop type.';
    }

    final prices = <String, double>{};
    if (error == null) {
      for (final grade in const ['A', 'B', 'C']) {
        final text = _priceControllers[grade]!.text.trim();
        if (text.isEmpty) continue;
        if (text.length > 10) {
          error = 'Price for Grade $grade is too long.';
          break;
        }
        final value = double.tryParse(text);
        if (value == null) {
          error = 'Enter a valid price for Grade $grade.';
          break;
        }
        if (value <= 0) {
          error = 'Price for Grade $grade must be greater than 0.';
          break;
        }
        prices[grade] = value;
      }
      if (error == null && prices.isEmpty) {
        error = 'Enter at least one grade price.';
      }
    }

    if (error != null) {
      setState(() => _validationError = error);
      return;
    }

    setState(() {
      _validationError = null;
      _submitting = true;
    });

    final result = await widget.controller.setRates(
      cropType: effectiveCrop,
      prices: prices,
    );

    if (!mounted) return;
    Navigator.of(context).pop(result);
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SheetDragHandle(),
            const SizedBox(height: 16),
            Row(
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
                    Icons.trending_up_rounded,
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
                        _isEditing ? 'Edit Market Rates' : 'Set New Rate',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.manrope(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.text,
                        ),
                      ),
                      Text(
                        _isEditing
                            ? 'Saving creates a new rate effective today; history is retained.'
                            : 'Set mandi price per crop and grade',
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
                IconButton(
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 20,
                    color: AppColors.textMuted,
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  splashRadius: 20,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Crop Type',
              style: GoogleFonts.manrope(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.line),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  key: const ValueKey('set-rate-crop-dropdown'),
                  isExpanded: true,
                  value: _crop,
                  hint: Text(
                    'Select crop type...',
                    style: GoogleFonts.manrope(
                      fontSize: 13,
                      color: AppColors.textFaint,
                    ),
                  ),
                  items: [
                    ..._cropOptions.map(
                      (crop) => DropdownMenuItem(
                        value: crop,
                        child: Text(
                          crop,
                          style: GoogleFonts.manrope(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.text,
                          ),
                        ),
                      ),
                    ),
                    DropdownMenuItem(
                      value: SetRateSheet.customCropOption,
                      child: Text(
                        'Other (Enter crop name)',
                        style: GoogleFonts.manrope(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.canopyDeep,
                        ),
                      ),
                    ),
                  ],
                  onChanged: _submitting
                      ? null
                      : (val) => setState(() => _crop = val),
                ),
              ),
            ),
            if (_crop == SetRateSheet.customCropOption) ...[
              const SizedBox(height: 10),
              TextField(
                key: const ValueKey('set-rate-custom-crop-field'),
                controller: _customCropController,
                enabled: !_submitting,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  hintText: 'Enter crop name (e.g. Turmeric, Red Gram)',
                  hintStyle: GoogleFonts.manrope(
                    fontSize: 13,
                    color: AppColors.textFaint,
                  ),
                  filled: true,
                  fillColor: AppColors.surfaceAlt,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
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
              ),
            ],
            const SizedBox(height: 14),
            for (final grade in const ['A', 'B', 'C']) ...[
              _buildPriceField(grade),
              const SizedBox(height: 12),
            ],
            if (_validationError != null) ...[
              Container(
                key: const ValueKey('set-rate-validation'),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.badBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 16,
                      color: AppColors.bad,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _validationError!,
                        style: GoogleFonts.manrope(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.bad,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            Text(
              'Saved as price per kg (price_per_kg) with today\u2019s effective date. '
              '${_isEditing ? 'Existing history is retained. ' : ''}'
              'Only filled grades are submitted.',
              style: GoogleFonts.manrope(
                fontSize: 10.5,
                color: AppColors.textFaint,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              key: const ValueKey('set-rate-submit'),
              onPressed: _submitting ? null : _validateAndSubmit,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                backgroundColor: AppColors.canopy,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _submitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      _isEditing ? 'Update Rates' : 'Save Rates',
                      style: GoogleFonts.manrope(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriceField(String grade) {
    final chipColor = _gradeChipColors[grade] ?? AppColors.textMuted;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 58,
              padding: const EdgeInsets.symmetric(vertical: 4),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: chipColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Grade $grade',
                style: GoogleFonts.manrope(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: chipColor,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Price per kg (₹)',
                style: GoogleFonts.manrope(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        TextField(
          key: ValueKey('set-rate-price-$grade'),
          controller: _priceControllers[grade],
          enabled: !_submitting,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          maxLength: 10,
          decoration: InputDecoration(
            counterText: '',
            hintText: 'e.g. 22.50',
            prefixIcon: const Icon(
              Icons.currency_rupee_rounded,
              size: 18,
              color: AppColors.textMuted,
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
        ),
      ],
    );
  }
}
