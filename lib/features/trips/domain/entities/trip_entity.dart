// lib/features/trips/domain/entities/trip_entity.dart
import 'package:equatable/equatable.dart';
import '../../../../core/constants/app_enums.dart';

class TripEntity extends Equatable {
  final String id;
  final String ownerId;
  final String departureCountry;
  final String departureCity;
  final String arrivalCountry;
  final String arrivalCity;
  final DateTime departureDate;
  final String departureTime;
  final double availableWeight;
  final double pricePerKg;
  final String? description;
  final DateTime? requestDeadline;
  final String? dropZone;
  final List<String> acceptedPackageTypes;
  final TripStatus status;
  final DateTime createdAt;

  const TripEntity({
    required this.id,
    required this.ownerId,
    required this.departureCountry,
    required this.departureCity,
    required this.arrivalCountry,
    required this.arrivalCity,
    required this.departureDate,
    required this.departureTime,
    required this.availableWeight,
    required this.pricePerKg,
    this.description,
    this.requestDeadline,
    this.dropZone,
    this.acceptedPackageTypes = const [],
    this.status = TripStatus.active,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [
        id,
        ownerId,
        departureCountry,
        departureCity,
        arrivalCountry,
        arrivalCity,
        departureDate,
        departureTime,
        availableWeight,
        pricePerKg,
        description,
        requestDeadline,
        dropZone,
        acceptedPackageTypes,
        status,
        createdAt,
      ];
}