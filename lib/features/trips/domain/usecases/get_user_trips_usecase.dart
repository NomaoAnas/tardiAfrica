// lib/features/trips/domain/usecases/get_user_trips_usecase.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../entities/trip_entity.dart';
import '../repositories/trip_repository.dart';

class GetUserTripsUsecase {
  final TripRepository repository;
  const GetUserTripsUsecase(this.repository);

  Future<Either<Failure, List<TripEntity>>> call(String userId) =>
      repository.getUserTrips(userId);
}
