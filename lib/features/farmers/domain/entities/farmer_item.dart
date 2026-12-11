import 'package:agriflow_admin/core/utils/app_initials.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'farmer_profile_item.dart';

@immutable
class ProfileChangeFieldDiff {
  final String field;
  final String label;
  final String? currentValue;
  final String? requestedValue;
  final String? changeType;
  final bool sensitive;

  const ProfileChangeFieldDiff({
    required this.field,
    required this.label,
    this.currentValue,
    this.requestedValue,
    this.changeType,
    this.sensitive = false,
  });

  factory ProfileChangeFieldDiff.fromJson(Map<String, dynamic> json) {
    return ProfileChangeFieldDiff(
      field: json['field'] as String? ?? '',
      label: json['label'] as String? ?? '',
      currentValue: (json['current'] ?? json['current_value'])?.toString(),
      requestedValue: (json['requested'] ?? json['requested_value'])?.toString(),
      changeType: json['change_type'] as String?,
      sensitive: json['sensitive'] == true,
    );
  }
}

@immutable
class PendingProfileChangeRequest {
  final String id;
  final String farmerId;
  final List<ProfileChangeFieldDiff> diffs;
  final String status;
  final DateTime requestedAt;

  const PendingProfileChangeRequest({
    required this.id,
    required this.farmerId,
    required this.diffs,
    required this.status,
    required this.requestedAt,
  });

  factory PendingProfileChangeRequest.fromJson(Map<String, dynamic> json) {
    final rawDiffs = json['diffs'] as List<dynamic>? ?? const [];
    return PendingProfileChangeRequest(
      id: json['id'] as String? ?? '',
      farmerId: json['farmer_id'] as String? ?? '',
      diffs: rawDiffs
          .whereType<Map<String, dynamic>>()
          .map(ProfileChangeFieldDiff.fromJson)
          .toList(),
      status: (json['status'] as String? ?? 'pending').toLowerCase(),
      requestedAt: json['requested_at'] != null
          ? DateTime.tryParse(json['requested_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

/// Domain entity representing a Farmer from FastAPI backend.
/// Strictly models `FarmerAdminView` from `/api/v1/farmers`.
@immutable
class FarmerItem {
  final String id;
  final String name;
  final String phone;
  final String? email;
  final String status; // 'pending', 'active', 'rejected', 'suspended'
  final DateTime createdAt;
  final FarmerProfileItem? profile;
  final PendingProfileChangeRequest? pendingProfileRequest;

  const FarmerItem({
    required this.id,
    required this.name,
    required this.phone,
    this.email,
    required this.status,
    required this.createdAt,
    this.profile,
    this.pendingProfileRequest,
  });

  factory FarmerItem.fromJson(Map<String, dynamic> json) {
    FarmerProfileItem? profile;
    if (json['farmer_profile'] != null &&
        json['farmer_profile'] is Map<String, dynamic>) {
      profile = FarmerProfileItem.fromJson(
        json['farmer_profile'] as Map<String, dynamic>,
      );
    }

    PendingProfileChangeRequest? pendingProfileRequest;
    if (json['pending_profile_request'] != null &&
        json['pending_profile_request'] is Map<String, dynamic>) {
      pendingProfileRequest = PendingProfileChangeRequest.fromJson(
        json['pending_profile_request'] as Map<String, dynamic>,
      );
    }

    return FarmerItem(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      email: json['email'] as String?,
      status: (json['status'] as String? ?? 'pending').toLowerCase(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      profile: profile,
      pendingProfileRequest: pendingProfileRequest,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'email': email,
      'status': status,
      'created_at': createdAt.toIso8601String(),
      'farmer_profile': profile?.toJson(),
    };
  }

  FarmerItem copyWith({
    String? id,
    String? name,
    String? phone,
    String? email,
    String? status,
    DateTime? createdAt,
    FarmerProfileItem? profile,
    PendingProfileChangeRequest? pendingProfileRequest,
  }) {
    return FarmerItem(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      profile: profile ?? this.profile,
      pendingProfileRequest:
          pendingProfileRequest ?? this.pendingProfileRequest,
    );
  }

  /// Calculates avatar initials (e.g. "Ramulu Naik" -> "RN", "Suresh" -> "S")
  String get initials => AppInitials.of(name);

  /// Returns land acreage string, fallback to profile or '0'
  String get landAcres => profile?.acresOfLand ?? '0';

  String get landAcresDisplay => '$landAcres acres';

  String get villageOrAddress => profile?.address?.trim() ?? '';

  String get formattedJoinedDate {
    return DateFormat('dd MMM yyyy').format(createdAt);
  }

  bool get isActive => status == 'active';
  bool get isPending => status == 'pending';
  bool get isRejected => status == 'rejected';
  bool get isSuspended => status == 'suspended';
}
