import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/widgets/squircle_icon_button.dart';
import '../../domain/entities/farmer_item.dart';
import '../controllers/farmer_controller.dart';
import '../widgets/add_farmer_sheet.dart';
import '../widgets/bank_change_requests_sheet.dart';
import '../widgets/edit_farmer_profile_sheet.dart';
import '../widgets/farmer_card.dart';
import '../widgets/farmer_detail_sheet.dart';

/// Screen representing the All Farmers module for both Admin and Manager roles.
/// Strictly implements the approved HTML designs (`AdminMobile UIUX.html` & `Manager Dashboard UIUX.html`).
class FarmerScreen extends StatefulWidget {
  final FarmerController controller;
  final VoidCallback onBack;
  final bool isManagerRole;
  final void Function(String phone)? onCallFarmer;
  final String? initialBankChangeRequestId;
  final int bankChangeRequestNonce;
  final String? initialFarmerId;
  final String? initialSearchQuery;
  final int notificationTargetNonce;

  const FarmerScreen({
    super.key,
    required this.controller,
    required this.onBack,
    this.isManagerRole = false,
    this.onCallFarmer,
    this.initialBankChangeRequestId,
    this.bankChangeRequestNonce = 0,
    this.initialFarmerId,
    this.initialSearchQuery,
    this.notificationTargetNonce = 0,
  });

  @override
  State<FarmerScreen> createState() => _FarmerScreenState();
}

class _FarmerScreenState extends State<FarmerScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _searchDebounce;
  bool _bankSheetOpen = false;
  int _handledBankRequestNonce = -1;
  int _handledNotificationNonce = 0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.controller.farmers.isEmpty) {
        widget.controller.loadFarmers();
      }
      if (!widget.isManagerRole) {
        final targetId = widget.initialBankChangeRequestId;
        if (targetId != null && targetId.isNotEmpty) {
          _openBankRequestsSheetForTarget(
            targetId,
            widget.bankChangeRequestNonce,
          );
        } else {
          widget.controller.loadBankChangeRequests();
        }
      }
      if (widget.notificationTargetNonce > 0 &&
          widget.notificationTargetNonce != _handledNotificationNonce) {
        _handleNotificationTarget(widget.notificationTargetNonce);
      }
    });
  }

  @override
  void didUpdateWidget(covariant FarmerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.isManagerRole &&
        widget.initialBankChangeRequestId != null &&
        widget.initialBankChangeRequestId!.isNotEmpty &&
        widget.bankChangeRequestNonce != _handledBankRequestNonce) {
      final targetId = widget.initialBankChangeRequestId!;
      final nonce = widget.bankChangeRequestNonce;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _openBankRequestsSheetForTarget(targetId, nonce);
        }
      });
    }
    if (widget.notificationTargetNonce > 0 &&
        widget.notificationTargetNonce != _handledNotificationNonce) {
      final nonce = widget.notificationTargetNonce;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _handleNotificationTarget(nonce);
      });
    }
  }

  Future<void> _handleNotificationTarget(int nonce) async {
    _handledNotificationNonce = nonce;
    final targetId = widget.initialFarmerId?.trim();
    final query = widget.initialSearchQuery?.trim();
    if (targetId != null && targetId.isNotEmpty) {
      if (widget.controller.farmers.isEmpty) {
        await widget.controller.loadFarmers();
      }
      if (!mounted) return;
      final match = widget.controller.farmers
          .where((f) => f.id == targetId)
          .firstOrNull;
      if (match != null) {
        _openDetailSheet(match);
        return;
      }
      await widget.controller.loadFarmerDetail(targetId);
      if (!mounted) return;
      final selected = widget.controller.selectedFarmer;
      if (selected != null && selected.id == targetId) {
        _openDetailSheet(selected);
        return;
      }
    }
    if (query != null && query.isNotEmpty) {
      _searchController.text = query;
      widget.controller.previewSearch(query);
      widget.controller.setSearchQuery(query);
      await Future.delayed(const Duration(milliseconds: 350));
      if (!mounted) return;
      final exact = widget.controller.farmers
          .where((f) => f.name.toLowerCase() == query.toLowerCase())
          .firstOrNull;
      final candidate =
          exact ??
          (widget.controller.farmers.length == 1
              ? widget.controller.farmers.first
              : null);
      if (candidate != null) {
        _openDetailSheet(candidate);
      }
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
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
      widget.controller.loadMoreFarmers();
    }
  }

  void _openDetailSheet(FarmerItem farmer) {
    widget.controller.selectFarmer(farmer);
    // Exercise GET /farmers/{farmer_id} so full profile fields load (flutter-03 rec 7)
    widget.controller.loadFarmerDetail(farmer.id);
    widget.controller.preloadFarmerExtras(
      farmer,
      isAdmin: !widget.isManagerRole,
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return ListenableBuilder(
          listenable: widget.controller,
          builder: (context, _) {
            final current = widget.controller.selectedFarmer ?? farmer;
            return FarmerDetailSheet(
              farmer: current,
              isAdmin: !widget.isManagerRole,
              isSubmitting: widget.controller.isSubmitting,
              isLoadingDetail: widget.controller.isLoadingDetail,
              isUploadingDocument: widget.controller.isUploadingDocument,
              detailExtras: widget.controller.detailExtras,
              onCallFarmer: widget.onCallFarmer,
              onSectionSelected: (section) {
                widget.controller.loadFarmerSectionData(
                  current,
                  section,
                  isAdmin: !widget.isManagerRole,
                );
              },
              onRefreshDetail: () {
                widget.controller.loadFarmerDetail(current.id);
                widget.controller.preloadFarmerExtras(
                  current,
                  isAdmin: !widget.isManagerRole,
                );
              },
              onUploadDocument: !widget.isManagerRole
                  ? ({
                      required String docType,
                      required List<int> fileBytes,
                      required String fileName,
                      String contentType = 'image/jpeg',
                    }) => widget.controller.uploadFarmerDocument(
                      farmerId: current.id,
                      docType: docType,
                      fileBytes: fileBytes,
                      fileName: fileName,
                      contentType: contentType,
                    )
                  : null,
              onApprove: !widget.isManagerRole
                  ? () async {
                      final nav = Navigator.of(sheetContext);
                      final messenger = ScaffoldMessenger.of(context);
                      final ok = await widget.controller.approveFarmer(
                        current.id,
                      );
                      if (!mounted) return;
                      if (ok) {
                        nav.pop();
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              'Farmer ${current.name} approved successfully.',
                            ),
                            backgroundColor: AppColors.good,
                          ),
                        );
                      } else if (widget.controller.errorMessage != null) {
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(widget.controller.errorMessage!),
                            backgroundColor: AppColors.bad,
                          ),
                        );
                      }
                    }
                  : null,
              onApproveProfileChange:
                  !widget.isManagerRole &&
                      current.pendingProfileRequest != null
                  ? () async {
                      final nav = Navigator.of(sheetContext);
                      final messenger = ScaffoldMessenger.of(context);
                      final ok = await widget.controller
                          .reviewProfileChangeRequest(
                            requestId: current.pendingProfileRequest!.id,
                            approve: true,
                          );
                      if (!mounted) return;
                      if (ok) {
                        nav.pop();
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              'Profile update for ${current.name} approved.',
                            ),
                            backgroundColor: AppColors.good,
                          ),
                        );
                      } else if (widget.controller.errorMessage != null) {
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(widget.controller.errorMessage!),
                            backgroundColor: AppColors.bad,
                          ),
                        );
                      }
                    }
                  : null,
              onRejectProfileChange:
                  !widget.isManagerRole &&
                      current.pendingProfileRequest != null
                  ? (reason) async {
                      final nav = Navigator.of(sheetContext);
                      final messenger = ScaffoldMessenger.of(context);
                      final ok = await widget.controller
                          .reviewProfileChangeRequest(
                            requestId: current.pendingProfileRequest!.id,
                            approve: false,
                            adminNotes: reason,
                          );
                      if (!mounted) return;
                      if (ok) {
                        nav.pop();
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              'Profile update for ${current.name} rejected.',
                            ),
                            backgroundColor: AppColors.text,
                          ),
                        );
                      } else if (widget.controller.errorMessage != null) {
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(widget.controller.errorMessage!),
                            backgroundColor: AppColors.bad,
                          ),
                        );
                      }
                    }
                  : null,
              onReject: !widget.isManagerRole
                  ? () async {
                      final nav = Navigator.of(sheetContext);
                      final messenger = ScaffoldMessenger.of(context);
                      final ok = await widget.controller.rejectFarmer(
                        current.id,
                      );
                      if (!mounted) return;
                      if (ok) {
                        nav.pop();
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text('Farmer ${current.name} rejected.'),
                            backgroundColor: AppColors.bad,
                          ),
                        );
                      } else if (widget.controller.errorMessage != null) {
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(widget.controller.errorMessage!),
                            backgroundColor: AppColors.bad,
                          ),
                        );
                      }
                    }
                  : null,
              onSuspend: !widget.isManagerRole
                  ? () async {
                      final nav = Navigator.of(sheetContext);
                      final messenger = ScaffoldMessenger.of(context);
                      final ok = await widget.controller.suspendFarmer(
                        current.id,
                      );
                      if (!mounted) return;
                      if (ok) {
                        nav.pop();
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              'Farmer ${current.name} account suspended.',
                            ),
                            backgroundColor: AppColors.warn,
                          ),
                        );
                      } else if (widget.controller.errorMessage != null) {
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(widget.controller.errorMessage!),
                            backgroundColor: AppColors.bad,
                          ),
                        );
                      }
                    }
                  : null,
              onActivate: !widget.isManagerRole
                  ? () async {
                      final nav = Navigator.of(sheetContext);
                      final messenger = ScaffoldMessenger.of(context);
                      final ok = await widget.controller.approveFarmer(
                        current.id,
                      );
                      if (!mounted) return;
                      if (ok) {
                        nav.pop();
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              'Farmer ${current.name} activated successfully.',
                            ),
                            backgroundColor: AppColors.good,
                          ),
                        );
                      } else if (widget.controller.errorMessage != null) {
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(widget.controller.errorMessage!),
                            backgroundColor: AppColors.bad,
                          ),
                        );
                      }
                    }
                  : null,
              onEdit: !widget.isManagerRole
                  ? () => _openEditSheet(
                      widget.controller.selectedFarmer ?? current,
                    )
                  : null,
            );
          },
        );
      },
    );
  }

  void _openAddFarmerSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return AddFarmerSheet(
          onSubmit:
              ({
                required String name,
                required String phone,
                required String password,
                String? email,
                String? address,
                double? acresOfLand,
                String? cropAddress,
              }) async {
                final created = await widget.controller.createFarmer(
                  name: name,
                  phone: phone,
                  password: password,
                  email: email,
                  address: address,
                  acresOfLand: acresOfLand,
                  cropAddress: cropAddress,
                );

                if (created != null && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Farmer ${created.name} registered successfully.',
                      ),
                      backgroundColor: AppColors.good,
                    ),
                  );
                  return true;
                }
                return false;
              },
          errorMessage: () => widget.controller.errorMessage,
        );
      },
    );
  }

  /// FEAT-04 — partial farmer profile edit via PATCH /farmers/{farmer_id}
  Future<void> _openEditSheet(FarmerItem farmer) async {
    final updated = await EditFarmerProfileSheet.show(
      context: context,
      farmer: farmer,
      isSubmitting: widget.controller.isSubmitting,
      onSubmit:
          ({
            required String name,
            String? phone,
            String? email,
            String? address,
            double? acresOfLand,
            String? soilType,
            String? irrigationType,
            String? primaryCrop,
            String? secondaryCrop,
          }) {
            return widget.controller.updateFarmerProfile(
              farmerId: farmer.id,
              name: name,
              phone: phone,
              email: email,
              address: address,
              acresOfLand: acresOfLand,
              soilType: soilType,
              irrigationType: irrigationType,
              primaryCrop: primaryCrop,
              secondaryCrop: secondaryCrop,
            );
          },
      errorMessage: () => widget.controller.errorMessage,
    );

    if (updated == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Profile for ${farmer.name} updated successfully.'),
          backgroundColor: AppColors.good,
        ),
      );
    }
  }

  void _openBankRequestsSheetForTarget(String requestId, int nonce) {
    _handledBankRequestNonce = nonce;
    widget.controller.openBankChangeRequestById(requestId);
    if (!_bankSheetOpen) {
      _openBankRequestsSheet();
    }
  }

  void _openBankRequestsSheet() {
    if (_bankSheetOpen) return;
    _bankSheetOpen = true;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return ListenableBuilder(
          listenable: widget.controller,
          builder: (context, _) {
            return BankChangeRequestsSheet(
              requests: widget.controller.bankRequests,
              isLoading: widget.controller.isLoadingBankRequests,
              errorMessage: widget.controller.bankRequestsError,
              infoMessage: widget.controller.bankRequestsNotice,
              highlightedRequestId: widget.controller.highlightedBankRequestId,
              hasMore: widget.controller.bankRequestsHasMore,
              isLoadingMore: widget.controller.isLoadingMoreBankRequests,
              onLoadMore: () => widget.controller.loadMoreBankRequests(),
              onRefresh: () =>
                  widget.controller.loadBankChangeRequests(refresh: true),
              onReview:
                  ({
                    required String requestId,
                    required bool approve,
                    String? adminNotes,
                  }) async {
                    return await widget.controller.reviewBankChangeRequest(
                      requestId: requestId,
                      approve: approve,
                      adminNotes: adminNotes,
                    );
                  },
            );
          },
        );
      },
    ).whenComplete(() {
      _bankSheetOpen = false;
      widget.controller.clearBankRequestFocus();
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;

        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header Bar
                _buildHeader(ctrl),

                // Summary Counters
                _buildSummaryCounters(ctrl),

                // Search Bar
                _buildSearchBar(ctrl),

                // Status Filter Chips
                _buildFilterChips(ctrl),

                if (ctrl.isLoading && ctrl.farmers.isNotEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: LinearProgressIndicator(
                      minHeight: 2.5,
                      color: AppColors.canopy,
                      backgroundColor: AppColors.surfaceAlt,
                    ),
                  ),

                // Error Banner if list has items but last action errored
                if (ctrl.errorMessage != null && ctrl.farmers.isNotEmpty) ...[
                  _buildErrorBanner(ctrl.errorMessage!),
                ],

                // Farmers List
                Expanded(child: _buildFarmersList(ctrl)),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(FarmerController ctrl) {
    final l10n = context.l10n;
    final eyebrow = widget.isManagerRole
        ? l10n.farmerDirectory
        : l10n.globalFarmerDirectory;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          SquircleIconButton.back(onTap: widget.onBack),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  eyebrow,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                    color: AppColors.textFaint,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  context.l10n.allFarmersTitle,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
              ],
            ),
          ),

          // Admin Bank Requests Action Button
          if (!widget.isManagerRole) ...[
            Stack(
              clipBehavior: Clip.none,
              children: [
                SquircleIconButton(
                  icon: const Icon(
                    Icons.account_balance_outlined,
                    size: 18,
                    color: AppColors.adminNavy,
                  ),
                  size: 38,
                  onTap: _openBankRequestsSheet,
                ),
                if (ctrl.pendingBankRequestsCount > 0)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: AppColors.alert,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${ctrl.pendingBankRequestsCount}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 8),
          ],

          // Add Farmer Action Button (Admin only)
          if (!widget.isManagerRole)
            SquircleIconButton(
              icon: const Icon(
                Icons.person_add_alt_1_rounded,
                size: 18,
                color: AppColors.canopy,
              ),
              size: 38,
              onTap: _openAddFarmerSheet,
            ),
        ],
      ),
    );
  }

  Widget _buildSummaryCounters(FarmerController ctrl) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: _buildCounterCard(
              label: context.l10n.statusActive.toUpperCase(),
              count: ctrl.activeCount,
              color: AppColors.good,
              bgColor: const Color(0xFFE5F6EA),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildCounterCard(
              label: context.l10n.statusPending.toUpperCase(),
              count: ctrl.pendingCount,
              color: AppColors.warn,
              bgColor: AppColors.warnBg.withValues(alpha: 0.5),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildCounterCard(
              label: context.l10n.statusInactive.toUpperCase(),
              count: ctrl.inactiveCount,
              color: AppColors.bad,
              bgColor: AppColors.badBg.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCounterCard({
    required String label,
    required int count,
    required Color color,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                  color: color,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$count',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: color,
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
            child: Icon(
              label == 'ACTIVE'
                  ? Icons.check_circle_outline_rounded
                  : Icons.pending_outlined,
              size: 16,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(FarmerController ctrl) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.line),
        ),
        child: TextField(
          controller: _searchController,
          textInputAction: TextInputAction.search,
          onChanged: _onSearchChanged,
          onSubmitted: (val) {
            _searchDebounce?.cancel();
            ctrl.setSearchQuery(val);
          },
          decoration: InputDecoration(
            hintText: context.l10n.searchByNameOrPhone,
            hintStyle: const TextStyle(
              fontSize: 13,
              color: AppColors.textFaint,
            ),
            prefixIcon: const Icon(
              Icons.search_rounded,
              size: 20,
              color: AppColors.textFaint,
            ),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(
                      Icons.clear_rounded,
                      size: 18,
                      color: AppColors.textFaint,
                    ),
                    onPressed: () {
                      _searchDebounce?.cancel();
                      _searchController.clear();
                      setState(() {});
                      ctrl.setSearchQuery('');
                    },
                  )
                : null,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
          ),
          style: const TextStyle(fontSize: 13.5, color: AppColors.text),
        ),
      ),
    );
  }

  Widget _buildFilterChips(FarmerController ctrl) {
    final filters = <String>[
      'all',
      'active',
      'pending',
      'rejected',
      'suspended',
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
      child: LayoutBuilder(
        builder: (context, constraints) => FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (int i = 0; i < filters.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                _buildSingleFilterChip(
                  filter: filters[i],
                  isSelected: ctrl.currentFilter == filters[i],
                  onTap: () => ctrl.setFilter(filters[i]),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSingleFilterChip({
    required String filter,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final title = translateApiStatus(context.l10n, filter);

    return Material(
      color: isSelected ? AppColors.adminNavyDeep : AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        key: Key('farmer_filter_$filter'),
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isSelected ? AppColors.adminNavyDeep : AppColors.line,
            ),
          ),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
              color: isSelected ? Colors.white : AppColors.textMuted,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorBanner(String message) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.badBg.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.badBg),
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
              message,
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.bad,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFarmersList(FarmerController ctrl) {
    if (ctrl.isLoading && ctrl.farmers.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.canopy),
      );
    }

    if (ctrl.errorMessage != null && ctrl.farmers.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                size: 48,
                color: AppColors.bad,
              ),
              const SizedBox(height: 12),
              Text(
                ctrl.errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () => ctrl.loadFarmers(),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(context.l10n.tryAgain),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.canopy,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (ctrl.farmers.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.people_outline_rounded,
                size: 48,
                color: AppColors.textFaint,
              ),
              const SizedBox(height: 12),
              Text(
                context.l10n.noFarmersFound,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Try a different name or phone number.',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ctrl.refreshFarmers(),
      color: AppColors.canopy,
      child: ListView.builder(
        key: const PageStorageKey<String>('farmers_list_scroll'),
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
        itemCount: ctrl.farmers.length + (ctrl.isLoadingMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == ctrl.farmers.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.canopy,
                  ),
                ),
              ),
            );
          }

          final farmer = ctrl.farmers[index];
          return FarmerCard(
            farmer: farmer,
            onTap: () => _openDetailSheet(farmer),
          );
        },
      ),
    );
  }
}
