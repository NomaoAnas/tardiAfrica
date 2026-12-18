import 'package:fpdart/fpdart.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/trip_entity.dart';
import '../../domain/repositories/trip_repository.dart';
import '../datasources/trip_remote_datasource.dart';
import '../models/trip_model.dart';

class TripRepositoryImpl implements TripRepository {
  final TripRemoteDatasource remoteDatasource;

  const TripRepositoryImpl(this.remoteDatasource);

  Future<Either<Failure, T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Right(await run());
    } catch (error) {
      return Left(Failure.from(error));
    }
  }

  @override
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
    required String currency,
    String? description,
    DateTime? requestDeadline,
    String? dropZone,
    List<String>? acceptedPackageTypes,
  }) {
    return _guard(() {
      // `ownerId` n'est plus transmis : le serveur l'attribue à partir du
      // token, ce qui empêche de créer un voyage au nom d'un autre membre.
      final draft = TripModel(
        id: '',
        ownerId: ownerId,
        departureCountry: departureCountry,
        departureCity: departureCity,
        arrivalCountry: arrivalCountry,
        arrivalCity: arrivalCity,
        departureDate: departureDate,
        departureTime: departureTime,
        availableWeight: availableWeight,
        pricePerKg: pricePerKg,
        currency: currency,
        description: description,
        requestDeadline: requestDeadline,
        dropZone: dropZone,
        acceptedPackageTypes: acceptedPackageTypes ?? const [],
        createdAt: DateTime.now(),
      );

      return remoteDatasource.createTrip(draft.toCreateMap());
    });
  }

  @override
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
    String? currency,
    String? description,
    DateTime? requestDeadline,
    String? dropZone,
    List<String>? acceptedPackageTypes,
  }) {
    return _guard(() {
      final data = <String, dynamic>{};
      if (departureCountry != null) data['departureCountry'] = departureCountry;
      if (departureCity != null) data['departureCity'] = departureCity;
      if (arrivalCountry != null) data['arrivalCountry'] = arrivalCountry;
      if (arrivalCity != null) data['arrivalCity'] = arrivalCity;
      if (departureDate != null) data['departureDate'] = departureDate.toIso8601String();
      if (departureTime != null) data['departureTime'] = departureTime;
      if (availableWeight != null) data['availableWeight'] = availableWeight;
      if (pricePerKg != null) data['pricePerKg'] = pricePerKg;
      if (currency != null) data['currency'] = currency;
      if (description != null) data['description'] = description;
      if (requestDeadline != null) data['requestDeadline'] = requestDeadline.toIso8601String();
      if (dropZone != null) data['dropZone'] = dropZone;
      if (acceptedPackageTypes != null) data['acceptedPackageTypes'] = acceptedPackageTypes;

      return remoteDatasource.updateTrip(tripId, data);
    });
  }

  @override
  Future<Either<Failure, void>> updateTripStatus({
    required String tripId,
    required TripStatus status,
  }) {
    return _guard(() => remoteDatasource.updateTripStatus(tripId, status));
  }

  @override
  Future<Either<Failure, void>> deleteTrip(String tripId) {
    return _guard(() => remoteDatasource.deleteTrip(tripId));
  }

  @override
  Future<Either<Failure, TripEntity>> getTripById(String tripId) {
    return _guard(() => remoteDatasource.getTripById(tripId));
  }

  @override
  Future<Either<Failure, List<TripEntity>>> getMyTrips(String ownerId) {
    // Le serveur filtre sur l'utilisateur du token ; `ownerId` reste dans la
    // signature pour ne pas casser les appelants.
    return _guard(() => remoteDatasource.getMyTrips());
  }

  @override
  Future<Either<Failure, List<TripEntity>>> getUserTrips(String userId) {
    return _guard(() => remoteDatasource.getUserTrips(userId));
  }

  @override
  Future<Either<Failure, List<TripEntity>>> getAvailableTrips({int limit = 20}) {
    return _guard(() => remoteDatasource.getAvailableTrips(limit: limit));
  }

  @override
  Future<Either<Failure, List<TripEntity>>> searchTrips({
    String? departureCountry,
    String? departureCity,
    String? arrivalCountry,
    String? arrivalCity,
    DateTime? date,
  }) {
    return _guard(() => remoteDatasource.searchTrips(
          departureCountry: departureCountry,
          departureCity: departureCity,
          arrivalCountry: arrivalCountry,
          arrivalCity: arrivalCity,
          date: date,
        ));
  }
}
