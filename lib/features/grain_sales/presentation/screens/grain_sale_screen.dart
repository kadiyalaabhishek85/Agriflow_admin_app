import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../dashboard/shared/presentation/widgets/dashboard_state_views.dart';
import '../../domain/entities/grain_sale_item.dart';
import '../controllers/grain_sale_controller.dart';
import '../widgets/grain_sale_card.dart';
import '../widgets/grain_sale_detail_sheet.dart';
import '../widgets/log_received_crop_sheet.dart';
import '../widgets/update_yield_sheet.dart';

/// Screen displaying Grain Sales & Crop Procurement for Admin and Manager roles.
class GrainSaleScreen extends StatefulWidget {
  final GrainSaleController controller;
  final VoidCallback onBack;
  final bool isManagerRole;

  const GrainSaleScreen({
    super.key,
    required this.controller,
    required this.onBack,
    this.isManagerRole = false,
  });

  @override
  State<GrainSaleScreen> createState() => _GrainSaleScreenState();
}

class _GrainSaleScreenState extends State<GrainSaleScreen> {
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();
  Timer? _searchDebounce;
  bool _showMoreFilters = false;

  @override
  void initState() {
    super.initState();
    _showMoreFilters = const {
      'rejected',
      'paid',
    }.contains(widget.controller.currentFilter);
    _scrollController.addListener(_onScroll);
    widget.controller.loadFarmers();
    if (widget.controller.sales.isEmpty && !widget.controller.isLoading) {
      widget.controller.loadSales();
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String val) {
    setState(() {});
    widget.controller.previewSearch(val);
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) {
        widget.controller.setSearchQuery(val);
      }
    });
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      widget.controller.loadMoreSales();
    }
  }

  void _openDetailSheet(BuildContext context, dynamic item) {
    final saleItem = item is GrainSaleItem ? item : null;
    if (saleItem == null) return;

    GrainSaleDetailSheet.show(
      context: context,
      item: saleItem,
      isSubmitting: widget.controller.isSubmitting,
      errorMessage: () => widget.controller.errorMessage,
      onReview: () async {
        final success = await widget.controller.reviewGrainSale(
          saleId: saleItem.id,
          approve: true,
        );
        if (!context.mounted) return;
        if (success) {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              backgroundColor: AppColors.canopyDeep,
              content: Text('Grain sale reviewed and approved successfully!'),
            ),
          );
        }
      },
      onReject: () async {
        final success = await widget.controller.reviewGrainSale(
          saleId: saleItem.id,
          approve: false,
          rejectionReason: 'Rejected during manager inspection',
        );
        if (!context.mounted) return;
        if (success) {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              backgroundColor: AppColors.alert,
              content: Text('Grain procurement rejected.'),
            ),
          );
        }
      },
      onPay: () async {
        final success = await widget.controller.payGrainSale(saleItem.id);
        if (!context.mounted) return;
        if (success) {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              backgroundColor: AppColors.canopyDeep,
              content: Text('Payment approved and marked as paid!'),
            ),
          );
        }
      },
      onUpdateYield: () async {
        final updated = await UpdateYieldSheet.show(
          context: context,
          goodMaterialKg: saleItem.goodMaterialKg,
          wastageKg: saleItem.wastageKg,
          isSubmitting: widget.controller.isSubmitting,
          errorMessage: () => widget.controller.errorMessage,
          onSubmit: ({required goodMaterialKg, required wastageKg}) {
            return widget.controller.updateGrainYield(
              saleId: saleItem.id,
              goodMaterialKg: goodMaterialKg,
              wastageKg: wastageKg,
            );
          },
        );
        if (updated == true && context.mounted) {
          // Yield sheet already popped itself; close the stale detail sheet
          // so the refreshed list values are shown on reopen.
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              backgroundColor: AppColors.canopyDeep,
              content: Text('Yield quantities updated.'),
            ),
          );
        }
      },
    );
  }

  void _openLogCropSheet(BuildContext context) {
    LogReceivedCropSheet.show(
      context: context,
      farmers: widget.controller.farmers,
      isSubmitting: widget.controller.isSubmitting,
      errorMessage: () => widget.controller.errorMessage,
      onSubmit:
          ({
            required farmerId,
            required grainType,
            required grade,
            required rawMaterialKg,
            required goodMaterialKg,
            required wastageKg,
          }) async {
            final ok = await widget.controller.procureCrop(
              farmerId: farmerId,
              grainType: grainType,
              grade: grade,
              rawMaterialKg: rawMaterialKg,
              goodMaterialKg: goodMaterialKg,
              wastageKg: wastageKg,
            );
            if (ok && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  backgroundColor: AppColors.canopyDeep,
                  content: Text('Crop procurement logged successfully!'),
                ),
              );
            }
            return ok;
          },
    );
  }

  Widget _buildFilterChip(String baseLabel, String filterKey) {
    final isActive = widget.controller.currentFilter == filterKey;
    final count = widget.controller.countForFilter(filterKey);
    final label = count != null ? '$baseLabel ($count)' : baseLabel;

    return GestureDetector(
      key: Key('grain_chip_$filterKey'),
      onTap: () {
        if (filterKey == 'rejected' || filterKey == 'paid') {
          setState(() => _showMoreFilters = true);
        }
        widget.controller.setFilter(filterKey);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isActive ? AppColors.adminNavyDeep : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive ? AppColors.adminNavyDeep : AppColors.line,
          ),
          boxShadow: isActive ? AppColors.shadowSm : null,
        ),
        child: Text(
          label,
          style:
              AppTypography.caption(
                color: isActive ? Colors.white : AppColors.textMuted,
              ).copyWith(
                fontSize: 11.5,
                fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
              ),
        ),
      ),
    );
  }

  Widget _buildMoreFiltersButton() {
    final expanded = _showMoreFilters;
    return GestureDetector(
      key: const Key('grain_show_more_filters'),
      onTap: () => setState(() => _showMoreFilters = !expanded),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              expanded ? 'Show less' : 'Show more',
              style: AppTypography.caption(
                color: AppColors.textMuted,
              ).copyWith(fontSize: 11.5, fontWeight: FontWeight.w600),
            ),
            const SizedBox(width: 3),
            Icon(
              expanded ? Icons.expand_less_rounded : Icons.expand_more_rounded,
              size: 16,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadedSummary(List<GrainSaleItem> sales) {
    double sum(String Function(GrainSaleItem) valueOf) => sales.fold<double>(
      0.0,
      (total, sale) => total + (double.tryParse(valueOf(sale)) ?? 0),
    );

    final rawKg = sum((sale) => sale.rawMaterialKg);
    final goodKg = sum((sale) => sale.goodMaterialKg);
    final wastageKg = sum((sale) => sale.wastageKg);
    final amount = sum((sale) => sale.totalAmount);

    Widget metric(String label, String value) {
      return Container(
        constraints: const BoxConstraints(minWidth: 112),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: AppTypography.caption(color: AppColors.textMuted),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: AppTypography.bodySmall(
                color: AppColors.text,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      key: const Key('grain_sale_summary'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Loaded summary',
            style: AppTypography.bodySmall(
              color: AppColors.text,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            '${sales.length} ${sales.length == 1 ? 'record' : 'records'} currently loaded',
            style: AppTypography.caption(color: AppColors.textMuted),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              metric('Raw crop', '${rawKg.toStringAsFixed(2)} kg'),
              metric('Good grain', '${goodKg.toStringAsFixed(2)} kg'),
              metric('Wastage', '${wastageKg.toStringAsFixed(2)} kg'),
              metric('Recorded value', '₹${amount.toStringAsFixed(2)}'),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceAlt,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: widget.controller,
          builder: (context, _) {
            final controller = widget.controller;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  color: AppColors.surface,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          IconButton(
                            onPressed: widget.onBack,
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              color: AppColors.text,
                            ),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (!widget.isManagerRole) ...[
                                  Text(
                                    'PROCUREMENT DESK',
                                    style: AppTypography.eyebrow(
                                      color: AppColors.canopyDeep,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                ],
                                Text(
                                  widget.isManagerRole
                                      ? 'Crop Procurement'
                                      : 'Grain Sales',
                                  style: AppTypography.titleLarge(
                                    color: AppColors.text,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          ElevatedButton.icon(
                            onPressed: () => _openLogCropSheet(context),
                            icon: const Icon(Icons.add_rounded, size: 16),
                            label: const Text('Log Crop'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.canopyDeep,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              elevation: 0,
                            ),
                          ),
                        ],
                      ),
                      if (widget.isManagerRole) ...[
                        const SizedBox(height: 2),
                        Padding(
                          padding: const EdgeInsets.only(left: 52),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Log and manage crops received from farmers',
                              style: AppTypography.bodySmall(
                                color: AppColors.textMuted,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),

                      // Live Search Bar
                      TextField(
                        controller: _searchController,
                        textInputAction: TextInputAction.search,
                        onChanged: _onSearchChanged,
                        onSubmitted: (val) {
                          _searchDebounce?.cancel();
                          controller.setSearchQuery(val);
                        },
                        decoration: InputDecoration(
                          hintText: 'Search farmer or grain type...',
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            color: AppColors.textMuted,
                            size: 20,
                          ),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(
                                    Icons.clear_rounded,
                                    size: 18,
                                  ),
                                  onPressed: () {
                                    _searchDebounce?.cancel();
                                    _searchController.clear();
                                    setState(() {});
                                    controller.setSearchQuery('');
                                  },
                                )
                              : null,
                          filled: true,
                          fillColor: AppColors.surfaceAlt,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                              AppColors.radiusMd,
                            ),
                            borderSide: const BorderSide(color: AppColors.line),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                              AppColors.radiusMd,
                            ),
                            borderSide: const BorderSide(color: AppColors.line),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Keep the common filters readable and tuck less-used
                      // statuses behind an explicit expansion control.
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _buildFilterChip('All', 'all'),
                          _buildFilterChip('Pending', 'pending'),
                          _buildFilterChip('Received', 'received'),
                          _buildFilterChip('Approved', 'approved'),
                          if (_showMoreFilters) ...[
                            _buildFilterChip('Rejected', 'rejected'),
                            _buildFilterChip('Paid', 'paid'),
                          ],
                          _buildMoreFiltersButton(),
                        ],
                      ),
                    ],
                  ),
                ),

                // Main Content Body: Loading, Error, Empty, or Populated List
                Expanded(
                  child: Builder(
                    builder: (context) {
                      if (controller.isLoading) {
                        return const DashboardLoadingView();
                      }

                      if (controller.errorMessage != null &&
                          controller.sales.isEmpty) {
                        return DashboardErrorView(
                          message: controller.errorMessage!,
                          onRetry: () => controller.loadSales(),
                        );
                      }

                      if (controller.sales.isEmpty) {
                        return DashboardEmptyView(
                          title: 'No Grain Sales Found',
                          message:
                              'No procurement records match the current filter or search.',
                          onRefresh: () => controller.refreshSales(),
                        );
                      }

                      return RefreshIndicator(
                        onRefresh: () => controller.refreshSales(),
                        color: AppColors.canopyDeep,
                        child: ListView.separated(
                          controller: _scrollController,
                          padding: const EdgeInsets.all(16),
                          itemCount:
                              controller.sales.length +
                              (controller.isLoadingMore ? 1 : 0) +
                              1,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final sales = controller.sales;
                            if (index == sales.length &&
                                controller.isLoadingMore) {
                              return const Center(
                                child: Padding(
                                  padding: EdgeInsets.symmetric(vertical: 16),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              );
                            }

                            if (index >= sales.length) {
                              return _buildLoadedSummary(sales);
                            }

                            final item = sales[index];
                            return GrainSaleCard(
                              item: item,
                              onTap: () => _openDetailSheet(context, item),
                            );
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
