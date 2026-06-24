// lib/features/trips/data/models/trip_model.dart
import '../../../../core/constants/app_enums.dart';
import '../../domain/entities/trip_entity.dart';

class TripModel extends TripEntity {
  const TripModel({
    required super.id,
    required super.ownerId,
    required super.departureCountry,
    required super.departureCity,
    required super.arrivalCountry,
    required super.arrivalCity,
    required super.departureDate,
    required super.departureTime,
    required super.availableWeight,
    required super.pricePerKg,
    required super.currency, // ✅ AJOUTÉ
    super.description,
    super.requestDeadline,
    super.dropZone,
    super.acceptedPackageTypes,
    super.status,
    required super.createdAt,
  });

  factory TripModel.fromMap(String id, Map<String, dynamic> map) {
    return TripModel(
      id: id,
      ownerId: map['ownerId'] as String,
      departureCountry: map['departureCountry'] as String,
      departureCity: map['departureCity'] as String,
      arrivalCountry: map['arrivalCountry'] as String,
      arrivalCity: map['arrivalCity'] as String,
      departureDate: DateTime.parse(map['departureDate'] as String),
      departureTime: map['departureTime'] as String,
      availableWeight: (map['availableWeight'] as num).toDouble(),
      pricePerKg: (map['pricePerKg'] as num).toDouble(),
      currency: map['currency'] as String? ?? 'FCFA', // ✅ AJOUTÉ avec valeur par défaut
      description: map['description'] as String?,
      requestDeadline: map['requestDeadline'] != null
          ? DateTime.parse(map['requestDeadline'] as String)
          : null,
      dropZone: map['dropZone'] as String?,
      acceptedPackageTypes: (map['acceptedPackageTypes'] as List?)?.map((e) => e.toString()).toList() ?? [],
      status: TripStatusX.fromString(map['status'] as String? ?? 'active'),
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }

  Map<String, dynamic> toCreateMap() {
    return {
      'ownerId': ownerId,
      'departureCountry': departureCountry,
      'departureCity': departureCity,
      'arrivalCountry': arrivalCountry,
      'arrivalCity': arrivalCity,
      'departureDate': departureDate.toIso8601String(),
      'departureTime': departureTime,
      'availableWeight': availableWeight,
      'pricePerKg': pricePerKg,
      'currency': currency, // ✅ AJOUTÉ
      'description': description,
      'requestDeadline': requestDeadline?.toIso8601String(),
      'dropZone': dropZone,
      'acceptedPackageTypes': acceptedPackageTypes,
      'status': status.value,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  /// Convertit en Map pour la mise à jour (ne modifie que les champs non null)
  Map<String, dynamic> toUpdateMap() {
    final map = <String, dynamic>{
      'departureCountry': departureCountry,
      'departureCity': departureCity,
      'arrivalCountry': arrivalCountry,
      'arrivalCity': arrivalCity,
      'departureDate': departureDate.toIso8601String(),
      'departureTime': departureTime,
      'availableWeight': availableWeight,
      'pricePerKg': pricePerKg,
      'currency': currency, // ✅ AJOUTÉ
      'status': status.value,
    };

    if (description != null) map['description'] = description;
    if (requestDeadline != null) map['requestDeadline'] = requestDeadline!.toIso8601String();
    if (dropZone != null) map['dropZone'] = dropZone;
    if (acceptedPackageTypes.isNotEmpty) map['acceptedPackageTypes'] = acceptedPackageTypes;

    return map;
  }
}