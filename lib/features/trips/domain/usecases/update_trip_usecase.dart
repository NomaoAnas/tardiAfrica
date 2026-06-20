// lib/features/trips/domain/usecases/update_trip_usecase.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../entities/trip_entity.dart';
import '../repositories/trip_repository.dart';

class UpdateTripUsecase {
  final TripRepository repository;
  const UpdateTripUsecase(this.repository);

  Future<Either<Failure, TripEntity>> call({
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
  }) {
    return repository.updateTrip(
      tripId: tripId,
      departureCountry: departureCountry,
      departureCity: departureCity,
      arrivalCountry: arrivalCountry,
      arrivalCity: arrivalCity,
      departureDate: departureDate,
      departureTime: departureTime,
      availableWeight: availableWeight,
      pricePerKg: pricePerKg,
      description: description,
      requestDeadline: requestDeadline,
      dropZone: dropZone,
      acceptedPackageTypes: acceptedPackageTypes,
    );
  }
}