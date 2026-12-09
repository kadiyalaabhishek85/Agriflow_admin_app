import 'dart:async';
import 'package:flutter/material.dart';
import 'package:agriflow_admin/core/constants/app_colors.dart';
import 'package:agriflow_admin/core/constants/app_typography.dart';
import 'package:agriflow_admin/core/localization/locale_controller.dart';
import 'package:agriflow_admin/features/dashboard/shared/presentation/widgets/dashboard_state_views.dart';
import 'package:agriflow_admin/features/seed_purchase/domain/entities/seed_purchase_item.dart';
import 'package:agriflow_admin/features/seed_purchase/presentation/controllers/seed_purchase_controller.dart';
import 'package:agriflow_admin/features/seed_purchase/presentation/widgets/seed_purchase_card.dart';
import 'package:agriflow_admin/features/seed_purchase/presentation/widgets/seed_purchase_detail_sheet.dart';

class SeedPurchaseScreen extends StatefulWidget {
  final SeedPurchaseController controller;
  final VoidCallback onBack;
  final String? initialPurchaseId;
  final int purchaseTapNonce;

  const SeedPurchaseScreen({
    super.key,
    required this.controller,
    required this.onBack,
    this.initialPurchaseId,
    this.purchaseTapNonce = 0,
  });

  @override
  State<SeedPurchaseScreen> createState() => _SeedPurchaseScreenState();
}

class _SeedPurchaseScreenState extends State<SeedPurchaseScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;
  int _handledPurchaseNonce = 0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.initialPurchaseId != null &&
          widget.initialPurchaseId!.trim().isNotEmpty &&
          widget.purchaseTapNonce != _handledPurchaseNonce) {
        _openPurchaseById(widget.initialPurchaseId!, widget.purchaseTapNonce);
      } else if (widget.controller.status == SeedPurchaseViewStatus.initial) {
        widget.controller.loadPurchases();
      }
    });
  }

  @override
  void didUpdateWidget(covariant SeedPurchaseScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialPurchaseId != null &&
        widget.initialPurchaseId!.trim().isNotEmpty &&
        widget.purchaseTapNonce != _handledPurchaseNonce) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _openPurchaseById(widget.initialPurchaseId!, widget.purchaseTapNonce);
        }
      });
    }
  }

  Future<void> _openPurchaseById(String purchaseId, int nonce) async {
    _handledPurchaseNonce = nonce;
    final found = await widget.controller.loadPurchaseById(purchaseId);
    if (!mounted) return;
    if (found != null) {
      _openDetail(found);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Stock purchase not found or unavailable.'),
          backgroundColor: AppColors.bad,
        ),
      );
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
        widget.controller.setSearch(val);
      }
    });
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      widget.controller.loadMorePurchases();
    }
  }

  Future<void> _confirmAndReject(SeedPurchaseItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reject Seed Purchase?'),
        content: Text(
          'Are you sure you want to reject the purchase request for ${item.displayName} (${item.displaySeed})?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.bad,
              foregroundColor: Colors.white,
            ),
            child: const Text('Confirm Reject'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final success = await widget.controller.updateStatus(
        purchaseId: item.id,
        newStatus: 'failed',
      );
      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Purchase request ${item.invoiceNumber ?? item.id.substring(0, 6)} marked rejected',
              ),
              backgroundColor: AppColors.bad,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                widget.controller.errorMessage ?? 'Rejection failed',
              ),
              backgroundColor: AppColors.bad,
            ),
          );
        }
      }
    }
  }

  Future<void> _approvePurchase(SeedPurchaseItem item) async {
    final success = await widget.controller.updateStatus(
      purchaseId: item.id,
      newStatus: 'paid',
    );
    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Purchase request ${item.invoiceNumber ?? item.id.substring(0, 6)} approved & marked paid!',
            ),
            backgroundColor: AppColors.canopy,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.controller.errorMessage ?? 'Approval failed'),
            backgroundColor: AppColors.bad,
          ),
        );
      }
    }
  }

  void _openDetail(SeedPurchaseItem item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SeedPurchaseDetailSheet(
        item: item,
        isActionInFlight: widget.controller.actionInFlightId == item.id,
        onApprove: () {
          Navigator.of(ctx).pop();
          _approvePurchase(item);
        },
        onReject: () {
          Navigator.of(ctx).pop();
          _confirmAndReject(item);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Header matching HTML #screen-seed-purchase
                _buildHeader(),
                const SizedBox(height: 12),

                // Search Bar
                _buildSearchBar(),
                const SizedBox(height: 12),

                // Filter Chip Row matching HTML #sp-chip-row
                _buildFilterChips(),
                const SizedBox(height: 12),

                // Main Content
                Expanded(child: _buildBody()),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader() {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 20,
              color: AppColors.text,
            ),
            onPressed: widget.onBack,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.manageRequests,
                  style: AppTypography.eyebrow(color: AppColors.adminNavy),
                ),
                Text(
                  l10n.seedPurchaseRequestsTitle,
                  style: AppTypography.titleLarge(
                    color: AppColors.text,
                  ).copyWith(fontWeight: FontWeight.w700, fontSize: 20),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: TextField(
        controller: _searchController,
        textInputAction: TextInputAction.search,
        onChanged: _onSearchChanged,
        onSubmitted: (val) {
          _searchDebounce?.cancel();
          widget.controller.setSearch(val);
        },
        decoration: InputDecoration(
          hintText: context.l10n.seedPurchaseSearchHint,
          hintStyle: AppTypography.bodySmall(color: AppColors.textMuted),
          prefixIcon: const Icon(
            Icons.search_rounded,
            size: 20,
            color: AppColors.textMuted,
          ),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(
                    Icons.clear_rounded,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                  onPressed: () {
                    _searchDebounce?.cancel();
                    _searchController.clear();
                    setState(() {});
                    widget.controller.setSearch('');
                  },
                )
              : null,
          filled: true,
          fillColor: AppColors.surfaceAlt,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppColors.radiusMd),
            borderSide: const BorderSide(color: AppColors.line),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppColors.radiusMd),
            borderSide: const BorderSide(color: AppColors.line),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppColors.radiusMd),
            borderSide: const BorderSide(color: AppColors.canopy, width: 1.5),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChips() {
    final l10n = context.l10n;
    final filters = [
      ('all', l10n.statusAll),
      ('pending', l10n.statusPending),
      ('paid', l10n.statusPaid),
      ('failed', l10n.statusFailed),
    ];

    final active = widget.controller.activeFilter;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Align(
        alignment: Alignment.centerLeft,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: filters.asMap().entries.map((entry) {
              final f = entry.value;
              final isLast = entry.key == filters.length - 1;
              final isSelected = active == f.$1;
              final totalCount = widget.controller.countForFilter(f.$1);

              return Padding(
                padding: EdgeInsets.only(right: isLast ? 0 : 6),
                child: FilterChip(
                  label: Text(
                    totalCount != null ? '${f.$2} ($totalCount)' : f.$2,
                    style: TextStyle(
                      color: isSelected ? Colors.white : AppColors.text,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                  selected: isSelected,
                  onSelected: (_) => widget.controller.setFilter(f.$1),
                  backgroundColor: AppColors.surface,
                  selectedColor: AppColors.adminNavyDeep,
                  side: BorderSide(
                    color: isSelected
                        ? AppColors.adminNavyDeep
                        : AppColors.line,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(100),
                  ),
                  showCheckmark: false,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                  visualDensity: VisualDensity.compact,
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (widget.controller.isLoading ||
        widget.controller.status == SeedPurchaseViewStatus.initial) {
      return const DashboardLoadingView();
    }

    if (widget.controller.isError) {
      return DashboardErrorView(
        message:
            widget.controller.errorMessage ??
            context.l10n.failedToLoadSeedPurchases,
        onRetry: widget.controller.loadPurchases,
      );
    }

    final items = widget.controller.purchases;

    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.inventory_2_outlined,
                size: 48,
                color: AppColors.textMuted.withValues(alpha: 0.5),
              ),
              const SizedBox(height: 12),
              Text(
                context.l10n.noSeedPurchasesFound,
                style: AppTypography.titleSmall(color: AppColors.text),
              ),
              const SizedBox(height: 4),
              Text(
                context.l10n.noRequestsMatchFilter,
                style: AppTypography.bodySmall(color: AppColors.textMuted),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: widget.controller.refreshPurchases,
      color: AppColors.canopy,
      child: ListView.separated(
        key: const PageStorageKey<String>('seed_purchase_list_scroll'),
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        itemCount: items.length + (widget.controller.isLoadingMore ? 1 : 0),
        separatorBuilder: (context, index) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index == items.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.canopy,
                  ),
                ),
              ),
            );
          }

          final item = items[index];
          final isInFlight = widget.controller.actionInFlightId == item.id;

          return SeedPurchaseCard(
            item: item,
            isActionInFlight: isInFlight,
            onTap: () => _openDetail(item),
            onApprove: () => _approvePurchase(item),
            onReject: () => _confirmAndReject(item),
          );
        },
      ),
    );
  }
}
