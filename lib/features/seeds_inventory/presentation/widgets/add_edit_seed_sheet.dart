import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/network/error_sanitizer.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/squircle_icon_button.dart';
import '../../data/services/seed_image_memory_cache.dart';
import '../../domain/entities/seed_inventory_item.dart';
import '../../domain/entities/seed_warehouse_brief.dart';
import '../../domain/exceptions/seeds_inventory_exception.dart';
import 'seed_image_picker.dart';
import '../../../../core/widgets/sheet_drag_handle.dart';

/// Bottom sheet modal for adding or editing a seed product in the catalog.
/// Implements live FastAPI OpenAPI schemas including Grade A/B/C pricing,
/// multi-warehouse assignment checkboxes, max order quantity, and seed image upload.
class AddEditSeedSheet extends StatefulWidget {
  final SeedInventoryItem? seed;
  final List<SeedWarehouseBrief> availableWarehouses;
  final List<SeedInventoryItem> inventorySeeds;
  final Future<bool> Function({
    required String name,
    required double pricePerKg,
    required double stockKg,
    String? cropType,
    String? variety,
    double? priceGradeA,
    double? priceGradeB,
    double? priceGradeC,
    double? maxOrderQuantityKg,
    List<String>? warehouseIds,
    String? description,
    String? imageUrl,
  })
  onAdd;

  final Future<bool> Function({
    required String seedId,
    String? name,
    String? cropType,
    String? variety,
    double? pricePerKg,
    double? priceGradeA,
    double? priceGradeB,
    double? priceGradeC,
    double? maxOrderQuantityKg,
    double? stockKg,
    List<String>? warehouseIds,
    String? description,
    String? imageUrl,
    bool? isActive,
  })
  onEdit;

  final Future<String?> Function({
    required List<int> fileBytes,
    required String fileName,
    required String contentType,
  })?
  onUploadImage;

  /// Injectable image picker; defaults to the device gallery picker.
  final SeedImagePicker? imagePicker;

  /// Optional provider returning the latest controller error when [onAdd] / [onEdit] returns false.
  final String? Function()? errorProvider;

  const AddEditSeedSheet({
    super.key,
    this.seed,
    this.availableWarehouses = const [],
    this.inventorySeeds = const [],
    required this.onAdd,
    required this.onEdit,
    this.onUploadImage,
    this.imagePicker,
    this.errorProvider,
  });

  @override
  State<AddEditSeedSheet> createState() => _AddEditSeedSheetState();
}

class _AddEditSeedSheetState extends State<AddEditSeedSheet> {
  static const List<String> _commonCropTypes = [
    'Rice',
    'Wheat',
    'Maize',
    'Cotton',
    'Groundnut',
    'Sugarcane',
    'Turmeric',
    'Chili',
    'Other',
  ];

  static const Map<String, List<String>> _commonVarietiesByCrop = {
    'rice': ['BPT-5204 (Samba Mahsuri)', 'RNR-15048', 'MTU-1010', 'IR-64', 'Swarna'],
    'wheat': ['HD-2967', 'HD-3086', 'PBW-550', 'Lok-1'],
    'maize': ['DKC-9144', 'NK-6240', 'P-3396', 'DHM-117'],
    'cotton': ['BG-II Hybrid', 'RCH-2 BG II', 'Jadoo BG II', 'Ajeet-155'],
    'groundnut': ['K-6', 'TMV-2', 'TAG-24', 'Dharani'],
    'sugarcane': ['CO-86032', 'CO-0238', 'CO-62175'],
    'turmeric': ['Salem', 'Erode Local', 'Prathibha', 'Roma'],
    'chili': ['Teja (S-17)', 'Byadgi', 'Guntur Sannam', 'Armour'],
  };

  static const List<String> _fallbackCommonVarieties = [
    'Hybrid',
    'High Yielding (HYV)',
    'Desi / Local',
    'Certified Variety',
    'Open Pollinated',
  ];

  late final TextEditingController _nameController;
  late final TextEditingController _cropTypeController;
  late final TextEditingController _varietyController;
  late final TextEditingController _priceController;
  late final TextEditingController _priceGradeAController;
  late final TextEditingController _priceGradeBController;
  late final TextEditingController _priceGradeCController;
  late final TextEditingController _maxOrderController;
  late final TextEditingController _stockQtlController;
  late final TextEditingController _descController;

  String? _nameError;
  String? _cropTypeError;
  String? _varietyError;
  String? _priceError;
  String? _stockError;
  String? _gradeAError;
  String? _gradeBError;
  String? _gradeCError;
  String? _maxOrderError;
  String? _submitError;
  String? _uploadError;

  late bool _isActive;
  late List<String> _selectedWarehouseIds;
  String? _cropTypeSelection;
  String? _varietySelection;
  String? _imageUrl;
  Uint8List? _localPreviewBytes;
  bool _isSubmitting = false;
  bool _isUploading = false;
  late final SeedImagePicker _imagePicker;
  final _warehouseSearchController = TextEditingController();
  bool _showAllWarehouses = false;

  bool get isEditing => widget.seed != null;

  List<String> get _cropTypeOptions {
    final options = <String>[];
    for (final crop in [
      ..._commonCropTypes,
      ...widget.inventorySeeds.map((seed) => seed.cropType ?? ''),
      widget.seed?.cropType ?? '',
    ]) {
      final value = crop.trim();
      if (value.isNotEmpty &&
          value.toLowerCase() != 'other' &&
          !options.any(
            (option) => option.toLowerCase() == value.toLowerCase(),
          )) {
        options.add(value);
      }
    }
    return [...options, 'Other'];
  }

  List<String> get _varietyOptions => _varietyOptionsFor(
    _cropTypeSelection == 'Other'
        ? _cropTypeController.text
        : _cropTypeSelection,
  );

  List<String> _varietyOptionsFor(String? cropType) {
    final selectedCrop = cropType?.trim().toLowerCase() ?? '';
    final isOtherSelected =
        _cropTypeSelection == 'Other' || selectedCrop == 'other';
    final options = <String>[];

    void addOption(String raw) {
      final value = raw.trim();
      if (value.isNotEmpty &&
          value.toLowerCase() != 'other' &&
          !options.any((o) => o.toLowerCase() == value.toLowerCase())) {
        options.add(value);
      }
    }

    final seeds = [
      ...widget.inventorySeeds,
      if (widget.seed != null) widget.seed!,
    ];

    if (selectedCrop.isNotEmpty && selectedCrop != 'other') {
      for (final seed in seeds) {
        if (seed.cropType?.trim().toLowerCase() == selectedCrop &&
            seed.variety != null) {
          addOption(seed.variety!);
        }
      }
      for (final preset in _commonVarietiesByCrop[selectedCrop] ?? const []) {
        addOption(preset);
      }
    }

    if (isOtherSelected || options.isEmpty) {
      for (final seed in seeds) {
        if (seed.variety != null) addOption(seed.variety!);
      }
      for (final fallback in _fallbackCommonVarieties) {
        addOption(fallback);
      }
    }
    return options;
  }

  void _toggleWarehouse(SeedWarehouseBrief warehouse, bool isSelected) {
    setState(() {
      if (isSelected) {
        _selectedWarehouseIds.remove(warehouse.id);
      } else {
        _selectedWarehouseIds.add(warehouse.id);
      }
    });
  }

  Widget _buildSelectField({
    required String label,
    required String? value,
    required List<String> options,
    required String hint,
    required ValueChanged<String?> onChanged,
    String? errorText,
    bool enabled = true,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.bodySmall(
            color: AppColors.text,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: AppColors.surfaceAlt,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: errorText == null ? AppColors.line : AppColors.bad,
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              key: ValueKey(
                label.startsWith('Crop Type')
                    ? 'seed-crop-type-dropdown'
                    : 'seed-variety-dropdown',
              ),
              value: (value != null && options.contains(value)) ? value : null,
              isExpanded: true,
              hint: Text(
                hint,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption(color: AppColors.textFaint),
              ),
              items: options
                  .map(
                    (option) => DropdownMenuItem<String>(
                      value: option,
                      child: Text(
                        option,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySmall(color: AppColors.text),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: enabled ? onChanged : null,
            ),
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: 4),
          Text(errorText, style: AppTypography.caption(color: AppColors.bad)),
        ],
      ],
    );
  }

  @override
  void initState() {
    super.initState();
    _imagePicker = widget.imagePicker ?? SeedImagePicker();
    final seed = widget.seed;
    _nameController = TextEditingController(text: seed?.name ?? '');
    _cropTypeController = TextEditingController(text: seed?.cropType ?? '');
    _varietyController = TextEditingController(text: seed?.variety ?? '');
    _priceController = TextEditingController(
      text: seed != null ? seed.displayPrice : '',
    );
    _priceGradeAController = TextEditingController(
      text: seed?.displayPriceGradeA ?? '',
    );
    _priceGradeBController = TextEditingController(
      text: seed?.displayPriceGradeB ?? '',
    );
    _priceGradeCController = TextEditingController(
      text: seed?.displayPriceGradeC ?? '',
    );
    _maxOrderController = TextEditingController(
      text: seed?.displayMaxOrderQuantity ?? '',
    );
    // User enters stock in Quintals (1 Qtl = 100 Kg)
    _stockQtlController = TextEditingController(
      text: seed != null ? seed.displayStockQtl : '',
    );
    _descController = TextEditingController(text: seed?.description ?? '');
    _imageUrl = seed?.imageUrl?.trim();
    if (_imageUrl?.isEmpty == true) _imageUrl = null;
    _isActive = seed?.isActive ?? true;

    // Initialize selected warehouse IDs from seed or fallback to warehouseId
    final savedWarehouseIds = seed?.warehouseIds ?? const <String>[];
    _selectedWarehouseIds = List<String>.from(
      savedWarehouseIds.isNotEmpty
          ? savedWarehouseIds
          : seed?.warehouses.isNotEmpty == true
          ? seed!.warehouses.map((warehouse) => warehouse.id)
          : seed?.warehouseId != null
          ? [seed!.warehouseId!]
          : <String>[],
    );
    final cropType = seed?.cropType?.trim();
    _cropTypeSelection = cropType == null || cropType.isEmpty
        ? null
        : _cropTypeOptions.contains(cropType)
        ? cropType
        : 'Other';
    final variety = seed?.variety?.trim();
    _varietySelection = variety == null || variety.isEmpty
        ? null
        : _varietyOptionsFor(cropType).contains(variety)
        ? variety
        : 'Other';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _cropTypeController.dispose();
    _varietyController.dispose();
    _priceController.dispose();
    _priceGradeAController.dispose();
    _priceGradeBController.dispose();
    _priceGradeCController.dispose();
    _maxOrderController.dispose();
    _stockQtlController.dispose();
    _descController.dispose();
    _warehouseSearchController.dispose();
    super.dispose();
  }

  bool _validate() {
    bool valid = true;
    final issues = <String>[];
    setState(() {
      _nameError = null;
      _cropTypeError = null;
      _varietyError = null;
      _priceError = null;
      _stockError = null;
      _gradeAError = null;
      _gradeBError = null;
      _gradeCError = null;
      _maxOrderError = null;
      _submitError = null;

      final name = _nameController.text.trim();
      if (name.length < 2) {
        _nameError = 'Seed name must be at least 2 characters';
        issues.add(_nameError!);
        valid = false;
      } else if (name.length > 120) {
        _nameError = 'Seed name must be under 120 characters';
        issues.add(_nameError!);
        valid = false;
      }

      if (_cropTypeController.text.trim().isEmpty) {
        _cropTypeError = 'Select or enter a crop type';
        issues.add(_cropTypeError!);
        valid = false;
      }
      if (_varietyController.text.trim().isEmpty) {
        _varietyError = 'Select or enter a variety';
        issues.add(_varietyError!);
        valid = false;
      }

      final priceText = _priceController.text.trim();
      final price = double.tryParse(priceText);
      if (priceText.isEmpty || price == null || price <= 0) {
        _priceError = 'Base price must be greater than 0';
        issues.add(_priceError!);
        valid = false;
      }

      final stockText = _stockQtlController.text.trim();
      final stock = double.tryParse(stockText);
      if (stockText.isEmpty || stock == null || stock < 0) {
        _stockError = 'Stock must be 0 or greater';
        issues.add(_stockError!);
        valid = false;
      }

      final gradeAText = _priceGradeAController.text.trim();
      if (gradeAText.isNotEmpty) {
        final val = double.tryParse(gradeAText);
        if (val == null || val <= 0) {
          _gradeAError = 'Must be > 0';
          issues.add('Grade A price must be > 0');
          valid = false;
        }
      }

      final gradeBText = _priceGradeBController.text.trim();
      if (gradeBText.isNotEmpty) {
        final val = double.tryParse(gradeBText);
        if (val == null || val <= 0) {
          _gradeBError = 'Must be > 0';
          issues.add('Grade B price must be > 0');
          valid = false;
        }
      }

      final gradeCText = _priceGradeCController.text.trim();
      if (gradeCText.isNotEmpty) {
        final val = double.tryParse(gradeCText);
        if (val == null || val <= 0) {
          _gradeCError = 'Must be > 0';
          issues.add('Grade C price must be > 0');
          valid = false;
        }
      }

      final maxOrderText = _maxOrderController.text.trim();
      if (maxOrderText.isNotEmpty) {
        final val = double.tryParse(maxOrderText);
        if (val == null || val <= 0) {
          _maxOrderError = 'Must be > 0';
          issues.add('Maximum order quantity must be > 0');
          valid = false;
        }
      }

      if (!valid && issues.isNotEmpty) {
        _submitError = issues.join('\n');
      }
    });

    return valid;
  }

  Future<void> _handleSubmit() async {
    if (!_validate()) return;

    final price = double.parse(_priceController.text.trim());
    final stockQtl = double.parse(_stockQtlController.text.trim());
    final stockKg = stockQtl * 100.0;

    final priceGradeA = _priceGradeAController.text.trim().isNotEmpty
        ? double.tryParse(_priceGradeAController.text.trim())
        : null;
    final priceGradeB = _priceGradeBController.text.trim().isNotEmpty
        ? double.tryParse(_priceGradeBController.text.trim())
        : null;
    final priceGradeC = _priceGradeCController.text.trim().isNotEmpty
        ? double.tryParse(_priceGradeCController.text.trim())
        : null;
    final maxOrder = _maxOrderController.text.trim().isNotEmpty
        ? double.tryParse(_maxOrderController.text.trim())
        : null;

    final name = _nameController.text.trim();
    final cropType = _cropTypeController.text.trim().isNotEmpty
        ? _cropTypeController.text.trim()
        : null;
    final variety = _varietyController.text.trim().isNotEmpty
        ? _varietyController.text.trim()
        : null;
    final desc = _descController.text.trim().isNotEmpty
        ? _descController.text.trim()
        : null;
    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });

    bool success;
    if (isEditing) {
      success = await widget.onEdit(
        seedId: widget.seed!.id,
        name: name,
        cropType: cropType,
        variety: variety,
        pricePerKg: price,
        priceGradeA: priceGradeA,
        priceGradeB: priceGradeB,
        priceGradeC: priceGradeC,
        maxOrderQuantityKg: maxOrder,
        stockKg: stockKg,
        warehouseIds: _selectedWarehouseIds,
        description: desc,
        imageUrl: _imageUrl ?? (widget.seed?.imageUrl != null ? '' : null),
        isActive: _isActive,
      );
    } else {
      success = await widget.onAdd(
        name: name,
        cropType: cropType,
        variety: variety,
        pricePerKg: price,
        priceGradeA: priceGradeA,
        priceGradeB: priceGradeB,
        priceGradeC: priceGradeC,
        maxOrderQuantityKg: maxOrder,
        stockKg: stockKg,
        warehouseIds: _selectedWarehouseIds,
        description: desc,
        imageUrl: _imageUrl,
      );
    }

    if (mounted) {
      setState(() {
        _isSubmitting = false;
        if (!success) {
          _submitError =
              widget.errorProvider?.call() ??
              'Unable to save seed changes. Please try again.';
        }
      });
      if (success) {
        Navigator.of(context).pop(true);
      }
    }
  }

  Future<void> _chooseImageSource() async {
    if (widget.onUploadImage == null || _isUploading || _isSubmitting) return;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Choose from Gallery'),
                onTap: () => Navigator.of(context).pop(ImageSource.gallery),
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text('Take Photo'),
                onTap: () => Navigator.of(context).pop(ImageSource.camera),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || source == null) return;
    await _handleImageUpload(source);
  }

  static const int _maxImageBytes = 5 * 1024 * 1024;
  static const Set<String> _allowedImageMimeTypes = {
    'image/jpeg',
    'image/jpg',
    'image/png',
    'image/webp',
  };

  Future<void> _handleImageUpload(ImageSource source) async {
    if (widget.onUploadImage == null || _isUploading || _isSubmitting) return;
    setState(() {
      _uploadError = null;
    });

    try {
      final picked = await _imagePicker.pickImageFrom(source);
      if (picked == null) return;

      final mime = picked.mimeType.trim().toLowerCase();
      if (!_allowedImageMimeTypes.contains(mime)) {
        if (mounted) {
          setState(
            () => _uploadError =
                'Unsupported image format. Please choose JPG, PNG, or WebP.',
          );
        }
        return;
      }
      if (picked.bytes.isEmpty || picked.bytes.length > _maxImageBytes) {
        if (mounted) {
          setState(
            () => _uploadError = 'Image size must be between 1 byte and 5 MB.',
          );
        }
        return;
      }

      final localBytes = Uint8List.fromList(picked.bytes);
      if (mounted) {
        setState(() {
          _isUploading = true;
          _localPreviewBytes = localBytes;
        });
      }

      final url = await widget.onUploadImage!(
        fileBytes: picked.bytes,
        fileName: picked.fileName,
        contentType: picked.mimeType,
      );

      if (mounted && url != null) {
        SeedImageMemoryCache.put(url, localBytes);
        setState(() {
          _imageUrl = url;
          _localPreviewBytes = localBytes;
        });
      }

      if (mounted) {
        if (url != null && url.isNotEmpty) {
          setState(() {
            _imageUrl = url;
          });
        } else {
          setState(
            () => _uploadError =
                'Image upload completed, but the server did not return a public image URL.',
          );
        }
      }
    } on SeedsInventoryException catch (e) {
      if (mounted) setState(() => _uploadError = e.message);
    } catch (_) {
      // Never display raw exception text — fixed safe message only.
      if (mounted) {
        setState(() => _uploadError = ErrorSanitizer.genericErrorMessage);
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.9;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag handle
              SheetDragHandle(),
              const SizedBox(height: 14),

              // Title and Close Button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Seed catalogue',
                          style: AppTypography.eyebrow(
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isEditing
                              ? 'Edit Seed Product'
                              : 'Add New Seed Variety',
                          style: AppTypography.titleLarge(
                            color: AppColors.text,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  SquircleIconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onTap: () => Navigator.of(context).pop(),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              if (_submitError != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.badLight,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.bad.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    _submitError!,
                    style: AppTypography.bodySmall(color: AppColors.bad),
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // 1. Seed Image Section
              _buildImageSection(),
              const SizedBox(height: 16),

              // 2. Seed Name
              AppTextField(
                fillColor: AppColors.surfaceAlt,
                label: 'Seed Name *',
                controller: _nameController,
                hint: 'e.g. BPT-5204 (Samba Mahsuri)',
                errorText: _nameError,
                enabled: !_isSubmitting,
              ),
              const SizedBox(height: 14),

              // 3. Crop Type & Variety
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _buildSelectField(
                      label: 'Crop Type *',
                      value: _cropTypeSelection,
                      options: _cropTypeOptions,
                      hint: 'Select crop',
                      errorText: _cropTypeError,
                      onChanged: (value) {
                        setState(() {
                          _cropTypeSelection = value;
                          _cropTypeController.text =
                              value == null || value == 'Other' ? '' : value;
                          _cropTypeError = null;
                          _varietySelection = null;
                          _varietyController.clear();
                          _varietyError = null;
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildSelectField(
                      label: 'Variety *',
                      value: _varietySelection,
                      options: [..._varietyOptions, 'Other'],
                      hint: 'Select variety',
                      errorText: _varietyError,
                      enabled: !_isSubmitting,
                      onChanged: (value) {
                        setState(() {
                          _varietySelection = value;
                          _varietyController.text =
                              value == null || value == 'Other' ? '' : value;
                          _varietyError = null;
                        });
                      },
                    ),
                  ),
                ],
              ),
              if (_cropTypeSelection == 'Other') ...[
                const SizedBox(height: 10),
                AppTextField(
                  fillColor: AppColors.surfaceAlt,
                  label: 'Custom Crop Type *',
                  controller: _cropTypeController,
                  hint: 'Enter crop type',
                  errorText: _cropTypeError,
                  enabled: !_isSubmitting,
                  onChanged: (_) => setState(() => _cropTypeError = null),
                ),
              ],
              if (_varietySelection == 'Other') ...[
                const SizedBox(height: 10),
                AppTextField(
                  fillColor: AppColors.surfaceAlt,
                  label: 'Custom Variety *',
                  controller: _varietyController,
                  hint: 'Enter seed variety',
                  errorText: _varietyError,
                  enabled: !_isSubmitting,
                ),
              ],
              const SizedBox(height: 14),

              // 4. Base Price & Stock Row
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: AppTextField(
                      fillColor: AppColors.surfaceAlt,
                      label: 'Base Price / kg (₹) *',
                      controller: _priceController,
                      hint: '65.50',
                      errorText: _priceError,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      enabled: !_isSubmitting,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppTextField(
                      fillColor: AppColors.surfaceAlt,
                      label: 'Stock (Quintals) *',
                      controller: _stockQtlController,
                      hint: '100.00',
                      errorText: _stockError,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      enabled: !_isSubmitting,
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 14),
                child: Text(
                  '1 Quintal = 100 kg. Global inventory pool across all fulfillment hubs.',
                  style: AppTypography.caption(color: AppColors.textFaint),
                ),
              ),

              // 5. Grade Pricing Section
              _buildGradePricingSection(),
              const SizedBox(height: 16),

              // 6. Max Order Quantity
              AppTextField(
                fillColor: AppColors.surfaceAlt,
                key: const ValueKey('seed-max-order-quantity'),
                label: 'Maximum Order Quantity (Kg)',
                controller: _maxOrderController,
                hint: 'Leave blank for unlimited',
                errorText: _maxOrderError,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                enabled: !_isSubmitting,
              ),
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 16),
                child: Text(
                  'Maximum kg a farmer can purchase in one order.',
                  style: AppTypography.caption(color: AppColors.textFaint),
                ),
              ),

              // 7. Multi-Warehouse Selection Checkboxes
              _buildWarehouseSection(),
              const SizedBox(height: 16),

              // 8. Description
              AppTextField(
                fillColor: AppColors.surfaceAlt,
                label: 'Description',
                controller: _descController,
                hint: 'High yield pest resistant variety details...',
                maxLines: 2,
                enabled: !_isSubmitting,
              ),
              const SizedBox(height: 14),

              if (_submitError != null) ...[
                Container(
                  key: const Key('seed_form_error_alert'),
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.badLight,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.bad.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        size: 18,
                        color: AppColors.bad,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _submitError!,
                          style: AppTypography.bodySmall(color: AppColors.bad),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // 9. Catalog Availability Toggle
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Catalog Availability',
                          style: AppTypography.bodyMedium(
                            color: AppColors.text,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          _isActive
                              ? 'Visible to farmers for purchase'
                              : 'Hidden from farmer catalog',
                          style: AppTypography.caption(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Switch(
                    value: _isActive,
                    activeThumbColor: AppColors.canopy,
                    onChanged: _isSubmitting
                        ? null
                        : (val) => setState(() => _isActive = val),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Submit Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _handleSubmit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.adminNavy,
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
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          isEditing ? 'Save Changes' : 'Add Seed to Catalog',
                          style: AppTypography.button(color: Colors.white),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImageSection() {
    final imageUrl = _imageUrl?.trim();
    final hasImage = imageUrl != null && imageUrl.isNotEmpty;
    final previewBytes =
        _localPreviewBytes ?? SeedImageMemoryCache.get(imageUrl);
    final hasPreview = hasImage || previewBytes != null;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  'Seed Product Image',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption(
                    color: AppColors.text,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (widget.onUploadImage != null) ...[
                const SizedBox(width: 10),
                ElevatedButton.icon(
                  onPressed: _isUploading || _isSubmitting
                      ? null
                      : _chooseImageSource,
                  icon: _isUploading
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(
                          hasImage
                              ? Icons.edit_outlined
                              : Icons.cloud_upload_outlined,
                          size: 16,
                        ),
                  label: Text(
                    _isUploading
                        ? 'Uploading...'
                        : hasImage
                        ? 'Replace Image'
                        : 'Upload Image',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.canopy,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (hasPreview) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: 100,
                width: double.infinity,
                child: Builder(
                  builder: (context) {
                    Widget buildUnavailable() => Container(
                      color: AppColors.line,
                      child: Center(
                        child: Text(
                          'Image Preview Unavailable',
                          style: AppTypography.caption(
                            color: AppColors.textFaint,
                          ),
                        ),
                      ),
                    );

                    final bytes =
                        previewBytes ?? SeedImageMemoryCache.get(imageUrl);
                    if (bytes != null) {
                      return Image.memory(
                        bytes,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => buildUnavailable(),
                      );
                    }
                    if (!SeedImageMemoryCache.shouldAttemptNetwork(imageUrl)) {
                      return buildUnavailable();
                    }
                    return Image.network(
                      imageUrl!,
                      fit: BoxFit.cover,
                      loadingBuilder: (context, child, progress) {
                        if (progress == null) return child;
                        return const Center(
                          child: SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.canopy,
                            ),
                          ),
                        );
                      },
                      errorBuilder: (context, error, stackTrace) {
                        SeedImageMemoryCache.markFailed(imageUrl);
                        return buildUnavailable();
                      },
                    );
                  },
                ),
              ),
            ),
          ],
          if (!hasPreview && widget.onUploadImage == null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'No image selected.',
                style: AppTypography.caption(color: AppColors.textMuted),
              ),
            ),
          if (_uploadError != null) ...[
            const SizedBox(height: 6),
            Text(
              _uploadError!,
              style: AppTypography.caption(color: AppColors.bad),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildGradePricingSection() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.military_tech_outlined,
                size: 16,
                color: AppColors.canopy,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Grade Pricing (₹/kg) — Optional',
                  style: AppTypography.bodySmall(
                    color: AppColors.text,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Configure tiered pricing for Grade A, B, and C grain quality tiers.',
            style: AppTypography.caption(color: AppColors.textFaint),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: AppTextField(
                  fillColor: AppColors.surfaceAlt,
                  label: 'Grade A',
                  controller: _priceGradeAController,
                  hint: '75.00',
                  errorText: _gradeAError,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  enabled: !_isSubmitting,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: AppTextField(
                  fillColor: AppColors.surfaceAlt,
                  label: 'Grade B',
                  controller: _priceGradeBController,
                  hint: '70.00',
                  errorText: _gradeBError,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  enabled: !_isSubmitting,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: AppTextField(
                  fillColor: AppColors.surfaceAlt,
                  label: 'Grade C',
                  controller: _priceGradeCController,
                  hint: '65.00',
                  errorText: _gradeCError,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  enabled: !_isSubmitting,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWarehouseSection() {
    final warehouses = widget.availableWarehouses;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.warehouse_outlined,
                size: 16,
                color: AppColors.canopy,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Fulfillment Warehouses (Multi-Select)',
                  style: AppTypography.bodySmall(
                    color: AppColors.text,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Check all regional warehouses where farmers can collect this seed product.',
            style: AppTypography.caption(color: AppColors.textFaint),
          ),
          const SizedBox(height: 10),

          if (warehouses.isEmpty) ...[
            Text(
              'No warehouses currently loaded from backend.',
              style: AppTypography.caption(
                color: AppColors.textFaint,
              ).copyWith(fontStyle: FontStyle.italic),
            ),
          ] else ...[
            TextField(
              controller: _warehouseSearchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search warehouses...',
                prefixIcon: const Icon(Icons.search_rounded, size: 18),
                suffixIcon: _warehouseSearchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () {
                          _warehouseSearchController.clear();
                          setState(() {});
                        },
                      )
                    : null,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.line),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.line),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Builder(
              builder: (context) {
                final query = _warehouseSearchController.text.trim().toLowerCase();
                final filtered = query.isEmpty
                    ? warehouses
                    : warehouses.where((w) {
                        final name = w.name.toLowerCase();
                        final loc = (w.location ?? '').toLowerCase();
                        return name.contains(query) || loc.contains(query);
                      }).toList();

                if (filtered.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      'No warehouses match "${_warehouseSearchController.text.trim()}".',
                      style: AppTypography.caption(color: AppColors.textFaint),
                    ),
                  );
                }

                const initialLimit = 5;
                final isSearching = query.isNotEmpty;
                final visible = (isSearching || _showAllWarehouses)
                    ? filtered
                    : filtered.take(initialLimit).toList();
                final hasMore = !isSearching && filtered.length > initialLimit;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ...visible.map((w) {
                      final isChecked = _selectedWarehouseIds.contains(w.id);
                      return InkWell(
                        onTap: _isSubmitting
                            ? null
                            : () => _toggleWarehouse(w, isChecked),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Checkbox(
                                value: isChecked,
                                activeColor: AppColors.canopy,
                                onChanged: _isSubmitting
                                    ? null
                                    : (_) => _toggleWarehouse(w, isChecked),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      w.name,
                                      style: AppTypography.bodySmall(
                                        color: AppColors.text,
                                        fontWeight: isChecked
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                      ),
                                    ),
                                    if (w.location != null &&
                                        w.location!.isNotEmpty)
                                      Text(
                                        w.location!,
                                        style: AppTypography.caption(
                                          color: AppColors.textFaint,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                    if (hasMore)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () => setState(
                            () => _showAllWarehouses = !_showAllWarehouses,
                          ),
                          icon: Icon(
                            _showAllWarehouses
                                ? Icons.expand_less_rounded
                                : Icons.expand_more_rounded,
                            size: 18,
                          ),
                          label: Text(
                            _showAllWarehouses
                                ? 'Show less'
                                : 'Show more (${filtered.length - initialLimit} more)',
                          ),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.canopyDeep,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
