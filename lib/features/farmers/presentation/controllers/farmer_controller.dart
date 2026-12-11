import 'dart:async';
import 'package:flutter/material.dart';
import '../../domain/entities/bank_change_request_item.dart';
import '../../domain/entities/farmer_detail_extras.dart';
import '../../domain/entities/farmer_exception.dart';
import '../../domain/entities/farmer_item.dart';
import '../../domain/entities/farmer_pagination.dart';
import '../../domain/repositories/farmer_repository.dart';
import '../../data/repositories/farmer_repository_impl.dart';
import '../../../../core/network/error_sanitizer.dart';

/// State management controller for All Farmers feature.
class FarmerController extends ChangeNotifier {
  final FarmerRepository repository;
  final String accessToken;

  FarmerController({required this.repository, required this.accessToken});

  List<FarmerItem> _farmers = [];
  FarmerPagination _pagination = FarmerPagination.empty();
  bool _isLoading = false;
  bool _isRefreshing = false;
  bool _isLoadingMore = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  String _searchQuery = '';
  String _liveQuery = '';
  int _loadEpoch = 0;
  String _currentFilter =
      'all'; // 'all', 'active', 'pending', 'rejected', 'suspended'

  FarmerItem? _selectedFarmer;
  bool _isLoadingDetail = false;
  int _detailEpoch = 0;

  List<FarmerCropRecord> _selectedFarmerCrops = [];
  bool _isLoadingCrops = false;
  String? _cropsError;

  List<FarmerDocumentRecord> _selectedFarmerDocuments = [];
  bool _isLoadingDocuments = false;
  String? _documentsError;

  List<FarmerTransactionRecord> _selectedFarmerTransactions = [];
  bool _isLoadingTransactions = false;
  String? _transactionsError;

  FarmerBankRevealRecord? _selectedFarmerBankDetails;
  bool _isLoadingBankDetails = false;
  String? _bankDetailsError;
  bool _bankDetailsForbidden = false;

  List<BankChangeRequestItem> _selectedFarmerBankRequests = [];
  bool _isLoadingSelectedBankRequests = false;
  bool _isUploadingDocument = false;

  // Bank change requests state (Admin)
  List<BankChangeRequestItem> _bankRequests = [];
  FarmerPagination _bankRequestsPagination = FarmerPagination.empty();
  bool _isLoadingBankRequests = false;
  String? _bankRequestsError;
  String? _bankRequestsNotice;
  String? _highlightedBankRequestId;

  bool _matchesQuery(FarmerItem item, String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return item.name.toLowerCase().contains(q) ||
        item.phone.toLowerCase().contains(q) ||
        (item.email ?? '').toLowerCase().contains(q) ||
        item.villageOrAddress.toLowerCase().contains(q) ||
        item.status.toLowerCase().contains(q) ||
        item.id.toLowerCase().contains(q);
  }

  /// Filters already-loaded farmers immediately while typing.
  void previewSearch(String query) {
    final normalized = query.trim();
    if (_liveQuery == normalized) return;
    _liveQuery = normalized;
    notifyListeners();
  }

  // Getters
  List<FarmerItem> get farmers {
    Iterable<FarmerItem> items = _farmers;
    if (_currentFilter != 'all') {
      final targetStatus = _currentFilter.toLowerCase();
      items = items.where((item) => item.status.toLowerCase() == targetStatus);
    }
    final activeQuery = _liveQuery.isNotEmpty ? _liveQuery : _searchQuery;
    if (activeQuery.isNotEmpty) {
      items = items.where((item) => _matchesQuery(item, activeQuery));
    }
    return List.unmodifiable(items);
  }

  FarmerPagination get pagination => _pagination;
  bool get isLoading => _isLoading;
  bool get isRefreshing => _isRefreshing;
  bool get isLoadingMore => _isLoadingMore;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;
  String get currentFilter => _currentFilter;

  FarmerItem? get selectedFarmer => _selectedFarmer;
  bool get isLoadingDetail => _isLoadingDetail;
  FarmerDetailExtrasState get detailExtras => FarmerDetailExtrasState(
    crops: _selectedFarmerCrops,
    isLoadingCrops: _isLoadingCrops,
    cropsError: _cropsError,
    documents: _selectedFarmerDocuments,
    isLoadingDocuments: _isLoadingDocuments,
    documentsError: _documentsError,
    transactions: _selectedFarmerTransactions,
    isLoadingTransactions: _isLoadingTransactions,
    transactionsError: _transactionsError,
    bankDetails: _selectedFarmerBankDetails,
    isLoadingBankDetails: _isLoadingBankDetails,
    bankDetailsError: _bankDetailsError,
    bankDetailsForbidden: _bankDetailsForbidden,
    bankChangeRequests: _selectedFarmerBankRequests,
    isLoadingBankRequests: _isLoadingSelectedBankRequests,
  );
  bool get isUploadingDocument => _isUploadingDocument;

  List<BankChangeRequestItem> get bankRequests =>
      List.unmodifiable(_bankRequests);
  FarmerPagination get bankRequestsPagination => _bankRequestsPagination;
  bool get isLoadingBankRequests => _isLoadingBankRequests;
  String? get bankRequestsError => _bankRequestsError;
  String? get bankRequestsNotice => _bankRequestsNotice;
  String? get highlightedBankRequestId => _highlightedBankRequestId;
  bool get bankRequestsHasMore => _bankRequestsPagination.hasNext;

  bool _isLoadingMoreBankRequests = false;
  bool get isLoadingMoreBankRequests => _isLoadingMoreBankRequests;

  int get activeCount => _farmers.where((f) => f.isActive).length;
  int get pendingCount => _farmers
      .where((f) => f.isPending || f.pendingProfileRequest != null)
      .length;
  int get inactiveCount =>
      _farmers.where((f) => f.isSuspended || f.isRejected).length;
  int get totalRecords => _pagination.totalRecords;
  int get pendingBankRequestsCount =>
      _bankRequests.where((r) => r.isPending).length;

  /// Loads initial page of farmers with active filters
  Future<void> loadFarmers({bool refresh = false}) async {
    final epoch = ++_loadEpoch;

    if (refresh) {
      _isRefreshing = true;
    } else {
      _isLoading = true;
    }
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await repository.getFarmers(
        accessToken: accessToken,
        page: 1,
        pageSize: _pagination.pageSize,
        search: _searchQuery.isNotEmpty ? _searchQuery : null,
        status: _currentFilter != 'all' ? _currentFilter : null,
      );
      if (epoch != _loadEpoch) return;

      final allItems = List<FarmerItem>.from(result.items);
      var latestPagination = result.pagination;

      if (_searchQuery.isNotEmpty &&
          allItems.any((item) => !_matchesQuery(item, _searchQuery))) {
        final maxPages = latestPagination.totalPages.clamp(1, 10);
        for (int p = 2; p <= maxPages; p++) {
          final nextRes = await repository.getFarmers(
            accessToken: accessToken,
            page: p,
            pageSize: _pagination.pageSize,
            search: _searchQuery,
            status: _currentFilter != 'all' ? _currentFilter : null,
          );
          if (epoch != _loadEpoch) return;
          if (nextRes.items.isEmpty) break;
          allItems.addAll(nextRes.items);
          latestPagination = nextRes.pagination;
        }
      }

      if (epoch != _loadEpoch) return;
      _farmers = allItems;
      _pagination = latestPagination;
      _errorMessage = null;
    } on FarmerException catch (e) {
      if (epoch != _loadEpoch) return;
      _errorMessage = e.message;
    } catch (e) {
      if (epoch != _loadEpoch) return;
      _errorMessage = ErrorSanitizer.sanitize(
        e,
        defaultAction: 'Loading farmers',
      );
    } finally {
      if (epoch == _loadEpoch) {
        _isLoading = false;
        _isRefreshing = false;
        notifyListeners();
      }
    }
  }

  /// Pull-to-refresh: replaces current dataset cleanly
  Future<void> refreshFarmers() async {
    await loadFarmers(refresh: true);
  }

  /// Loads next page of farmers and appends to existing list
  Future<void> loadMoreFarmers() async {
    if (_isLoadingMore || !_pagination.hasNext || _isLoading || _isRefreshing) {
      return;
    }

    _isLoadingMore = true;
    notifyListeners();

    try {
      final nextPage = _pagination.page + 1;
      final result = await repository.getFarmers(
        accessToken: accessToken,
        page: nextPage,
        pageSize: _pagination.pageSize,
        search: _searchQuery.isNotEmpty ? _searchQuery : null,
        status: _currentFilter != 'all' ? _currentFilter : null,
      );

      _farmers.addAll(result.items);
      _pagination = result.pagination;
    } catch (_) {
      // Keep existing list on pagination failure
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  /// Sets live search query and reloads dataset
  void setSearchQuery(String query) {
    final normalized = query.trim();
    _liveQuery = normalized;
    if (_searchQuery == normalized) {
      notifyListeners();
      return;
    }
    _searchQuery = normalized;
    loadFarmers();
  }

  /// Sets status filter and reloads dataset
  void setFilter(String filter) {
    final normalized = filter.trim().toLowerCase();
    if (_currentFilter == normalized) return;
    _currentFilter = normalized;
    _errorMessage = null;
    notifyListeners();
    loadFarmers();
  }

  /// Fetches detailed farmer record from `/api/v1/farmers/{farmerId}`
  Future<FarmerItem?> loadFarmerDetail(String farmerId) async {
    _isLoadingDetail = true;
    notifyListeners();

    try {
      final detail = await repository.getFarmerDetail(
        accessToken: accessToken,
        farmerId: farmerId,
      );
      _selectedFarmer = detail;

      // Update in cached list if exists
      final index = _farmers.indexWhere((f) => f.id == farmerId);
      if (index != -1) {
        _farmers[index] = detail;
      }
      return detail;
    } on FarmerException catch (e) {
      _errorMessage = e.message;
      return null;
    } catch (e) {
      _errorMessage = ErrorSanitizer.sanitize(
        e,
        defaultAction: 'Loading farmer details',
      );
      return null;
    } finally {
      _isLoadingDetail = false;
      notifyListeners();
    }
  }

  void _resetDetailExtras() {
    _detailEpoch++;
    _selectedFarmerCrops = [];
    _isLoadingCrops = false;
    _cropsError = null;
    _selectedFarmerDocuments = [];
    _isLoadingDocuments = false;
    _documentsError = null;
    _selectedFarmerTransactions = [];
    _isLoadingTransactions = false;
    _transactionsError = null;
    _selectedFarmerBankDetails = null;
    _isLoadingBankDetails = false;
    _bankDetailsError = null;
    _bankDetailsForbidden = false;
    _selectedFarmerBankRequests = [];
    _isLoadingSelectedBankRequests = false;
  }

  void selectFarmer(FarmerItem farmer) {
    if (_selectedFarmer?.id != farmer.id) {
      _resetDetailExtras();
    }
    _selectedFarmer = farmer;
    notifyListeners();
  }

  void clearSelectedFarmer() {
    _selectedFarmer = null;
    _resetDetailExtras();
    notifyListeners();
  }

  /// Pre-loads sub-section details in the background when opening the farmer
  /// detail sheet so farmer-submitted documents, bank requests, crops, and
  /// transactions display automatically.
  Future<void> preloadFarmerExtras(
    FarmerItem farmer, {
    required bool isAdmin,
  }) async {
    final epoch = _detailEpoch;
    await Future.wait([
      _loadFarmerCrops(farmer.id, epoch),
      _loadFarmerDocuments(farmer.id, epoch),
      _loadFarmerTransactions(farmer, epoch),
      if (isAdmin) _loadFarmerBankDetails(farmer.id, epoch),
      if (isAdmin) _loadFarmerBankChangeRequests(farmer, epoch),
    ]);
  }

  Future<void> loadFarmerSectionData(
    FarmerItem farmer,
    FarmerDetailSection section, {
    required bool isAdmin,
  }) async {
    final epoch = _detailEpoch;
    final detailFuture = loadFarmerDetail(farmer.id);

    switch (section) {
      case FarmerDetailSection.summary:
        await detailFuture;
        return;
      case FarmerDetailSection.agriculture:
        await Future.wait([
          detailFuture,
          _loadFarmerCrops(farmer.id, epoch),
        ]);
        return;
      case FarmerDetailSection.documents:
        await Future.wait([
          detailFuture,
          _loadFarmerDocuments(farmer.id, epoch),
          if (isAdmin && _selectedFarmerBankDetails == null)
            _loadFarmerBankDetails(farmer.id, epoch),
        ]);
        return;
      case FarmerDetailSection.transactions:
        await Future.wait([
          detailFuture,
          _loadFarmerTransactions(farmer, epoch),
        ]);
        return;
      case FarmerDetailSection.bank:
        await Future.wait([
          detailFuture,
          if (isAdmin) _loadFarmerBankDetails(farmer.id, epoch),
          if (isAdmin) _loadFarmerBankChangeRequests(farmer, epoch),
        ]);
        return;
    }
  }

  Future<void> _loadFarmerCrops(String farmerId, int epoch) async {
    _isLoadingCrops = true;
    _cropsError = null;
    notifyListeners();
    try {
      final crops = await repository.getFarmerCrops(
        accessToken: accessToken,
        farmerId: farmerId,
      );
      if (epoch != _detailEpoch) return;
      _selectedFarmerCrops = crops;
    } on FarmerException catch (e) {
      if (epoch != _detailEpoch) return;
      _cropsError = e.message;
    } catch (e) {
      if (epoch != _detailEpoch) return;
      _cropsError = ErrorSanitizer.sanitize(
        e,
        defaultAction: 'Loading agriculture details',
      );
    } finally {
      if (epoch == _detailEpoch) {
        _isLoadingCrops = false;
        notifyListeners();
      }
    }
  }

  Future<void> _loadFarmerDocuments(String farmerId, int epoch) async {
    _isLoadingDocuments = true;
    _documentsError = null;
    notifyListeners();
    try {
      final docs = await repository.getFarmerDocuments(
        accessToken: accessToken,
        farmerId: farmerId,
      );
      if (epoch != _detailEpoch) return;
      _selectedFarmerDocuments = docs;
    } on FarmerException catch (e) {
      if (epoch != _detailEpoch) return;
      _documentsError = e.message;
    } catch (e) {
      if (epoch != _detailEpoch) return;
      _documentsError = ErrorSanitizer.sanitize(
        e,
        defaultAction: 'Loading farmer documents',
      );
    } finally {
      if (epoch == _detailEpoch) {
        _isLoadingDocuments = false;
        notifyListeners();
      }
    }
  }

  Future<void> _loadFarmerTransactions(FarmerItem farmer, int epoch) async {
    _isLoadingTransactions = true;
    _transactionsError = null;
    notifyListeners();
    try {
      final txns = await repository.getFarmerTransactions(
        accessToken: accessToken,
        farmerId: farmer.id,
        search: farmer.phone.trim().isNotEmpty ? farmer.phone.trim() : null,
      );
      if (epoch != _detailEpoch) return;
      _selectedFarmerTransactions = txns;
    } on FarmerException catch (e) {
      if (epoch != _detailEpoch) return;
      _transactionsError = e.message;
    } catch (e) {
      if (epoch != _detailEpoch) return;
      _transactionsError = ErrorSanitizer.sanitize(
        e,
        defaultAction: 'Loading farmer transactions',
      );
    } finally {
      if (epoch == _detailEpoch) {
        _isLoadingTransactions = false;
        notifyListeners();
      }
    }
  }

  Future<void> _loadFarmerBankDetails(String farmerId, int epoch) async {
    _isLoadingBankDetails = true;
    _bankDetailsError = null;
    _bankDetailsForbidden = false;
    notifyListeners();
    try {
      final reveal = await repository.getFarmerBankDetails(
        accessToken: accessToken,
        farmerId: farmerId,
      );
      if (epoch != _detailEpoch) return;
      _selectedFarmerBankDetails = reveal;
    } on FarmerForbiddenException {
      if (epoch != _detailEpoch) return;
      _bankDetailsForbidden = true;
    } on FarmerException catch (e) {
      if (epoch != _detailEpoch) return;
      _bankDetailsError = e.message;
    } catch (e) {
      if (epoch != _detailEpoch) return;
      _bankDetailsError = ErrorSanitizer.sanitize(
        e,
        defaultAction: 'Loading bank details',
      );
    } finally {
      if (epoch == _detailEpoch) {
        _isLoadingBankDetails = false;
        notifyListeners();
      }
    }
  }

  Future<void> _loadFarmerBankChangeRequests(
    FarmerItem farmer,
    int epoch,
  ) async {
    _isLoadingSelectedBankRequests = true;
    notifyListeners();
    try {
      final result = await repository.getBankChangeRequests(
        accessToken: accessToken,
        page: 1,
        pageSize: 50,
        search: farmer.phone.trim().isNotEmpty ? farmer.phone.trim() : null,
      );
      if (epoch != _detailEpoch) return;
      var matches =
          result.items.where((r) => r.farmerId == farmer.id).toList();
      if (matches.isEmpty && farmer.phone.trim().isNotEmpty) {
        final fallback = await repository.getBankChangeRequests(
          accessToken: accessToken,
          page: 1,
          pageSize: 50,
        );
        if (epoch != _detailEpoch) return;
        matches =
            fallback.items.where((r) => r.farmerId == farmer.id).toList();
      }
      _selectedFarmerBankRequests = matches;
    } catch (_) {
      // Non-fatal: Bank tab still renders reveal details and profile bank fields.
    } finally {
      if (epoch == _detailEpoch) {
        _isLoadingSelectedBankRequests = false;
        notifyListeners();
      }
    }
  }

  /// Uploads a KYC/supporting document for [farmerId] via POST /farmers/{id}/documents.
  Future<bool> uploadFarmerDocument({
    required String farmerId,
    required String docType,
    required List<int> fileBytes,
    required String fileName,
    String contentType = 'image/jpeg',
  }) async {
    _isUploadingDocument = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final uploaded = await repository.uploadFarmerDocument(
        accessToken: accessToken,
        farmerId: farmerId,
        docType: docType,
        fileBytes: fileBytes,
        fileName: fileName,
        contentType: contentType,
      );
      if (_selectedFarmer?.id == farmerId) {
        _selectedFarmerDocuments = [
          uploaded,
          ..._selectedFarmerDocuments.where((d) => d.id != uploaded.id),
        ];
        final epoch = _detailEpoch;
        await Future.wait([
          _loadFarmerDocuments(farmerId, epoch),
          loadFarmerDetail(farmerId),
        ]);
      }
      return true;
    } on FarmerException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      _errorMessage = ErrorSanitizer.sanitize(
        e,
        defaultAction: 'Uploading farmer document',
      );
      return false;
    } finally {
      _isUploadingDocument = false;
      notifyListeners();
    }
  }

  /// Approves farmer status to 'active'
  Future<bool> approveFarmer(String farmerId) async {
    return _updateApprovalStatus(farmerId, 'active');
  }

  /// Rejects farmer status to 'rejected'
  Future<bool> rejectFarmer(String farmerId) async {
    return _updateApprovalStatus(farmerId, 'rejected');
  }

  /// Suspends farmer status to 'suspended' (Admin only)
  Future<bool> suspendFarmer(String farmerId) async {
    return _updateApprovalStatus(farmerId, 'suspended');
  }

  /// Approves or rejects a farmer's pending profile change request (Admin only).
  Future<bool> reviewProfileChangeRequest({
    required String requestId,
    required bool approve,
    String? adminNotes,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await repository.reviewProfileChangeRequest(
        accessToken: accessToken,
        requestId: requestId,
        approve: approve,
        adminNotes: adminNotes,
      );
      await loadFarmers(refresh: true);
      if (_selectedFarmer != null) {
        await loadFarmerDetail(_selectedFarmer!.id);
      }
      return true;
    } on FarmerException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      _errorMessage = ErrorSanitizer.sanitize(
        e,
        defaultAction: approve
            ? 'Approving profile update'
            : 'Rejecting profile update',
      );
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> _updateApprovalStatus(String farmerId, String status) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = await repository.setFarmerApproval(
        accessToken: accessToken,
        farmerId: farmerId,
        status: status,
      );

      final index = _farmers.indexWhere((f) => f.id == farmerId);
      if (index != -1) {
        _farmers[index] = updated;
      }

      if (_selectedFarmer?.id == farmerId) {
        _selectedFarmer = updated;
      }

      return true;
    } on FarmerException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      _errorMessage = ErrorSanitizer.sanitize(
        e,
        defaultAction: 'Updating status',
      );
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Registers a new farmer via POST /api/v1/farmers
  Future<FarmerItem?> createFarmer({
    required String name,
    required String phone,
    required String password,
    String? email,
    String? address,
    double? acresOfLand,
    String? cropAddress,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      String normalizePhone(String p) {
        final digits = p.replaceAll(RegExp(r'\D'), '');
        return digits.length > 10 ? digits.substring(digits.length - 10) : digits;
      }

      final targetPhone = normalizePhone(phone);
      var phoneExists = _farmers.any(
        (f) => normalizePhone(f.phone) == targetPhone,
      );
      if (!phoneExists && targetPhone.isNotEmpty) {
        final existing = await repository.getFarmers(
          accessToken: accessToken,
          search: targetPhone,
          page: 1,
          pageSize: 20,
        );
        phoneExists = existing.items.any(
          (f) => normalizePhone(f.phone) == targetPhone,
        );
      }
      if (phoneExists) {
        _errorMessage = 'A farmer with this phone number already exists.';
        return null;
      }

      final created = await repository.createFarmer(
        accessToken: accessToken,
        name: name,
        phone: phone,
        password: password,
        email: email,
        address: address,
        acresOfLand: acresOfLand,
        cropAddress: cropAddress,
      );

      _farmers.insert(0, created);
      _pagination = _pagination.copyWith(
        totalRecords: _pagination.totalRecords + 1,
      );
      return created;
    } on FarmerException catch (e) {
      _errorMessage = e.message;
      return null;
    } catch (e) {
      _errorMessage = ErrorSanitizer.sanitize(
        e,
        defaultAction: 'Farmer registration',
      );
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Loads bank change requests for Admin oversight
  Future<void> loadBankChangeRequests({
    bool refresh = false,
    bool preserveNotice = false,
  }) async {
    if (_isLoadingBankRequests) return;
    _isLoadingBankRequests = true;
    _bankRequestsError = null;
    if (!preserveNotice) {
      _bankRequestsNotice = null;
    }
    notifyListeners();

    try {
      final result = await repository.getBankChangeRequests(
        accessToken: accessToken,
        page: 1,
        pageSize: 50,
      );
      _bankRequests = List.from(result.items);
      _bankRequestsPagination = result.pagination;
    } on FarmerException catch (e) {
      _bankRequestsError = e.message;
    } catch (e) {
      _bankRequestsError = ErrorSanitizer.sanitize(
        e,
        defaultAction: 'Loading bank change requests',
      );
    } finally {
      _isLoadingBankRequests = false;
      notifyListeners();
    }
  }

  /// Opens the review list focused on [requestId] from a push notification.
  ///
  /// Handles missing requests (`404`), changed permissions (`403`), and
  /// already-reviewed requests clearly without hiding the review list.
  Future<void> openBankChangeRequestById(String requestId) async {
    final trimmedId = requestId.trim();
    _highlightedBankRequestId = trimmedId.isNotEmpty ? trimmedId : null;
    _bankRequestsError = null;
    _bankRequestsNotice = null;
    _isLoadingBankRequests = true;
    notifyListeners();

    BankChangeRequestItem? target;
    try {
      final repo = repository;
      if (repo is FarmerRepositoryImpl) {
        target = await repo.getBankChangeRequestById(
          accessToken: accessToken,
          requestId: trimmedId,
        );
      } else {
        final list = await repo.getBankChangeRequests(
          accessToken: accessToken,
          page: 1,
          pageSize: 100,
        );
        target = list.items.firstWhere(
          (r) => r.id == trimmedId,
          orElse: () => throw const FarmerNotFoundException(
            message: 'Bank change request not found.',
          ),
        );
      }
      if (!target.isPending) {
        _bankRequestsNotice =
            'This bank details update request has already been ${target.status}.';
      }
    } on FarmerNotFoundException {
      _highlightedBankRequestId = null;
      _bankRequestsNotice =
          'This bank details update request is no longer available.';
    } on FarmerForbiddenException {
      _highlightedBankRequestId = null;
      _bankRequestsError =
          'You do not have permission to review bank change requests.';
      _isLoadingBankRequests = false;
      notifyListeners();
      return;
    } on FarmerException catch (e) {
      _bankRequestsError = e.message;
    } catch (e) {
      _bankRequestsError = ErrorSanitizer.sanitize(
        e,
        defaultAction: 'Opening bank change request',
      );
    }

    try {
      final listResult = await repository.getBankChangeRequests(
        accessToken: accessToken,
        page: 1,
        pageSize: 50,
      );
      final items = List<BankChangeRequestItem>.from(listResult.items);
      if (target != null) {
        items.removeWhere((r) => r.id == target!.id);
        items.insert(0, target);
      }
      _bankRequests = items;
      _bankRequestsPagination = listResult.pagination;
    } on FarmerException catch (e) {
      _bankRequestsError ??= e.message;
    } finally {
      _isLoadingBankRequests = false;
      notifyListeners();
    }
  }

  void clearBankRequestFocus() {
    _highlightedBankRequestId = null;
    _bankRequestsNotice = null;
  }

  /// Loads the next page of bank change requests and appends (rec 9).
  Future<void> loadMoreBankRequests() async {
    if (_isLoadingMoreBankRequests ||
        !_bankRequestsPagination.hasNext ||
        _isLoadingBankRequests) {
      return;
    }

    _isLoadingMoreBankRequests = true;
    notifyListeners();

    try {
      final result = await repository.getBankChangeRequests(
        accessToken: accessToken,
        page: _bankRequestsPagination.page + 1,
        pageSize: _bankRequestsPagination.pageSize,
      );
      _bankRequests = [..._bankRequests, ...result.items];
      _bankRequestsPagination = result.pagination;
    } on FarmerException catch (e) {
      _bankRequestsError = e.message;
    } catch (e) {
      _bankRequestsError = ErrorSanitizer.sanitize(
        e,
        defaultAction: 'Loading more bank requests',
      );
    } finally {
      _isLoadingMoreBankRequests = false;
      notifyListeners();
    }
  }

  /// Reviews (approve/reject) a bank change request
  Future<bool> reviewBankChangeRequest({
    required String requestId,
    required bool approve,
    String? adminNotes,
  }) async {
    _isSubmitting = true;
    notifyListeners();

    try {
      await repository.reviewBankChangeRequest(
        accessToken: accessToken,
        requestId: requestId,
        approve: approve,
        adminNotes: adminNotes,
      );

      // Invalidate/refresh requests
      await loadBankChangeRequests();
      return true;
    } on FarmerException catch (e) {
      _bankRequestsError = e.message;
      return false;
    } catch (e) {
      _bankRequestsError = ErrorSanitizer.sanitize(
        e,
        defaultAction: 'Reviewing bank change request',
      );
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Partial farmer profile update via PATCH /farmers/{farmer_id} (FEAT-04)
  Future<bool> updateFarmerProfile({
    required String farmerId,
    String? name,
    String? phone,
    String? email,
    String? address,
    double? acresOfLand,
    String? soilType,
    String? irrigationType,
    String? primaryCrop,
    String? secondaryCrop,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = await repository.updateFarmerProfile(
        accessToken: accessToken,
        farmerId: farmerId,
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

      final index = _farmers.indexWhere((f) => f.id == farmerId);
      if (index != -1) {
        _farmers[index] = updated;
      }
      if (_selectedFarmer?.id == farmerId) {
        _selectedFarmer = updated;
        final epoch = _detailEpoch;
        unawaited(_loadFarmerCrops(farmerId, epoch));
      }
      return true;
    } on FarmerException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      _errorMessage = ErrorSanitizer.sanitize(
        e,
        defaultAction: 'Updating farmer profile',
      );
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}
