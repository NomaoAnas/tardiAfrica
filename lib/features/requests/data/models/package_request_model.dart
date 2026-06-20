// lib/features/requests/data/models/package_request_model.dart
import '../../../../core/constants/app_enums.dart';
import '../../domain/entities/package_request_entity.dart';

class PackageRequestModel extends PackageRequestEntity {
  const PackageRequestModel({
    required super.id,
    required super.tripId,
    required super.tripOwnerId,
    required super.senderId,
    required super.weight,
    super.description,
    required super.country,
    required super.city,
    super.neighborhood,
    super.status,
    required super.createdAt,
  });

  factory PackageRequestModel.fromMap(String id, Map<String, dynamic> map) {
    return PackageRequestModel(
      id: id,
      tripId: map['tripId'] as String,
      tripOwnerId: map['tripOwnerId'] as String,
      senderId: map['senderId'] as String,
      weight: (map['weight'] as num).toDouble(),
      description: map['description'] as String?,
      country: map['country'] as String,
      city: map['city'] as String,
      neighborhood: map['neighborhood'] as String?,
      status: RequestStatusX.fromString(map['status'] as String? ?? 'pending'),
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }

  Map<String, dynamic> toCreateMap() {
    return {
      'tripId': tripId,
      'tripOwnerId': tripOwnerId,
      'senderId': senderId,
      'weight': weight,
      'description': description,
      'country': country,
      'city': city,
      'neighborhood': neighborhood,
      'status': status.value,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}