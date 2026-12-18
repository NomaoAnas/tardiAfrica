// lib/features/requests/data/models/package_request_model.dart
import '../../../../core/constants/app_enums.dart';
import '../../../../core/entities/user_summary.dart';
import '../../domain/entities/package_request_entity.dart';

class PackageRequestModel extends PackageRequestEntity {
  const PackageRequestModel({
    required super.id,
    super.reference,
    required super.tripId,
    required super.tripOwnerId,
    required super.senderId,
    required super.weight,
    super.description,
    required super.country,
    required super.city,
    super.neighborhood,
    super.recipientName,
    super.recipientPhone,
    super.pricePerKg,
    super.currency,
    super.totalPrice,
    super.status,
    super.events,
    super.deliveryCode,
    super.trip,
    super.sender,
    super.traveler,
    required super.createdAt,
    super.updatedAt,
  });

  factory PackageRequestModel.fromJson(Map<String, dynamic> json) {
    return PackageRequestModel(
      id: json['id'] as String,
      reference: json['reference'] as String?,
      tripId: json['tripId'] as String,
      tripOwnerId: json['tripOwnerId'] as String,
      senderId: json['senderId'] as String,
      weight: (json['weight'] as num).toDouble(),
      description: json['description'] as String?,
      country: json['country'] as String,
      city: json['city'] as String,
      neighborhood: json['neighborhood'] as String?,
      recipientName: json['recipientName'] as String?,
      recipientPhone: json['recipientPhone'] as String?,
      pricePerKg: (json['pricePerKg'] as num?)?.toDouble() ?? 0,
      currency: json['currency'] as String? ?? 'FCFA',
      totalPrice: (json['totalPrice'] as num?)?.toDouble() ?? 0,
      status: RequestStatusX.fromString(json['status'] as String? ?? 'pending'),
      events: [
        for (final raw in (json['events'] as List?) ?? const [])
          if (raw is Map<String, dynamic>)
            RequestEvent(
              status: RequestStatusX.fromString(raw['status'] as String? ?? 'pending'),
              at: DateTime.parse(raw['at'] as String).toLocal(),
              byUserId: raw['by'] as String?,
              note: raw['note'] as String?,
            ),
      ],
      deliveryCode: json['deliveryCode'] as String?,
      trip: _parseTrip(json['trip']),
      sender: UserSummary.tryParse(json['sender']),
      traveler: UserSummary.tryParse(json['traveler']),
      createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String).toLocal()
          : null,
    );
  }

  static RequestTripSummary? _parseTrip(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    return RequestTripSummary(
      id: raw['id'] as String,
      departureCity: raw['departureCity'] as String? ?? '',
      departureCountry: raw['departureCountry'] as String? ?? '',
      arrivalCity: raw['arrivalCity'] as String? ?? '',
      arrivalCountry: raw['arrivalCountry'] as String? ?? '',
      departureDate: raw['departureDate'] != null
          ? DateTime.tryParse(raw['departureDate'] as String)
          : null,
      departureTime: raw['departureTime'] as String?,
    );
  }
}
