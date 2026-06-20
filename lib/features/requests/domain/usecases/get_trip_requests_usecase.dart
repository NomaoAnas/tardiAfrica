// lib/features/requests/domain/usecases/get_trip_requests_usecase.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../entities/package_request_entity.dart';
import '../repositories/package_request_repository.dart';

class GetTripRequestsUsecase {
  final PackageRequestRepository repository;
  const GetTripRequestsUsecase(this.repository);

  Future<Either<Failure, List<PackageRequestEntity>>> call(String tripId) {
    return repository.getTripRequests(tripId);
  }
}