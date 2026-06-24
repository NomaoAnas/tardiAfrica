// lib/features/trips/domain/usecases/create_trip_usecase.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../entities/trip_entity.dart';
import '../repositories/trip_repository.dart';

class CreateTripUsecase {
  final TripRepository repository;
  const CreateTripUsecase(this.repository);

  Future<Either<Failure, TripEntity>> call({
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
  }) {
    return repository.createTrip(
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
      acceptedPackageTypes: acceptedPackageTypes,
    );
  }
}