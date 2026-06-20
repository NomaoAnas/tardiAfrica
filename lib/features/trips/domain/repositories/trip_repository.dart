import 'package:fpdart/fpdart.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/errors/failures.dart';
import '../entities/trip_entity.dart';

abstract class TripRepository {
  Future<Either<Failure, TripEntity>> createTrip({
    required String ownerId,
    required String departureCountry,
    required String departureCity,
    required String arrivalCountry,
    required String arrivalCity,
    required DateTime departureDate,
    required String departureTime,
    required double availableWeight,
    required double pricePerKg,
    String? description,
    DateTime? requestDeadline,
    String? dropZone,
    List<String>? acceptedPackageTypes,
  });

  Future<Either<Failure, TripEntity>> updateTrip({
    required String tripId,
    String? departureCountry,
    String? departureCity,
    String? arrivalCountry,
    String? arrivalCity,
    DateTime? departureDate,
    String? departureTime,
    double? availableWeight,
    double? pricePerKg,
    String? description,
    DateTime? requestDeadline,
    String? dropZone,
    List<String>? acceptedPackageTypes,
  });

  Future<Either<Failure, void>> updateTripStatus({
    required String tripId,
    required TripStatus status,
  });

  Future<Either<Failure, void>> deleteTrip(String tripId);

  Future<Either<Failure, TripEntity>> getTripById(String tripId);

  Future<Either<Failure, List<TripEntity>>> getMyTrips(String ownerId);

  /// Liste les voyages publics avec statut 'active', triés par date de départ
  /// la plus proche. Utilisé pour le feed d'accueil et la recherche.
  Future<Either<Failure, List<TripEntity>>> getAvailableTrips({int limit = 20});
}