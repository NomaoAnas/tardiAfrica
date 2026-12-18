// lib/features/requests/domain/usecases/request_tracking_usecases.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/entities/user_summary.dart';
import '../../../../core/errors/failures.dart';
import '../entities/package_request_entity.dart';
import '../repositories/package_request_repository.dart';

class GetRequestDetailUsecase {
  final PackageRequestRepository repository;
  const GetRequestDetailUsecase(this.repository);

  Future<Either<Failure, RequestDetail>> call(String requestId) {
    return repository.getRequestDetail(requestId);
  }
}

class GetReceivedRequestsUsecase {
  final PackageRequestRepository repository;
  const GetReceivedRequestsUsecase(this.repository);

  Future<Either<Failure, Paginated<PackageRequestEntity>>> call({
    String? cursor,
    RequestStatus? status,
  }) {
    return repository.getReceivedRequests(cursor: cursor, status: status);
  }
}

class DeliverRequestUsecase {
  final PackageRequestRepository repository;
  const DeliverRequestUsecase(this.repository);

  Future<Either<Failure, PackageRequestEntity>> call({
    required String requestId,
    required String code,
  }) {
    return repository.deliver(requestId: requestId, code: code);
  }
}

class RegenerateDeliveryCodeUsecase {
  final PackageRequestRepository repository;
  const RegenerateDeliveryCodeUsecase(this.repository);

  Future<Either<Failure, PackageRequestEntity>> call(String requestId) {
    return repository.regenerateDeliveryCode(requestId);
  }
}
