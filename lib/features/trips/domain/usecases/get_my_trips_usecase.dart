// lib/features/trips/domain/usecases/get_my_trips_usecase.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../entities/trip_entity.dart';
import '../repositories/trip_repository.dart';

class GetMyTripsUsecase {
  final TripRepository repository;
  const GetMyTripsUsecase(this.repository);

  Future<Either<Failure, List<TripEntity>>> call(String ownerId) => repository.getMyTrips(ownerId);
}