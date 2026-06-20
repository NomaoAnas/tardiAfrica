// lib/features/requests/domain/usecases/get_my_requests_usecase.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../entities/package_request_entity.dart';
import '../repositories/package_request_repository.dart';

class GetMyRequestsUsecase {
  final PackageRequestRepository repository;
  const GetMyRequestsUsecase(this.repository);

  Future<Either<Failure, List<PackageRequestEntity>>> call(String senderId) {
    return repository.getMyRequests(senderId);
  }
}