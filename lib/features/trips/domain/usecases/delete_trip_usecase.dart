// lib/features/trips/domain/usecases/delete_trip_usecase.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../repositories/trip_repository.dart';

class DeleteTripUsecase {
  final TripRepository repository;
  const DeleteTripUsecase(this.repository);

  Future<Either<Failure, void>> call(String tripId) => repository.deleteTrip(tripId);
}