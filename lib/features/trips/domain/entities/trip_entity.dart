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
  final String currency; // ✅ AJOUTÉ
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
    required this.currency, // ✅ AJOUTÉ
    this.description,
    this.requestDeadline,
    this.dropZone,
    this.acceptedPackageTypes = const [],
    this.status = TripStatus.active,
    required this.createdAt,
  });

  /// Crée une copie de l'entité avec des champs modifiés
  TripEntity copyWith({
    String? id,
    String? ownerId,
    String? departureCountry,
    String? departureCity,
    String? arrivalCountry,
    String? arrivalCity,
    DateTime? departureDate,
    String? departureTime,
    double? availableWeight,
    double? pricePerKg,
    String? currency, // ✅ AJOUTÉ
    String? description,
    DateTime? requestDeadline,
    String? dropZone,
    List<String>? acceptedPackageTypes,
    TripStatus? status,
    DateTime? createdAt,
  }) {
    return TripEntity(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      departureCountry: departureCountry ?? this.departureCountry,
      departureCity: departureCity ?? this.departureCity,
      arrivalCountry: arrivalCountry ?? this.arrivalCountry,
      arrivalCity: arrivalCity ?? this.arrivalCity,
      departureDate: departureDate ?? this.departureDate,
      departureTime: departureTime ?? this.departureTime,
      availableWeight: availableWeight ?? this.availableWeight,
      pricePerKg: pricePerKg ?? this.pricePerKg,
      currency: currency ?? this.currency, // ✅ AJOUTÉ
      description: description ?? this.description,
      requestDeadline: requestDeadline ?? this.requestDeadline,
      dropZone: dropZone ?? this.dropZone,
      acceptedPackageTypes: acceptedPackageTypes ?? this.acceptedPackageTypes,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }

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
        currency, // ✅ AJOUTÉ
        description,
        requestDeadline,
        dropZone,
        acceptedPackageTypes,
        status,
        createdAt,
      ];
}