import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../entities/trip_entity.dart';
import '../repositories/trip_repository.dart';

class GetAvailableTripsUsecase {
  final TripRepository repository;
  const GetAvailableTripsUsecase(this.repository);

  Future<Either<Failure, List<TripEntity>>> call({int limit = 20}) {
    return repository.getAvailableTrips(limit: limit);
  }
}