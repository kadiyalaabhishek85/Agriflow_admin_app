import '../../domain/entities/billing_metrics.dart';
import '../../domain/entities/billing_pagination.dart';
import '../../domain/entities/billing_transaction_item.dart';
import '../../domain/repositories/billing_repository.dart';
import '../datasources/billing_remote_data_source.dart';

/// Implementation of BillingRepository communicating with BillingRemoteDataSource.
class BillingRepositoryImpl implements BillingRepository {
  final BillingRemoteDataSource remoteDataSource;

  BillingRepositoryImpl({required this.remoteDataSource});

  @override
  Future<
    ({
      List<BillingTransactionItem> items,
      BillingPagination pagination,
      BillingMetrics metrics,
    })
  >
  getTransactions({
    required String accessToken,
    int page = 1,
    int pageSize = 20,
    String? search,
    String? referenceType,
    String? direction,
    String? status,
    String? fromDate,
    String? toDate,
    String? sort,
    String? order,
  }) async {
    final result = await remoteDataSource.getTransactions(
      accessToken: accessToken,
      page: page,
      pageSize: pageSize,
      search: search,
      referenceType: referenceType,
      direction: direction,
      status: status,
      fromDate: fromDate,
      toDate: toDate,
      sort: sort,
      order: order,
    );

    final metrics = BillingMetrics.fromTransactions(
      result.items,
      totalCount: result.pagination.total,
    );

    return (
      items: result.items,
      pagination: result.pagination,
      metrics: metrics,
    );
  }

  @override
  Future<BillingTransactionItem> createTransaction({
    required String accessToken,
    required String farmerId,
    required double amount,
    required String direction,
    required String referenceType,
    String? description,
  }) async {
    return await remoteDataSource.createTransaction(
      accessToken: accessToken,
      farmerId: farmerId,
      amount: amount,
      direction: direction,
      referenceType: referenceType,
      description: description,
    );
  }

  @override
  Future<BillingTransactionItem> payTransaction({
    required String accessToken,
    required String transactionId,
    required String paymentMethod,
    String? upiId,
    String? referenceNumber,
    String? paymentProofPath,
    String? description,
  }) async {
    return await remoteDataSource.payTransaction(
      accessToken: accessToken,
      transactionId: transactionId,
      paymentMethod: paymentMethod,
      upiId: upiId,
      referenceNumber: referenceNumber,
      paymentProofPath: paymentProofPath,
      description: description,
    );
  }

  @override
  Future<String> uploadPaymentProof({
    required String accessToken,
    required List<int> fileBytes,
    required String fileName,
    required String contentType,
  }) {
    return remoteDataSource.uploadPaymentProof(
      accessToken: accessToken,
      fileBytes: fileBytes,
      fileName: fileName,
      contentType: contentType,
    );
  }

  @override
  Future<Map<String, ({String name, String phone, String? village})>>
  getFarmerLookup({required String accessToken}) async {
    return await remoteDataSource.getFarmers(accessToken: accessToken);
  }
}
