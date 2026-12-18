// lib/features/requests/domain/usecases/respond_to_request_usecase.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/errors/failures.dart';
import '../entities/package_request_entity.dart';
import '../repositories/package_request_repository.dart';

/// Changement de statut par l'une des parties : accepter, refuser, prendre
/// en charge (voyageur) — le serveur vérifie que la transition est permise.
class RespondToRequestUsecase {
  final PackageRequestRepository repository;
  const RespondToRequestUsecase(this.repository);

  Future<Either<Failure, PackageRequestEntity>> call({
    required String requestId,
    required RequestStatus status,
    String? note,
  }) {
    return repository.changeStatus(requestId: requestId, status: status, note: note);
  }
}
