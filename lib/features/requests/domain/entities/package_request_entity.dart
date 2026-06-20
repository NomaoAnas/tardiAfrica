// lib/features/requests/domain/entities/package_request_entity.dart
import 'package:equatable/equatable.dart';
import '../../../../core/constants/app_enums.dart';

class PackageRequestEntity extends Equatable {
  final String id;
  final String tripId;
  final String tripOwnerId;
  final String senderId;
  final double weight;
  final String? description;
  final String country;
  final String city;
  final String? neighborhood;
  final RequestStatus status;
  final DateTime createdAt;

  const PackageRequestEntity({
    required this.id,
    required this.tripId,
    required this.tripOwnerId,
    required this.senderId,
    required this.weight,
    this.description,
    required this.country,
    required this.city,
    this.neighborhood,
    this.status = RequestStatus.pending,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [
        id,
        tripId,
        tripOwnerId,
        senderId,
        weight,
        description,
        country,
        city,
        neighborhood,
        status,
        createdAt,
      ];
}