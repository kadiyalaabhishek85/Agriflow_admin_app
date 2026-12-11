import '../../domain/entities/bank_change_request_item.dart';
import '../../domain/entities/farmer_detail_extras.dart';
import '../../domain/entities/farmer_exception.dart';
import '../../domain/entities/farmer_item.dart';
import '../../domain/entities/farmer_pagination.dart';
import '../../domain/repositories/farmer_repository.dart';
import '../datasources/farmer_remote_data_source.dart';

/// Concrete implementation of [FarmerRepository].
class FarmerRepositoryImpl implements FarmerRepository {
  final FarmerRemoteDataSource remoteDataSource;
  final Map<String, ({String name, String phone, String? village})>
  _farmersCache = {};

  FarmerRepositoryImpl({required this.remoteDataSource});

  @override
  Future<({List<FarmerItem> items, FarmerPagination pagination})> getFarmers({
    required String accessToken,
    int page = 1,
    int pageSize = 20,
    String? search,
    String? status,
    String sort = 'created_at',
    String order = 'desc',
  }) async {
    final result = await remoteDataSource.getFarmers(
      accessToken: accessToken,
      page: page,
      pageSize: pageSize,
      search: search,
      status: status,
      sort: sort,
      order: order,
    );

    // Update lookup cache
    for (final farmer in result.items) {
      _farmersCache[farmer.id] = (
        name: farmer.name,
        phone: farmer.phone,
        village: farmer.villageOrAddress.isNotEmpty
            ? farmer.villageOrAddress
            : null,
      );
    }

    return result;
  }

  @override
  Future<FarmerItem> getFarmerDetail({
    required String accessToken,
    required String farmerId,
  }) async {
    final item = await remoteDataSource.getFarmerDetail(
      accessToken: accessToken,
      farmerId: farmerId,
    );
    _farmersCache[item.id] = (
      name: item.name,
      phone: item.phone,
      village: item.villageOrAddress.isNotEmpty ? item.villageOrAddress : null,
    );
    return item;
  }

  @override
  Future<FarmerItem> setFarmerApproval({
    required String accessToken,
    required String farmerId,
    required String status,
  }) async {
    return await remoteDataSource.setFarmerApproval(
      accessToken: accessToken,
      farmerId: farmerId,
      status: status,
    );
  }

  @override
  Future<FarmerItem> updateFarmerProfile({
    required String accessToken,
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
    final item = await remoteDataSource.updateFarmerProfile(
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
    _farmersCache[item.id] = (
      name: item.name,
      phone: item.phone,
      village: item.villageOrAddress.isNotEmpty ? item.villageOrAddress : null,
    );
    return item;
  }

  @override
  Future<void> reviewProfileChangeRequest({
    required String accessToken,
    required String requestId,
    required bool approve,
    String? adminNotes,
  }) async {
    return await remoteDataSource.reviewProfileChangeRequest(
      accessToken: accessToken,
      requestId: requestId,
      approve: approve,
      adminNotes: adminNotes,
    );
  }

  @override
  Future<FarmerItem> createFarmer({
    required String accessToken,
    required String name,
    required String phone,
    required String password,
    String? email,
    String? address,
    double? acresOfLand,
    String? cropAddress,
  }) async {
    return await remoteDataSource.createFarmer(
      accessToken: accessToken,
      name: name,
      phone: phone,
      password: password,
      email: email,
      address: address,
      acresOfLand: acresOfLand,
      cropAddress: cropAddress,
    );
  }

  @override
  Future<({List<BankChangeRequestItem> items, FarmerPagination pagination})>
  getBankChangeRequests({
    required String accessToken,
    int page = 1,
    int pageSize = 20,
    String? search,
    String? status,
    String sort = 'created_at',
    String order = 'desc',
  }) async {
    // Warm the farmer lookup first so enrichment never races the cache (flutter-03 rec 8)
    await getFarmerLookup(accessToken: accessToken);

    final result = await remoteDataSource.getBankChangeRequests(
      accessToken: accessToken,
      page: page,
      pageSize: pageSize,
      search: search,
      status: status,
      sort: sort,
      order: order,
    );

    // Enrich bank requests with farmer name/phone if available
    final enrichedItems = result.items.map((req) {
      final lookup = _farmersCache[req.farmerId];
      if (lookup != null) {
        return req.copyWithEnrichment(
          farmerName: lookup.name,
          farmerPhone: lookup.phone,
        );
      }
      return req;
    }).toList();

    return (items: enrichedItems, pagination: result.pagination);
  }

  @override
  Future<BankChangeRequestItem> getBankChangeRequestById({
    required String accessToken,
    required String requestId,
  }) async {
    await getFarmerLookup(accessToken: accessToken);
    final remote = remoteDataSource;
    late final BankChangeRequestItem req;
    if (remote is FastApiFarmerRemoteDataSource) {
      req = await remote.getBankChangeRequestById(
        accessToken: accessToken,
        requestId: requestId,
      );
    } else {
      final list = await remote.getBankChangeRequests(
        accessToken: accessToken,
        page: 1,
        pageSize: 100,
      );
      req = list.items.firstWhere(
        (r) => r.id == requestId,
        orElse: () => throw const FarmerNotFoundException(
          message: 'Bank change request not found.',
        ),
      );
    }
    final lookup = _farmersCache[req.farmerId];
    if (lookup != null) {
      return req.copyWithEnrichment(
        farmerName: lookup.name,
        farmerPhone: lookup.phone,
      );
    }
    return req;
  }

  @override
  Future<void> reviewBankChangeRequest({
    required String accessToken,
    required String requestId,
    required bool approve,
    String? adminNotes,
  }) async {
    return await remoteDataSource.reviewBankChangeRequest(
      accessToken: accessToken,
      requestId: requestId,
      approve: approve,
      adminNotes: adminNotes,
    );
  }

  @override
  Future<Map<String, ({String name, String phone, String? village})>>
  getFarmerLookup({required String accessToken}) async {
    if (_farmersCache.isNotEmpty) {
      return _farmersCache;
    }

    try {
      final result = await remoteDataSource.getFarmers(
        accessToken: accessToken,
        page: 1,
        pageSize: 100,
      );
      for (final farmer in result.items) {
        _farmersCache[farmer.id] = (
          name: farmer.name,
          phone: farmer.phone,
          village: farmer.villageOrAddress.isNotEmpty
              ? farmer.villageOrAddress
              : null,
        );
      }
    } catch (_) {
      // Lookup error should not crash callers
    }
    return _farmersCache;
  }

  @override
  Future<List<FarmerCropRecord>> getFarmerCrops({
    required String accessToken,
    required String farmerId,
  }) => remoteDataSource.getFarmerCrops(
    accessToken: accessToken,
    farmerId: farmerId,
  );

  @override
  Future<List<FarmerDocumentRecord>> getFarmerDocuments({
    required String accessToken,
    required String farmerId,
  }) => remoteDataSource.getFarmerDocuments(
    accessToken: accessToken,
    farmerId: farmerId,
  );

  @override
  Future<List<FarmerTransactionRecord>> getFarmerTransactions({
    required String accessToken,
    required String farmerId,
    String? search,
  }) => remoteDataSource.getFarmerTransactions(
    accessToken: accessToken,
    farmerId: farmerId,
    search: search,
  );

  @override
  Future<FarmerBankRevealRecord> getFarmerBankDetails({
    required String accessToken,
    required String farmerId,
  }) => remoteDataSource.getFarmerBankDetails(
    accessToken: accessToken,
    farmerId: farmerId,
  );

  @override
  Future<FarmerDocumentRecord> uploadFarmerDocument({
    required String accessToken,
    required String farmerId,
    required String docType,
    required List<int> fileBytes,
    required String fileName,
    String contentType = 'image/jpeg',
  }) => remoteDataSource.uploadFarmerDocument(
    accessToken: accessToken,
    farmerId: farmerId,
    docType: docType,
    fileBytes: fileBytes,
    fileName: fileName,
    contentType: contentType,
  );
}
