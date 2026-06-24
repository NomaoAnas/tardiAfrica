import 'package:fpdart/fpdart.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/trip_entity.dart';
import '../../domain/repositories/trip_repository.dart';
import '../datasources/trip_remote_datasource.dart';
import '../models/trip_model.dart';

class TripRepositoryImpl implements TripRepository {
  final TripRemoteDatasource remoteDatasource;

  const TripRepositoryImpl(this.remoteDatasource);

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
    required String currency, // ✅ AJOUTÉ
    String? description,
    DateTime? requestDeadline,
    String? dropZone,
    List<String>? acceptedPackageTypes,
  }) async {
    try {
      final tempModel = TripModel(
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
        currency: currency, // ✅ AJOUTÉ
        description: description,
        requestDeadline: requestDeadline,
        dropZone: dropZone,
        acceptedPackageTypes: acceptedPackageTypes ?? [],
        createdAt: DateTime.now(),
      );

      final trip = await remoteDatasource.createTrip(tempModel.toCreateMap(), ownerId);
      return Right(trip);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (_) {
      return const Left(UnknownFailure());
    }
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
    String? currency, // ✅ AJOUTÉ
    String? description,
    DateTime? requestDeadline,
    String? dropZone,
    List<String>? acceptedPackageTypes,
  }) async {
    try {
      final data = <String, dynamic>{};
      if (departureCountry != null) data['departureCountry'] = departureCountry;
      if (departureCity != null) data['departureCity'] = departureCity;
      if (arrivalCountry != null) data['arrivalCountry'] = arrivalCountry;
      if (arrivalCity != null) data['arrivalCity'] = arrivalCity;
      if (departureDate != null) data['departureDate'] = departureDate.toIso8601String();
      if (departureTime != null) data['departureTime'] = departureTime;
      if (availableWeight != null) data['availableWeight'] = availableWeight;
      if (pricePerKg != null) data['pricePerKg'] = pricePerKg;
      if (currency != null) data['currency'] = currency; // ✅ AJOUTÉ
      if (description != null) data['description'] = description;
      if (requestDeadline != null) data['requestDeadline'] = requestDeadline.toIso8601String();
      if (dropZone != null) data['dropZone'] = dropZone;
      if (acceptedPackageTypes != null) data['acceptedPackageTypes'] = acceptedPackageTypes;

      final trip = await remoteDatasource.updateTrip(tripId, data);
      return Right(trip);
    } on AuthException catch (e) {
      return Left(AuthFailure(e.message));
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (_) {
      return const Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, void>> updateTripStatus({
    required String tripId,
    required TripStatus status,
  }) async {
    try {
      await remoteDatasource.updateTripStatus(tripId, status);
      return const Right(null);
    } on AuthException catch (e) {
      return Left(AuthFailure(e.message));
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (_) {
      return const Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, void>> deleteTrip(String tripId) async {
    try {
      await remoteDatasource.deleteTrip(tripId);
      return const Right(null);
    } on AuthException catch (e) {
      return Left(AuthFailure(e.message));
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (_) {
      return const Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, TripEntity>> getTripById(String tripId) async {
    try {
      final trip = await remoteDatasource.getTripById(tripId);
      return Right(trip);
    } on NotFoundException catch (e) {
      return Left(NotFoundFailure(e.message));
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (_) {
      return const Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, List<TripEntity>>> getMyTrips(String ownerId) async {
    try {
      final trips = await remoteDatasource.getMyTrips(ownerId);
      return Right(trips);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (_) {
      return const Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, List<TripEntity>>> getAvailableTrips({int limit = 20}) async {
    try {
      final trips = await remoteDatasource.getAvailableTrips(limit: limit);
      return Right(trips);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (_) {
      return const Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, List<TripEntity>>> searchTrips({
    String? departureCountry,
    String? departureCity,
    String? arrivalCountry,
    String? arrivalCity,
    DateTime? date,
  }) async {
    try {
      final trips = await remoteDatasource.searchTrips(
        departureCountry: departureCountry,
        departureCity: departureCity,
        arrivalCountry: arrivalCountry,
        arrivalCity: arrivalCity,
        date: date,
      );
      return Right(trips);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (_) {
      return const Left(UnknownFailure());
    }
  }
}