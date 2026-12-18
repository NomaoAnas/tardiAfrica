// lib/features/requests/domain/usecases/cancel_request_usecase.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/errors/failures.dart';
import '../entities/package_request_entity.dart';
import '../repositories/package_request_repository.dart';

class CancelRequestUsecase {
  final PackageRequestRepository repository;
  const CancelRequestUsecase(this.repository);

  Future<Either<Failure, PackageRequestEntity>> call(String requestId) {
    return repository.changeStatus(requestId: requestId, status: RequestStatus.cancelled);
  }
}
