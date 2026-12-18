// lib/features/requests/domain/entities/package_request_entity.dart
import 'package:equatable/equatable.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/entities/user_summary.dart';

/// Étape de l'historique d'un colis : qui a fait quoi, et quand.
class RequestEvent extends Equatable {
  final RequestStatus status;
  final DateTime at;
  final String? byUserId;
  final String? note;

  const RequestEvent({required this.status, required this.at, this.byUserId, this.note});

  @override
  List<Object?> get props => [status, at, byUserId, note];
}

/// Rappel du voyage, embarqué dans la demande par l'API.
class RequestTripSummary extends Equatable {
  final String id;
  final String departureCity;
  final String departureCountry;
  final String arrivalCity;
  final String arrivalCountry;
  final DateTime? departureDate;
  final String? departureTime;

  const RequestTripSummary({
    required this.id,
    required this.departureCity,
    required this.departureCountry,
    required this.arrivalCity,
    required this.arrivalCountry,
    this.departureDate,
    this.departureTime,
  });

  String get route => '$departureCity → $arrivalCity';

  @override
  List<Object?> get props => [id, departureCity, arrivalCity, departureDate, departureTime];
}

class PackageRequestEntity extends Equatable {
  final String id;
  final String? reference;
  final String tripId;
  final String tripOwnerId;
  final String senderId;
  final double weight;
  final String? description;
  final String country;
  final String city;
  final String? neighborhood;
  final String? recipientName;
  final String? recipientPhone;

  /// Tarif figé au moment de la demande.
  final double pricePerKg;
  final String currency;
  final double totalPrice;

  final RequestStatus status;
  final List<RequestEvent> events;

  /// Code de remise : renseigné uniquement pour l'expéditeur, dans le suivi.
  final String? deliveryCode;

  final RequestTripSummary? trip;
  final UserSummary? sender;
  final UserSummary? traveler;

  final DateTime createdAt;
  final DateTime? updatedAt;

  const PackageRequestEntity({
    required this.id,
    this.reference,
    required this.tripId,
    required this.tripOwnerId,
    required this.senderId,
    required this.weight,
    this.description,
    required this.country,
    required this.city,
    this.neighborhood,
    this.recipientName,
    this.recipientPhone,
    this.pricePerKg = 0,
    this.currency = 'FCFA',
    this.totalPrice = 0,
    this.status = RequestStatus.pending,
    this.events = const [],
    this.deliveryCode,
    this.trip,
    this.sender,
    this.traveler,
    required this.createdAt,
    this.updatedAt,
  });

  bool isSender(String? userId) => userId != null && userId == senderId;
  bool isTraveler(String? userId) => userId != null && userId == tripOwnerId;

  /// Référence courte à afficher, même pour une demande ancienne sans référence.
  String get displayReference =>
      reference ?? '#${id.substring(id.length > 6 ? id.length - 6 : 0).toUpperCase()}';

  PackageRequestEntity copyWith({RequestStatus? status}) {
    return PackageRequestEntity(
      id: id,
      reference: reference,
      tripId: tripId,
      tripOwnerId: tripOwnerId,
      senderId: senderId,
      weight: weight,
      description: description,
      country: country,
      city: city,
      neighborhood: neighborhood,
      recipientName: recipientName,
      recipientPhone: recipientPhone,
      pricePerKg: pricePerKg,
      currency: currency,
      totalPrice: totalPrice,
      status: status ?? this.status,
      events: events,
      deliveryCode: deliveryCode,
      trip: trip,
      sender: sender,
      traveler: traveler,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        reference,
        tripId,
        tripOwnerId,
        senderId,
        weight,
        description,
        country,
        city,
        neighborhood,
        recipientName,
        recipientPhone,
        totalPrice,
        status,
        events,
        deliveryCode,
        trip,
        sender,
        traveler,
        createdAt,
        updatedAt,
      ];
}

/// Suivi détaillé : la demande et ce que le membre courant peut encore faire.
class RequestDetail {
  final PackageRequestEntity request;
  final bool canReview;

  const RequestDetail({required this.request, required this.canReview});
}
