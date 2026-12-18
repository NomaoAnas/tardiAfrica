// lib/features/moderation/domain/repositories/moderation_repository.dart
import 'dart:typed_data';

import 'package:fpdart/fpdart.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/errors/failures.dart';
import '../entities/moderation_items.dart';

/// Opérations réservées au rôle admin (le serveur le vérifie).
abstract class ModerationRepository {
  Future<Either<Failure, List<PendingVerification>>> getPendingVerifications();
  Future<Either<Failure, void>> reviewVerification(String id, {required bool approve, String? note});
  Future<Either<Failure, Uint8List>> getVerificationDocument(String id, int index);
  Future<Either<Failure, List<ModerationReport>>> getReports(ReportStatus status);
  Future<Either<Failure, void>> resolveReport(String id, {required ReportStatus status, String? note});
}
