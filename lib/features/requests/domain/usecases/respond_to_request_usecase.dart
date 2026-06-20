// lib/features/requests/domain/usecases/respond_to_request_usecase.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/errors/failures.dart';
import '../repositories/package_request_repository.dart';

class RespondToRequestUsecase {
  final PackageRequestRepository repository;
  const RespondToRequestUsecase(this.repository);

  Future<Either<Failure, void>> call({required String requestId, required RequestStatus status}) {
    return repository.respondToRequest(requestId: requestId, status: status);
  }
}