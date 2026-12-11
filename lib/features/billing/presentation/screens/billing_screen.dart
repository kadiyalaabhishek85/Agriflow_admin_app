import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/widgets/app_date_picker.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/billing_transaction_item.dart';
import '../controllers/billing_controller.dart';
import '../widgets/billing_card.dart';
import '../widgets/billing_metrics_grid.dart';
import '../widgets/billing_receipt_sheet.dart';
import '../widgets/log_transaction_sheet.dart';

typedef _SettleTransactionCallback =
    Future<bool> Function({
      required String paymentMethod,
      String? upiId,
      String? referenceNumber,
      String? description,
      List<int>? paymentProofBytes,
      String? paymentProofFileName,
      String? paymentProofContentType,
    });

/// Main screen for Billing & Invoices (Payments Desk).
class BillingScreen extends StatefulWidget {
  final BillingController controller;
  final VoidCallback onBack;
  final bool isManagerRole;
  final bool isCreditLedger;

  const BillingScreen({
    super.key,
    required this.controller,
    required this.onBack,
    this.isManagerRole = false,
    this.isCreditLedger = false,
  });

  @override
  State<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends State<BillingScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    widget.controller.addListener(_onControllerUpdate);

    // Initial load
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.controller.loadFarmers();
      widget.controller.loadTransactions();
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    widget.controller.removeListener(_onControllerUpdate);
    super.dispose();
  }

  void _onSearchChanged(String val) {
    setState(() {});
  }

  void _onControllerUpdate() {
    if (mounted) setState(() {});
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      widget.controller.loadMoreTransactions();
    }
  }

  Future<void> _showSettleDialog(BillingTransactionItem item) async {
    final settled = await showDialog<bool>(
      context: context,
      builder: (ctx) => _SettlePaymentDialog(
        item: item,
        errorMessage: () => widget.controller.errorMessage,
        onSubmit:
            ({
              required paymentMethod,
              upiId,
              referenceNumber,
              description,
              paymentProofBytes,
              paymentProofFileName,
              paymentProofContentType,
            }) {
              return widget.controller.payTransaction(
                item.id,
                paymentMethod: paymentMethod,
                upiId: upiId,
                referenceNumber: referenceNumber,
                description: description,
                paymentProofBytes: paymentProofBytes,
                paymentProofFileName: paymentProofFileName,
                paymentProofContentType: paymentProofContentType,
              );
            },
      ),
    );
    if (settled == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(
                Icons.check_circle_rounded,
                color: Colors.white,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                'Transaction marked as paid successfully',
                style: GoogleFonts.manrope(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          backgroundColor: AppColors.good,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showReceipt(BillingTransactionItem item) {
    BillingReceiptSheet.show(
      context,
      item: item,
      onPay: item.isPending ? () => _showSettleDialog(item) : null,
    );
  }

  void _showMoreStatusSheet(BuildContext context, BillingController controller) {
    const options = <({String key, String label})>[
      (key: 'all', label: 'All'),
      (key: 'completed', label: 'Completed (Paid)'),
      (key: 'pending', label: 'Pending'),
      (key: 'failed', label: 'Failed'),
    ];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Filter transactions',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 8),
                ...options.map((opt) {
                  final selected = controller.statusFilter == opt.key;
                  return ListTile(
                    key: ValueKey('billing-filter-option-${opt.key}'),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                    title: Text(
                      opt.label,
                      style: GoogleFonts.manrope(
                        fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                        color: selected ? AppColors.adminNavyDeep : AppColors.text,
                      ),
                    ),
                    trailing: selected
                        ? const Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.adminNavyDeep,
                            size: 20,
                          )
                        : null,
                    onTap: () {
                      Navigator.of(sheetCtx).pop();
                      controller.setStatusFilter(opt.key);
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showAddBillSheet() async {
    if (widget.controller.farmers.isEmpty) {
      await widget.controller.loadFarmers();
      if (!mounted) return;
    }

    final created = await LogTransactionSheet.show(
      context,
      farmers: widget.controller.farmers,
      onSubmit:
          ({
            required farmerId,
            required amount,
            required direction,
            required referenceType,
            description,
          }) async {
            final success = await widget.controller.createTransaction(
              farmerId: farmerId,
              amount: amount,
              direction: direction,
              referenceType: referenceType,
              description: description,
            );
            if (success) return null;
            return widget.controller.errorMessage ??
                'Failed to record transaction';
          },
      fixedDirection: widget.isCreditLedger ? 'credit' : null,
    );

    if (created == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(
                Icons.check_circle_rounded,
                color: Colors.white,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Transaction recorded successfully',
                  style: GoogleFonts.manrope(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          backgroundColor: AppColors.good,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _pickDateRange() async {
    final picked = await showAppDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange:
          widget.controller.fromDate != null && widget.controller.toDate != null
          ? DateTimeRange(
              start: widget.controller.fromDate!,
              end: widget.controller.toDate!,
            )
          : null,
      helpText: 'Filter by date range',
    );

    if (picked != null) {
      widget.controller.setDateRange(picked.start, picked.end);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: controller.refreshTransactions,
          color: AppColors.canopy,
          child: CustomScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // Top Bar with Back and Add Bill Action
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              color: AppColors.text,
                            ),
                            onPressed: widget.onBack,
                            splashRadius: 24,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.isCreditLedger
                                      ? context.l10n.creditsTitle
                                      : context.l10n.navBillingInvoices,
                                  style: GoogleFonts.manrope(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.text,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  widget.isCreditLedger
                                      ? context.l10n.creditLedgerEntries
                                      : context.l10n.navBillingInvoices,
                                  style: GoogleFonts.manrope(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textMuted,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton.icon(
                            onPressed: _showAddBillSheet,
                            icon: const Icon(Icons.add_rounded, size: 16),
                            label: Text(
                              widget.isCreditLedger
                                  ? context.l10n.addCreditLabel
                                  : context.l10n.addCreditLabel,
                              style: GoogleFonts.manrope(
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.canopy,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              visualDensity: VisualDensity.compact,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Metrics Grid
                      BillingMetricsGrid(
                        metrics: controller.metrics,
                        isLoading:
                            controller.isLoading &&
                            controller.transactions.isEmpty,
                      ),
                      const SizedBox(height: 14),

                      // Search Input
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.line),
                        ),
                        child: TextField(
                          controller: _searchController,
                          textInputAction: TextInputAction.search,
                          onChanged: _onSearchChanged,
                          onSubmitted: controller.setSearchQuery,
                          decoration: InputDecoration(
                            hintText: context.l10n.billingSearchHint,
                            hintStyle: GoogleFonts.manrope(
                              fontSize: 13,
                              color: AppColors.textFaint,
                            ),
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              size: 20,
                              color: AppColors.textMuted,
                            ),
                            suffixIcon: _searchController.text.isEmpty
                                ? null
                                : Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        key: const Key(
                                          'billing_search_submit_btn',
                                        ),
                                        tooltip: context.l10n.searchTransactions,
                                        icon: const Icon(
                                          Icons.search_rounded,
                                          size: 18,
                                          color: AppColors.canopyDeep,
                                        ),
                                        onPressed: () {
                                          controller.setSearchQuery(
                                            _searchController.text,
                                          );
                                          FocusScope.of(context).unfocus();
                                        },
                                      ),
                                      IconButton(
                                        key: const Key(
                                          'billing_search_clear_btn',
                                        ),
                                        tooltip: context.l10n.clearSearch,
                                        icon: const Icon(
                                          Icons.clear_rounded,
                                          size: 18,
                                          color: AppColors.textMuted,
                                        ),
                                        onPressed: () {
                                          _searchController.clear();
                                          setState(() {});
                                          controller.setSearchQuery('');
                                        },
                                      ),
                                    ],
                                  ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Keep primary status filters + More trigger in a single line.
                      Row(
                        children: [
                          Expanded(
                            flex: 6,
                            child: _FilterChip(
                              key: const ValueKey('billing-filter-all'),
                              label: context.l10n.statusAll,
                              isSelected: controller.statusFilter == 'all',
                              onTap: () => controller.setStatusFilter('all'),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            flex: 10,
                            child: _FilterChip(
                              key: const ValueKey('billing-filter-completed'),
                              label: context.l10n.statusCompleted,
                              isSelected: controller.statusFilter == 'completed',
                              onTap: () =>
                                  controller.setStatusFilter('completed'),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            flex: 8,
                            child: _FilterChip(
                              key: const ValueKey('billing-filter-pending'),
                              label: context.l10n.pendingLabel,
                              isSelected: controller.statusFilter == 'pending',
                              onTap: () => controller.setStatusFilter('pending'),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            flex: 8,
                            child: _FilterChip(
                              key: const ValueKey('billing-filter-more'),
                              label: controller.statusFilter == 'failed'
                                  ? context.l10n.statusFailed
                                  : context.l10n.moreFilterLabel,
                              isSelected: controller.statusFilter == 'failed',
                              trailingIcon: Icons.keyboard_arrow_down_rounded,
                              onTap: () =>
                                  _showMoreStatusSheet(context, controller),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // Secondary Filter Row (Category Dropdown, Direction Dropdown, Date Picker)
                      Row(
                        children: [
                          // Type filter
                          Expanded(
                            flex: 3,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppColors.line),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String?>(
                                  isExpanded: true,
                                  value: controller.referenceTypeFilter,
                                  style: GoogleFonts.manrope(
                                    fontSize: 11.5,
                                    color: AppColors.text,
                                  ),
                                  hint: Text(
                                    '${context.l10n.typeLabel}: ${context.l10n.statusAll}',
                                    style: GoogleFonts.manrope(
                                      fontSize: 11.5,
                                      color: AppColors.textMuted,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  items: [
                                    DropdownMenuItem(
                                      value: null,
                                      child: Text(
                                        '${context.l10n.typeLabel}: ${context.l10n.statusAll}',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    DropdownMenuItem(
                                      value: 'seed_purchase',
                                      child: Text(
                                        context.l10n.seedPurchaseLabel,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    DropdownMenuItem(
                                      value: 'grain_sale',
                                      child: Text(
                                        context.l10n.grainSalePayoutLabel,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    DropdownMenuItem(
                                      value: 'billing',
                                      child: Text(
                                        'Service Bill',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    DropdownMenuItem(
                                      value: 'other',
                                      child: Text(
                                        'Other',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                  onChanged: (val) =>
                                      controller.setReferenceTypeFilter(val),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),

                          if (!widget.isCreditLedger) ...[
                            // Direction filter
                            Expanded(
                              flex: 3,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppColors.line),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String?>(
                                    isExpanded: true,
                                    value: controller.directionFilter,
                                    style: GoogleFonts.manrope(
                                      fontSize: 11.5,
                                      color: AppColors.text,
                                    ),
                                    hint: Text(
                                      '${context.l10n.flowLabel}: ${context.l10n.statusAll}',
                                      style: GoogleFonts.manrope(
                                        fontSize: 11.5,
                                        color: AppColors.textMuted,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    items: [
                                      DropdownMenuItem(
                                        value: null,
                                        child: Text(
                                          '${context.l10n.flowLabel}: ${context.l10n.statusAll}',
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      DropdownMenuItem(
                                        value: 'credit',
                                        child: Text(
                                          context.l10n.creditLabel,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      DropdownMenuItem(
                                        value: 'debit',
                                        child: Text(
                                          context.l10n.debitLabel,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                    onChanged: (val) =>
                                        controller.setDirectionFilter(val),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],

                          // Date Range Filter Button
                          Expanded(
                            flex: 2,
                            child: InkWell(
                              onTap: _pickDateRange,
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                height: 48,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: controller.fromDate != null
                                      ? AppColors.canopyLight
                                      : AppColors.surface,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: controller.fromDate != null
                                        ? AppColors.canopy
                                        : AppColors.line,
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.calendar_today_rounded,
                                      size: 14,
                                      color: controller.fromDate != null
                                          ? AppColors.canopyDeep
                                          : AppColors.textMuted,
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        (controller.fromDate != null &&
                                                controller.toDate != null)
                                            ? '${DateFormat('dd/MM').format(controller.fromDate!)}-${DateFormat('dd/MM').format(controller.toDate!)}'
                                            : context.l10n.datesLabel,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.manrope(
                                          fontSize: 12,
                                          fontWeight:
                                              controller.fromDate != null
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          color: controller.fromDate != null
                                              ? AppColors.canopyDeep
                                              : AppColors.textMuted,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          if (controller.fromDate != null ||
                              controller.referenceTypeFilter != null ||
                              (!widget.isCreditLedger &&
                                  controller.directionFilter != null) ||
                              controller.statusFilter != 'all') ...[
                            const SizedBox(width: 4),
                            IconButton(
                              icon: const Icon(
                                Icons.refresh_rounded,
                                size: 18,
                                color: AppColors.textMuted,
                              ),
                              onPressed: () {
                                _searchController.clear();
                                controller.clearFilters(
                                  preserveDirection: widget.isCreditLedger,
                                );
                              },
                              tooltip: 'Reset Filters',
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 32,
                                minHeight: 32,
                              ),
                              splashRadius: 18,
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Transaction List Content
              if (controller.isLoading && controller.transactions.isEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: AppLoadingView(
                      message: 'Loading transactions & invoices...',
                    ),
                  ),
                )
              else if (controller.errorMessage != null &&
                  controller.transactions.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: AppErrorView(
                      message: controller.errorMessage!,
                      onRetry: controller.loadTransactions,
                    ),
                  ),
                )
              else if (controller.transactions.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: EmptyStateView(
                      title: widget.isCreditLedger
                          ? 'No Credits Found'
                          : 'No Transactions Found',
                      description: widget.isCreditLedger
                          ? 'No credit entries match your active search or filter criteria.'
                          : 'No billing or payment records match your active search or filter criteria.',
                      icon: Icon(
                        Icons.receipt_long_outlined,
                        size: 28,
                        color: AppColors.textFaint,
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        if (index == controller.transactions.length) {
                          return controller.isLoadingMore
                              ? const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 16),
                                  child: Center(
                                    child: SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: AppColors.canopy,
                                      ),
                                    ),
                                  ),
                                )
                              : const SizedBox(height: 16);
                        }

                        final item = controller.transactions[index];
                        return BillingCard(
                          item: item,
                          onTap: () => _showReceipt(item),
                          onPay: item.isPending
                              ? () => _showSettleDialog(item)
                              : null,
                        );
                      },
                      childCount:
                          controller.transactions.length +
                          (controller.pagination.hasMore ? 1 : 0),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final IconData? trailingIcon;

  const _FilterChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.trailingIcon,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.adminNavyDeep : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.adminNavyDeep : AppColors.line,
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: GoogleFonts.manrope(
                  fontSize: 12.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  color: isSelected ? Colors.white : AppColors.textMuted,
                ),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: 2),
                Icon(
                  trailingIcon,
                  size: 15,
                  color: isSelected ? Colors.white : AppColors.textMuted,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SettlePaymentDialog extends StatefulWidget {
  final BillingTransactionItem item;
  final _SettleTransactionCallback onSubmit;
  final String? Function() errorMessage;

  const _SettlePaymentDialog({
    required this.item,
    required this.onSubmit,
    required this.errorMessage,
  });

  @override
  State<_SettlePaymentDialog> createState() => _SettlePaymentDialogState();
}

class _SettlePaymentDialogState extends State<_SettlePaymentDialog> {
  final _formKey = GlobalKey<FormState>();
  final _upiIdController = TextEditingController();
  final _referenceController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _imagePicker = ImagePicker();
  String _paymentMethod = 'cash';
  Uint8List? _proofBytes;
  String? _proofFileName;
  String? _proofContentType;
  String? _error;
  bool _isPicking = false;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _upiIdController.dispose();
    _referenceController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickProof(ImageSource source) async {
    setState(() {
      _isPicking = true;
      _error = null;
    });
    try {
      final file = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final detected = _detectImageFormat(bytes, file.name);
      if (detected == null) {
        setState(() => _error = 'Choose a JPG, PNG, or WebP image.');
        return;
      }
      if (!mounted) return;
      setState(() {
        _proofBytes = bytes;
        _proofFileName = detected.$2;
        _proofContentType = detected.$1;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not load the selected payment proof.');
      }
    } finally {
      if (mounted) setState(() => _isPicking = false);
    }
  }

  (String, String)? _detectImageFormat(Uint8List bytes, String originalName) {
    final baseName = originalName.contains('.')
        ? originalName.substring(0, originalName.lastIndexOf('.'))
        : originalName;
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return ('image/jpeg', '$baseName.jpg');
    }
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return ('image/png', '$baseName.png');
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return ('image/webp', '$baseName.webp');
    }
    final extension = originalName.split('.').last.toLowerCase();
    return switch (extension) {
      'jpg' || 'jpeg' => ('image/jpeg', originalName),
      'png' => ('image/png', originalName),
      'webp' => ('image/webp', originalName),
      _ => null,
    };
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _isSubmitting = true;
      _error = null;
    });
    final success = await widget.onSubmit(
      paymentMethod: _paymentMethod,
      upiId: _paymentMethod == 'upi' ? _upiIdController.text.trim() : null,
      referenceNumber: _paymentMethod == 'cash'
          ? null
          : _referenceController.text.trim(),
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      paymentProofBytes: _proofBytes,
      paymentProofFileName: _proofFileName,
      paymentProofContentType: _proofContentType,
    );
    if (!mounted) return;
    if (success) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _isSubmitting = false;
        _error = widget.errorMessage() ?? 'Unable to settle this transaction.';
      });
    }
  }

  InputDecoration _decoration(String label) => InputDecoration(
    labelText: label,
    filled: true,
    fillColor: AppColors.surfaceAlt,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
  );

  @override
  Widget build(BuildContext context) {
    final busy = _isSubmitting || _isPicking;
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          const Icon(
            Icons.check_circle_outline_rounded,
            color: AppColors.good,
            size: 24,
          ),
          const SizedBox(width: 8),
          Text(
            'Settle Payment',
            style: GoogleFonts.manrope(
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Mark ${widget.item.displayInvoiceNumber} '
                  '(${widget.item.displayAmount}) as paid?',
                  style: GoogleFonts.manrope(
                    fontSize: 13,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _paymentMethod,
                  decoration: _decoration('Payment method *'),
                  items: const [
                    DropdownMenuItem(value: 'cash', child: Text('Cash')),
                    DropdownMenuItem(value: 'upi', child: Text('UPI')),
                    DropdownMenuItem(
                      value: 'rtgs',
                      child: Text('RTGS / Bank transfer'),
                    ),
                  ],
                  onChanged: busy
                      ? null
                      : (value) {
                          if (value != null) {
                            setState(() {
                              _paymentMethod = value;
                              _error = null;
                            });
                          }
                        },
                ),
                if (_paymentMethod == 'upi') ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const Key('payment_upi_id_field'),
                    controller: _upiIdController,
                    enabled: !busy,
                    maxLength: 255,
                    decoration: _decoration('UPI ID / sender number *'),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter the UPI ID or sender number.'
                        : null,
                  ),
                ],
                if (_paymentMethod != 'cash') ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const Key('payment_reference_field'),
                    controller: _referenceController,
                    enabled: !busy,
                    maxLength: 120,
                    decoration: _decoration(
                      _paymentMethod == 'upi'
                          ? 'UPI UTR / transaction reference *'
                          : 'RTGS / bank UTR *',
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter the payment reference number.'
                        : null,
                  ),
                ],
                const SizedBox(height: 12),
                Text(
                  'Payment proof (optional)',
                  style: GoogleFonts.manrope(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 8),
                if (_proofBytes case final bytes?) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.memory(bytes, height: 140, fit: BoxFit.cover),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: busy
                          ? null
                          : () => setState(() {
                              _proofBytes = null;
                              _proofFileName = null;
                              _proofContentType = null;
                            }),
                      icon: const Icon(Icons.delete_outline, size: 16),
                      label: const Text('Remove image'),
                    ),
                  ),
                ] else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: busy
                            ? null
                            : () => _pickProof(ImageSource.gallery),
                        icon: const Icon(
                          Icons.photo_library_outlined,
                          size: 18,
                        ),
                        label: const Text('Gallery'),
                      ),
                      OutlinedButton.icon(
                        onPressed: busy
                            ? null
                            : () => _pickProof(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt_outlined, size: 18),
                        label: const Text('Camera'),
                      ),
                    ],
                  ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _descriptionController,
                  enabled: !busy,
                  maxLength: 1000,
                  maxLines: 2,
                  decoration: _decoration('Payment note (optional)'),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _error!,
                    style: GoogleFonts.manrope(
                      color: AppColors.bad,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: busy ? null : _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.canopy,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Confirm Settle'),
        ),
      ],
    );
  }
}
