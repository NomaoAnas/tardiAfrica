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
    required super.currency,
    super.description,
    super.requestDeadline,
    super.dropZone,
    super.acceptedPackageTypes,
    super.status,
    required super.createdAt,
  });

  /// L'API Node renvoie l'identifiant dans le corps du document (`id`), là où
  /// Appwrite le fournissait à part (`$id`).
  factory TripModel.fromJson(Map<String, dynamic> json) {
    return TripModel(
      id: json['id'] as String,
      ownerId: json['ownerId'] as String,
      departureCountry: json['departureCountry'] as String,
      departureCity: json['departureCity'] as String,
      arrivalCountry: json['arrivalCountry'] as String,
      arrivalCity: json['arrivalCity'] as String,
      departureDate: DateTime.parse(json['departureDate'] as String),
      departureTime: json['departureTime'] as String,
      availableWeight: (json['availableWeight'] as num).toDouble(),
      pricePerKg: (json['pricePerKg'] as num).toDouble(),
      currency: json['currency'] as String? ?? 'FCFA',
      description: json['description'] as String?,
      requestDeadline: json['requestDeadline'] != null
          ? DateTime.parse(json['requestDeadline'] as String)
          : null,
      dropZone: json['dropZone'] as String?,
      acceptedPackageTypes:
          (json['acceptedPackageTypes'] as List?)?.map((e) => e.toString()).toList() ?? const [],
      status: TripStatusX.fromString(json['status'] as String? ?? 'active'),
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  Map<String, dynamic> toCreateMap() {
    return {
      'departureCountry': departureCountry,
      'departureCity': departureCity,
      'arrivalCountry': arrivalCountry,
      'arrivalCity': arrivalCity,
      'departureDate': departureDate.toIso8601String(),
      'departureTime': departureTime,
      'availableWeight': availableWeight,
      'pricePerKg': pricePerKg,
      'currency': currency,
      'description': description,
      'requestDeadline': requestDeadline?.toIso8601String(),
      'dropZone': dropZone,
      'acceptedPackageTypes': acceptedPackageTypes,
    };
  }

  /// Champs modifiables d'un voyage existant. Les valeurs nulles sont omises
  /// pour ne pas écraser des données côté serveur.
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
      'currency': currency,
      'status': status.value,
    };

    if (description != null) map['description'] = description;
    if (requestDeadline != null) map['requestDeadline'] = requestDeadline!.toIso8601String();
    if (dropZone != null) map['dropZone'] = dropZone;
    if (acceptedPackageTypes.isNotEmpty) map['acceptedPackageTypes'] = acceptedPackageTypes;

    return map;
  }
}
