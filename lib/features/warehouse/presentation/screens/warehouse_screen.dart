import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/squircle_icon_button.dart';
import '../../domain/entities/warehouse_item.dart';
import '../controllers/warehouse_controller.dart';
import '../widgets/add_edit_warehouse_sheet.dart';
import '../widgets/warehouse_card.dart';
import '../widgets/warehouse_detail_sheet.dart';

/// Screen presenting the Warehouse Management module for Admin and Manager roles.
class WarehouseScreen extends StatefulWidget {
  final WarehouseController controller;
  final bool isAdmin;
  final VoidCallback? onBack;

  const WarehouseScreen({
    super.key,
    required this.controller,
    this.isAdmin = false,
    this.onBack,
  });

  @override
  State<WarehouseScreen> createState() => _WarehouseScreenState();
}

class _WarehouseScreenState extends State<WarehouseScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.controller.allWarehouses.isEmpty &&
        !widget.controller.isLoading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.controller.loadWarehouses();
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openAddWarehouseSheet() {
    widget.controller.clearError();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AddEditWarehouseSheet(
        errorMessage: () => widget.controller.errorMessage,
        onSave:
            ({
              required name,
              required address,
              required totalCapacityKg,
              location,
              contactNumber,
              managerId,
              isActive,
            }) async {
              final ok = await widget.controller.createWarehouse(
                name: name,
                address: address,
                totalCapacityKg: totalCapacityKg,
                location: location,
                contactNumber: contactNumber,
                managerId: managerId,
              );
              if (ok && mounted) {
                AppToast.show(
                  context,
                  widget.controller.successMessage ??
                      'Warehouse created successfully.',
                );
              }
              return ok;
            },
      ),
    ).whenComplete(() {
      if (mounted && widget.controller.allWarehouses.isNotEmpty) {
        widget.controller.clearError();
      }
    });
  }

  void _openEditWarehouseSheet(WarehouseItem warehouse) {
    widget.controller.clearError();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AddEditWarehouseSheet(
        warehouse: warehouse,
        errorMessage: () => widget.controller.errorMessage,
        onSave:
            ({
              required name,
              required address,
              required totalCapacityKg,
              location,
              contactNumber,
              managerId,
              isActive,
            }) async {
              final ok = await widget.controller.updateWarehouse(
                warehouseId: warehouse.id,
                name: name,
                address: address,
                totalCapacityKg: totalCapacityKg,
                location: location,
                contactNumber: contactNumber,
                managerId: managerId,
                isActive: isActive,
              );
              if (ok && mounted) {
                AppToast.show(
                  context,
                  widget.controller.successMessage ??
                      'Warehouse updated successfully.',
                );
              }
              return ok;
            },
      ),
    ).whenComplete(() {
      if (mounted && widget.controller.allWarehouses.isNotEmpty) {
        widget.controller.clearError();
      }
    });
  }

  Future<void> _confirmDeleteWarehouse(WarehouseItem warehouse) async {
    final reasonController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Warehouse?'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Are you sure you want to delete "${warehouse.name}"? This will remove all associated slots and inventory mappings.',
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('warehouse_delete_reason_field'),
                controller: reasonController,
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: 'Reason for deletion *',
                  hintText: 'e.g., Facility closed, merged into another hub',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'A deletion reason is required';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.alert,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.of(ctx).pop(true);
              }
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    final reason = reasonController.text.trim();
    reasonController.dispose();
    if (confirmed == true && reason.isNotEmpty) {
      final ok = await widget.controller.deleteWarehouse(
        warehouse.id,
        reason: reason,
      );
      if (ok && mounted) {
        AppToast.show(
          context,
          widget.controller.successMessage ?? 'Warehouse deleted.',
        );
      } else if (mounted && widget.controller.errorMessage != null) {
        AppToast.show(context, widget.controller.errorMessage!, isError: true);
      }
    }
  }

  void _openDetailSheet(WarehouseItem warehouse) {
    widget.controller.selectWarehouse(warehouse);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => WarehouseDetailSheet(controller: widget.controller),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final warehouses = widget.controller.filteredWarehouses;

        return Scaffold(
          backgroundColor: AppColors.background,
          floatingActionButton: widget.isAdmin
              ? FloatingActionButton.extended(
                  backgroundColor: AppColors.adminNavy,
                  icon: const Icon(Icons.add_rounded, color: Colors.white),
                  label: const Text(
                    'Add Warehouse',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onPressed: _openAddWarehouseSheet,
                )
              : null,
          body: SafeArea(
            child: RefreshIndicator(
              color: AppColors.canopy,
              onRefresh: () => widget.controller.loadWarehouses(refresh: true),
              child: CustomScrollView(
                key: const PageStorageKey<String>('warehouse_scroll'),
                slivers: [
                  // App Bar / Top Navigation Bar
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                      child: Row(
                        children: [
                          SquircleIconButton.back(onTap: widget.onBack),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  context.l10n.storageLocations,
                                  style: AppTypography.eyebrow(
                                    color: AppColors.adminNavy,
                                  ),
                                ),
                                Text(
                                  context.l10n.warehousesTitle,
                                  style:
                                      AppTypography.displayMedium(
                                        color: AppColors.text,
                                      ).copyWith(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          if (widget.isAdmin) ...[
                            SquircleIconButton(
                              icon: const Icon(
                                Icons.add_rounded,
                                size: 20,
                                color: Colors.white,
                              ),
                              backgroundColor: AppColors.adminNavy,
                              onTap: _openAddWarehouseSheet,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  // Search Bar
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(
                            AppColors.radiusSm,
                          ),
                          border: Border.all(color: AppColors.line),
                          boxShadow: AppColors.shadowSm,
                        ),
                        child: TextField(
                          controller: _searchController,
                          onChanged: widget.controller.setSearchQuery,
                          decoration: InputDecoration(
                            hintText: context.l10n.warehouseSearchHint,
                            hintStyle: AppTypography.bodySmall(
                              color: AppColors.textFaint,
                            ),
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              color: AppColors.textMuted,
                            ),
                            suffixIcon: _searchController.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(
                                      Icons.clear_rounded,
                                      size: 18,
                                    ),
                                    onPressed: () {
                                      _searchController.clear();
                                      widget.controller.setSearchQuery('');
                                    },
                                  )
                                : null,
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Metrics Summary Banner
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final cardWidth = (constraints.maxWidth - 10) / 2;
                          return Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              SizedBox(
                                width: cardWidth,
                                child: _buildMetricCard(
                                  context.l10n.facilities,
                                  '${widget.controller.totalWarehousesCount}',
                                  AppColors.text,
                                  Icons.warehouse_outlined,
                                ),
                              ),
                              SizedBox(
                                width: cardWidth,
                                child: _buildMetricCard(
                                  context.l10n.totalCapacity,
                                  '${widget.controller.totalCapacityQtl.toStringAsFixed(1)} Qtl',
                                  AppColors.canopyDeep,
                                  Icons.inventory_2_outlined,
                                ),
                              ),
                              SizedBox(
                                width: cardWidth,
                                child: _buildMetricCard(
                                  context.l10n.currentLoad,
                                  '${widget.controller.totalLoadQtl.toStringAsFixed(1)} Qtl',
                                  AppColors.amber,
                                  Icons.local_shipping_outlined,
                                ),
                              ),
                              SizedBox(
                                width: cardWidth,
                                child: _buildMetricCard(
                                  context.l10n.avgOccupancy,
                                  '${widget.controller.averageOccupancyPercent.toStringAsFixed(1)}%',
                                  widget.controller.averageOccupancyPercent >
                                          80.0
                                      ? AppColors.alert
                                      : AppColors.forest,
                                  Icons.donut_large_rounded,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),

                  // Keep common filters on one line and move the rest to More.
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: _buildWarehouseFilters(),
                    ),
                  ),

                  // Error Banner
                  if (widget.controller.errorMessage != null &&
                      !widget.controller.isLoading) ...[
                    SliverToBoxAdapter(
                      child: Container(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.badBg,
                          borderRadius: BorderRadius.circular(
                            AppColors.radiusSm,
                          ),
                          border: Border.all(
                            color: AppColors.bad.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.error_outline,
                              color: AppColors.bad,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                widget.controller.errorMessage!,
                                style: AppTypography.caption(
                                  color: AppColors.bad,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.refresh,
                                color: AppColors.bad,
                                size: 18,
                              ),
                              onPressed: () =>
                                  widget.controller.loadWarehouses(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],

                  // Loading Indicator
                  if (widget.controller.isLoading) ...[
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppColors.canopy,
                        ),
                      ),
                    ),
                  ] else if (warehouses.isEmpty) ...[
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF4F2F7),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: const Icon(
                                  Icons.warehouse_outlined,
                                  size: 32,
                                  color: Color(0xFF6B4C9A),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                context.l10n.noWarehousesFound,
                                style: AppTypography.titleMedium(
                                  color: AppColors.text,
                                ).copyWith(fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _searchController.text.isNotEmpty
                                    ? context.l10n.noWarehousesMatch(
                                        _searchController.text,
                                      )
                                    : context.l10n.noWarehousesRegistered,
                                textAlign: TextAlign.center,
                                style: AppTypography.bodySmall(
                                  color: AppColors.textMuted,
                                ),
                              ),
                              if (widget.isAdmin) ...[
                                const SizedBox(height: 18),
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.adminNavy,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                      vertical: 12,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                        AppColors.radiusSm,
                                      ),
                                    ),
                                  ),
                                  icon: const Icon(Icons.add, size: 18),
                                  label: Text(context.l10n.addWarehouse),
                                  onPressed: _openAddWarehouseSheet,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ] else ...[
                    // Warehouses List
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate((context, index) {
                          final warehouse = warehouses[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: WarehouseCard(
                              warehouse: warehouse,
                              isAdmin: widget.isAdmin,
                              onTap: () => _openDetailSheet(warehouse),
                              onEdit: () => _openEditWarehouseSheet(warehouse),
                              onDelete: () =>
                                  _confirmDeleteWarehouse(warehouse),
                            ),
                          );
                        }, childCount: warehouses.length),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMetricCard(
    String label,
    String value,
    Color color,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppColors.radiusMd),
        border: Border.all(color: AppColors.line),
        boxShadow: AppColors.shadowSm,
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption(
                    color: AppColors.textMuted,
                  ).copyWith(fontSize: 10),
                ),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    maxLines: 1,
                    style: AppTypography.titleSmall(
                      color: color,
                    ).copyWith(fontWeight: FontWeight.w800, fontSize: 14),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWarehouseFilters() {
    final l10n = context.l10n;
    final filters = [
      ('all', '${l10n.allLocations} (${widget.controller.totalWarehousesCount})'),
      ('active', '${l10n.statusActive} (${widget.controller.activeWarehousesCount})'),
      ('inactive', '${l10n.statusInactive} (${widget.controller.inactiveWarehousesCount})'),
      ('near_full', '${l10n.nearOverFull} (${widget.controller.nearFullCount})'),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final visibleFilterCount = constraints.maxWidth >= 420 ? 2 : 1;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _buildFilterChip(
                filters[0].$1,
                '${l10n.statusAll} (${widget.controller.totalWarehousesCount})',
              ),
              if (visibleFilterCount > 1) ...[
                const SizedBox(width: 4),
                _buildFilterChip(filters[1].$1, filters[1].$2),
              ],
              const SizedBox(width: 4),
              OutlinedButton.icon(
                key: const ValueKey('warehouse-filter-more'),
                onPressed: () => _showAllWarehouseFilters(filters),
                icon: const Icon(Icons.tune_rounded, size: 16),
                label: Text(l10n.moreLabel),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.text,
                  side: const BorderSide(color: AppColors.line),
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showAllWarehouseFilters(List<(String, String)> filters) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.55,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                  child: Text(
                    'Filter warehouses',
                    style: AppTypography.titleMedium(color: AppColors.text),
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.separated(
                    itemCount: filters.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final filter = filters[index];
                      final selected =
                          widget.controller.currentFilter == filter.$1;
                      return ListTile(
                        key: ValueKey('warehouse-filter-option-${filter.$1}'),
                        title: Text(filter.$2),
                        trailing: selected
                            ? const Icon(
                                Icons.check_rounded,
                                color: AppColors.canopy,
                              )
                            : null,
                        onTap: () {
                          widget.controller.setFilter(filter.$1);
                          Navigator.of(context).pop();
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFilterChip(String key, String label) {
    final isSelected = widget.controller.currentFilter == key;

    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => widget.controller.setFilter(key),
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.adminNavyDeep,
      checkmarkColor: Colors.white,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : AppColors.textMuted,
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
        fontSize: 12,
      ),
      showCheckmark: true,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
      labelPadding: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isSelected ? AppColors.adminNavyDeep : AppColors.line,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
    );
  }
}
