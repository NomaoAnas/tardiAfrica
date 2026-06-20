import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../entities/trip_entity.dart';
import '../repositories/trip_repository.dart';

class SearchTripsUsecase {
  final TripRepository repository;
  const SearchTripsUsecase(this.repository);

  Future<Either<Failure, List<TripEntity>>> call({
    String? departureCountry,
    String? departureCity,
    String? arrivalCountry,
    String? arrivalCity,
    DateTime? date,
  }) {
    return repository.searchTrips(
      departureCountry: departureCountry,
      departureCity: departureCity,
      arrivalCountry: arrivalCountry,
      arrivalCity: arrivalCity,
      date: date,
    );
  }
}