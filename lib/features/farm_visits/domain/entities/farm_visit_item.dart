import 'package:agriflow_admin/core/utils/app_initials.dart';

/// Represents a single Farm Visit item with strict separation between
/// backend-native fields (`FarmVisitPublic`) and enriched display fields.
class FarmVisitItem {
  // -------------------------------------------------------------
  // Backend-Native Fields (strictly matching FarmVisitPublic schema)
  // -------------------------------------------------------------
  final String id;
  final String cropId;
  final String farmerId;
  final String? staffId;
  final int visitMonth;
  final String? scheduledDate; // YYYY-MM-DD
  final String? rescheduledDate; // YYYY-MM-DD (tracked after reschedule)
  final String? actualDate; // YYYY-MM-DD
  final String status; // scheduled | pending_review | completed | cancelled
  final String? verifiedAcres;
  final String? report;
  final String? imageUrl;
  final String? visitLocationField;

  // -------------------------------------------------------------
  // Enriched Display Fields (resolved via relationship lookups)
  // -------------------------------------------------------------
  final String? enrichedFarmerName;
  final String? enrichedFarmerPhone;
  final String? enrichedFarmerVillage;
  final String? enrichedCropName;
  final String? enrichedCropAcres;
  final String? enrichedStaffName;

  const FarmVisitItem({
    required this.id,
    required this.cropId,
    required this.farmerId,
    this.staffId,
    required this.visitMonth,
    this.scheduledDate,
    this.rescheduledDate,
    this.actualDate,
    required this.status,
    this.verifiedAcres,
    this.report,
    this.imageUrl,
    this.visitLocationField,
    this.enrichedFarmerName,
    this.enrichedFarmerPhone,
    this.enrichedFarmerVillage,
    this.enrichedCropName,
    this.enrichedCropAcres,
    this.enrichedStaffName,
  });

  /// Factory strictly parsing backend JSON
  factory FarmVisitItem.fromJson(Map<String, dynamic> json) {
    return FarmVisitItem(
      id: (json['id'] ?? '').toString(),
      cropId: (json['crop_id'] ?? '').toString(),
      farmerId: (json['farmer_id'] ?? '').toString(),
      staffId: json['staff_id']?.toString(),
      visitMonth: json['visit_month'] is num
          ? (json['visit_month'] as num).toInt()
          : int.tryParse(json['visit_month']?.toString() ?? '1') ?? 1,
      scheduledDate: json['scheduled_date']?.toString(),
      actualDate: json['actual_date']?.toString(),
      status: (json['status'] ?? 'scheduled').toString().toLowerCase(),
      verifiedAcres: json['verified_acres']?.toString(),
      report: json['report']?.toString(),
      imageUrl: (json['image_url'] ?? json['photo_url'] ?? json['image_path'])
          ?.toString(),
      visitLocationField:
          (json['visit_location'] ?? json['location'])?.toString(),
    );
  }

  /// Create a copy with enriched display metadata
  FarmVisitItem copyWithEnrichment({
    String? farmerName,
    String? farmerPhone,
    String? farmerVillage,
    String? cropName,
    String? cropAcres,
    String? staffName,
    String? rescheduledDate,
  }) {
    return FarmVisitItem(
      id: id,
      cropId: cropId,
      farmerId: farmerId,
      staffId: staffId,
      visitMonth: visitMonth,
      scheduledDate: scheduledDate,
      rescheduledDate: rescheduledDate ?? this.rescheduledDate,
      actualDate: actualDate,
      status: status,
      verifiedAcres: verifiedAcres,
      report: report,
      imageUrl: imageUrl,
      visitLocationField: visitLocationField,
      enrichedFarmerName: farmerName ?? enrichedFarmerName,
      enrichedFarmerPhone: farmerPhone ?? enrichedFarmerPhone,
      enrichedFarmerVillage: farmerVillage ?? enrichedFarmerVillage,
      enrichedCropName: cropName ?? enrichedCropName,
      enrichedCropAcres: cropAcres ?? enrichedCropAcres,
      enrichedStaffName: staffName ?? enrichedStaffName,
    );
  }

  /// Display farmer name with fallback to short ID
  String get displayFarmerName {
    if (enrichedFarmerName != null && enrichedFarmerName!.trim().isNotEmpty) {
      return enrichedFarmerName!;
    }
    final shortId = farmerId.length > 8 ? farmerId.substring(0, 8) : farmerId;
    return 'Farmer #$shortId';
  }

  /// Display crop name with fallback
  String get displayCropName {
    if (enrichedCropName != null && enrichedCropName!.trim().isNotEmpty) {
      return enrichedCropName!;
    }
    final shortId = cropId.length > 8 ? cropId.substring(0, 8) : cropId;
    return 'Crop #$shortId';
  }

  /// Display officer/staff name with fallback
  String get displayStaffName {
    if (enrichedStaffName != null && enrichedStaffName!.trim().isNotEmpty) {
      return enrichedStaffName!;
    }
    return staffId != null && staffId!.isNotEmpty
        ? 'Officer Assigned'
        : 'Unassigned';
  }

  /// Display location/village with fallback
  String get displayVillage {
    if (enrichedFarmerVillage != null &&
        enrichedFarmerVillage!.trim().isNotEmpty) {
      return enrichedFarmerVillage!;
    }
    return 'Main Village';
  }

  /// Farmers initials for avatar
  String get farmerInitials => AppInitials.of(enrichedFarmerName);

  /// Whether this visit is currently editable (scheduled or pending_review)
  bool get isEditable => status == 'scheduled' || status == 'pending_review';

  /// Whether this visit is completed
  bool get isCompleted => status == 'completed';

  /// Whether this visit is cancelled
  bool get isCancelled => status == 'cancelled';

  /// Extracts the field photo URL from `imageUrl` or report string if present
  String? get fieldPhotoUrl {
    if (imageUrl != null && imageUrl!.trim().isNotEmpty) {
      return imageUrl!.trim();
    }
    if (report == null || report!.trim().isEmpty) return null;
    final photoRegex = RegExp(
      r'\[Field Photo\]:\s*(https?://[^\s]+)',
      caseSensitive: false,
    );
    final match = photoRegex.firstMatch(report!);
    if (match != null) {
      return match.group(1)?.trim();
    }
    // Direct standalone URL check
    final standaloneUrlRegex = RegExp(
      r'^https?://[^\s]+$',
      caseSensitive: false,
    );
    if (standaloneUrlRegex.hasMatch(report!.trim())) {
      return report!.trim();
    }
    return null;
  }

  bool get hasExpiredFieldPhoto {
    final url = fieldPhotoUrl;
    if (url == null) return false;

    final query = Uri.tryParse(url)?.queryParameters;
    if (query == null) return false;

    final date = query['X-Amz-Date'];
    final expiresIn = int.tryParse(query['X-Amz-Expires'] ?? '');
    if (date == null || expiresIn == null) return false;

    final match = RegExp(
      r'^(\d{4})(\d{2})(\d{2})T(\d{2})(\d{2})(\d{2})Z$',
    ).firstMatch(date);
    if (match == null) return false;

    final signedAt = DateTime.utc(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
      int.parse(match.group(4)!),
      int.parse(match.group(5)!),
      int.parse(match.group(6)!),
    );
    return DateTime.now().toUtc().isAfter(
      signedAt.add(Duration(seconds: expiresIn)),
    );
  }

  /// Extracts the captured GPS visit location from report string or API field
  String? get visitLocation {
    if (report != null && report!.trim().isNotEmpty) {
      final locationRegex = RegExp(
        r'\[Visit Location\]:\s*([^\r\n]+)',
        caseSensitive: false,
      );
      final match = locationRegex.firstMatch(report!);
      final value = match?.group(1)?.trim();
      if (value != null && value.isNotEmpty) return value;
    }
    if (visitLocationField != null && visitLocationField!.trim().isNotEmpty) {
      return visitLocationField!.trim();
    }
    if (isCompleted &&
        enrichedFarmerVillage != null &&
        enrichedFarmerVillage!.trim().isNotEmpty) {
      return enrichedFarmerVillage!.trim();
    }
    return null;
  }

  /// Cleaned report text excluding internal [Field Photo] and [Visit Location] markers
  String? get cleanReportNotes {
    if (report == null || report!.trim().isEmpty) return null;
    final photoRegex = RegExp(
      r'\[Field Photo\]:\s*https?://[^\s]+',
      caseSensitive: false,
    );
    final locationRegex = RegExp(
      r'\[Visit Location\]:\s*[^\r\n]+',
      caseSensitive: false,
    );
    final cleaned = report!
        .replaceAll(photoRegex, '')
        .replaceAll(locationRegex, '')
        .trim();
    if (cleaned.isEmpty) return null;
    final standaloneUrlRegex = RegExp(
      r'^https?://[^\s]+$',
      caseSensitive: false,
    );
    if (standaloneUrlRegex.hasMatch(cleaned)) return null;
    return cleaned;
  }
}
