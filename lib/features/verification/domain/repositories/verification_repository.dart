// lib/features/verification/domain/repositories/verification_repository.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/errors/failures.dart';
import '../entities/verification_request_entity.dart';

abstract class VerificationRepository {
  Future<Either<Failure, VerificationRequestEntity>> submitRequest({
    required String userId,
    required List<String> documentFilePaths,
    required VerificationDocumentType documentType,
  });

  /// Retourne la dernière demande de l'utilisateur (ou null s'il n'en a jamais fait)
  Future<Either<Failure, VerificationRequestEntity?>> getMyLatestRequest(String userId);
}