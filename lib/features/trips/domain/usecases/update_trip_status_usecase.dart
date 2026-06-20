// lib/features/trips/domain/usecases/update_trip_status_usecase.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/errors/failures.dart';
import '../repositories/trip_repository.dart';

class UpdateTripStatusUsecase {
  final TripRepository repository;
  const UpdateTripStatusUsecase(this.repository);

  Future<Either<Failure, void>> call({required String tripId, required TripStatus status}) {
    return repository.updateTripStatus(tripId: tripId, status: status);
  }
}