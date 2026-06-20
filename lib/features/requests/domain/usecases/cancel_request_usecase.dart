// lib/features/requests/domain/usecases/cancel_request_usecase.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../repositories/package_request_repository.dart';

class CancelRequestUsecase {
  final PackageRequestRepository repository;
  const CancelRequestUsecase(this.repository);

  Future<Either<Failure, void>> call(String requestId) => repository.cancelRequest(requestId);
}