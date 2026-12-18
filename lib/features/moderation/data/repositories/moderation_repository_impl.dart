// lib/features/moderation/data/repositories/moderation_repository_impl.dart
import 'dart:typed_data';

import 'package:fpdart/fpdart.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/moderation_items.dart';
import '../../domain/repositories/moderation_repository.dart';
import '../datasources/moderation_remote_datasource.dart';

class ModerationRepositoryImpl implements ModerationRepository {
  final ModerationRemoteDatasource remoteDatasource;

  const ModerationRepositoryImpl(this.remoteDatasource);

  Future<Either<Failure, T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Right(await run());
    } catch (error) {
      return Left(Failure.from(error));
    }
  }

  @override
  Future<Either<Failure, List<PendingVerification>>> getPendingVerifications() {
    return _guard(remoteDatasource.getPendingVerifications);
  }

  @override
  Future<Either<Failure, void>> reviewVerification(
    String id, {
    required bool approve,
    String? note,
  }) {
    return _guard(() => remoteDatasource.reviewVerification(id, approve: approve, note: note));
  }

  @override
  Future<Either<Failure, Uint8List>> getVerificationDocument(String id, int index) {
    return _guard(() => remoteDatasource.getVerificationDocument(id, index));
  }

  @override
  Future<Either<Failure, List<ModerationReport>>> getReports(ReportStatus status) {
    return _guard(() => remoteDatasource.getReports(status));
  }

  @override
  Future<Either<Failure, void>> resolveReport(
    String id, {
    required ReportStatus status,
    String? note,
  }) {
    return _guard(() => remoteDatasource.resolveReport(id, status: status, note: note));
  }
}
