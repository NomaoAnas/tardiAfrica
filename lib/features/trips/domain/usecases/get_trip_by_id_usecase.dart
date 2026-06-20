// lib/features/trips/domain/usecases/get_trip_by_id_usecase.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../entities/trip_entity.dart';
import '../repositories/trip_repository.dart';

class GetTripByIdUsecase {
  final TripRepository repository;
  const GetTripByIdUsecase(this.repository);

  Future<Either<Failure, TripEntity>> call(String tripId) => repository.getTripById(tripId);
}