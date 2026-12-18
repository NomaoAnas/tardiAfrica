// lib/features/requests/domain/usecases/get_my_requests_usecase.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/entities/user_summary.dart';
import '../../../../core/errors/failures.dart';
import '../entities/package_request_entity.dart';
import '../repositories/package_request_repository.dart';

class GetMyRequestsUsecase {
  final PackageRequestRepository repository;
  const GetMyRequestsUsecase(this.repository);

  Future<Either<Failure, Paginated<PackageRequestEntity>>> call({String? cursor}) {
    return repository.getMyRequests(cursor: cursor);
  }
}
