import 'package:flutter/foundation.dart';
import 'bank_change_request_item.dart';

/// Filter sections displayed at the bottom of [FarmerDetailSheet].
enum FarmerDetailSection {
  summary('Summary'),
  agriculture('Agriculture'),
  documents('Documents'),
  transactions('Transactions'),
  bank('Bank Details');

  final String label;
  const FarmerDetailSection(this.label);
}

@immutable
class FarmerCropRecord {
  final String id;
  final String farmerId;
  final String cropType;
  final String acres;
  final String sowingDate;
  final String? harvestDate;
  final String status;
  final int currentMonth;
  final DateTime createdAt;

  const FarmerCropRecord({
    required this.id,
    required this.farmerId,
    required this.cropType,
    required this.acres,
    required this.sowingDate,
    this.harvestDate,
    required this.status,
    required this.currentMonth,
    required this.createdAt,
  });

  factory FarmerCropRecord.fromJson(Map<String, dynamic> json) {
    return FarmerCropRecord(
      id: json['id']?.toString() ?? '',
      farmerId: json['farmer_id']?.toString() ?? '',
      cropType: json['crop_type']?.toString() ?? '',
      acres: (json['acres'] ?? '0').toString(),
      sowingDate: json['sowing_date']?.toString() ?? '',
      harvestDate: json['harvest_date']?.toString(),
      status: (json['status']?.toString() ?? 'active').toLowerCase(),
      currentMonth: (json['current_month'] as num?)?.toInt() ?? 1,
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

@immutable
class FarmerDocumentRecord {
  final String id;
  final String farmerId;
  final String documentType;
  final String objectPath;
  final String? url;
  final String contentType;
  final int sizeBytes;
  final DateTime createdAt;

  const FarmerDocumentRecord({
    required this.id,
    required this.farmerId,
    required this.documentType,
    required this.objectPath,
    this.url,
    required this.contentType,
    required this.sizeBytes,
    required this.createdAt,
  });

  factory FarmerDocumentRecord.fromJson(Map<String, dynamic> json) {
    return FarmerDocumentRecord(
      id: json['id']?.toString() ?? '',
      farmerId: json['farmer_id']?.toString() ?? '',
      documentType: json['document_type']?.toString() ?? 'document',
      objectPath: json['object_path']?.toString() ?? '',
      url: json['url']?.toString(),
      contentType: json['content_type']?.toString() ?? 'application/octet-stream',
      sizeBytes: (json['size_bytes'] as num?)?.toInt() ?? 0,
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  String get displayType {
    switch (documentType.toLowerCase()) {
      case 'aadhaar':
        return 'Aadhaar Card';
      case 'passbook':
      case 'bank_passbook':
        return 'Bank Passbook';
      case 'land':
      case 'land_ownership':
        return 'Land Ownership';
      case 'avatar':
      case 'profile_photo':
        return 'Profile Photo';
      default:
        return documentType
            .replaceAll('_', ' ')
            .split(' ')
            .where((s) => s.isNotEmpty)
            .map((s) => '${s[0].toUpperCase()}${s.substring(1)}')
            .join(' ');
    }
  }

  String get formattedSize {
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }
}

@immutable
class FarmerTransactionRecord {
  final String id;
  final String referenceType;
  final String? referenceId;
  final String farmerId;
  final String amount;
  final String direction;
  final String status;
  final String? description;
  final String? invoiceNumber;
  final DateTime createdAt;

  const FarmerTransactionRecord({
    required this.id,
    required this.referenceType,
    this.referenceId,
    required this.farmerId,
    required this.amount,
    required this.direction,
    required this.status,
    this.description,
    this.invoiceNumber,
    required this.createdAt,
  });

  factory FarmerTransactionRecord.fromJson(Map<String, dynamic> json) {
    return FarmerTransactionRecord(
      id: json['id']?.toString() ?? '',
      referenceType: json['reference_type']?.toString() ?? 'transaction',
      referenceId: json['reference_id']?.toString(),
      farmerId: json['farmer_id']?.toString() ?? '',
      amount: (json['amount'] ?? '0').toString(),
      direction: (json['direction']?.toString() ?? 'debit').toLowerCase(),
      status: (json['status']?.toString() ?? 'pending').toLowerCase(),
      description: json['description']?.toString(),
      invoiceNumber: json['invoice_number']?.toString(),
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  bool get isCredit => direction == 'credit';
  double get amountNumeric => double.tryParse(amount) ?? 0.0;
}

@immutable
class FarmerBankRevealRecord {
  final String farmerId;
  final String? accountHolderName;
  final String? bankName;
  final String? accountNumber;
  final String? ifscCode;
  final String? branchName;
  final String? upiId;
  final String? aadhaarNumber;

  const FarmerBankRevealRecord({
    required this.farmerId,
    this.accountHolderName,
    this.bankName,
    this.accountNumber,
    this.ifscCode,
    this.branchName,
    this.upiId,
    this.aadhaarNumber,
  });

  factory FarmerBankRevealRecord.fromJson(Map<String, dynamic> json) {
    return FarmerBankRevealRecord(
      farmerId: json['farmer_id']?.toString() ?? '',
      accountHolderName: json['account_holder_name']?.toString(),
      bankName: json['bank_name']?.toString(),
      accountNumber: json['account_number']?.toString(),
      ifscCode: json['ifsc_code']?.toString(),
      branchName: json['branch_name']?.toString(),
      upiId: json['upi_id']?.toString(),
      aadhaarNumber: json['aadhaar_number']?.toString(),
    );
  }
}

/// Snapshot of sub-section details loaded for the active farmer in [FarmerDetailSheet].
@immutable
class FarmerDetailExtrasState {
  final List<FarmerCropRecord> crops;
  final bool isLoadingCrops;
  final String? cropsError;

  final List<FarmerDocumentRecord> documents;
  final bool isLoadingDocuments;
  final String? documentsError;

  final List<FarmerTransactionRecord> transactions;
  final bool isLoadingTransactions;
  final String? transactionsError;

  final FarmerBankRevealRecord? bankDetails;
  final bool isLoadingBankDetails;
  final String? bankDetailsError;
  final bool bankDetailsForbidden;

  final List<BankChangeRequestItem> bankChangeRequests;
  final bool isLoadingBankRequests;

  const FarmerDetailExtrasState({
    this.crops = const [],
    this.isLoadingCrops = false,
    this.cropsError,
    this.documents = const [],
    this.isLoadingDocuments = false,
    this.documentsError,
    this.transactions = const [],
    this.isLoadingTransactions = false,
    this.transactionsError,
    this.bankDetails,
    this.isLoadingBankDetails = false,
    this.bankDetailsError,
    this.bankDetailsForbidden = false,
    this.bankChangeRequests = const [],
    this.isLoadingBankRequests = false,
  });
}
