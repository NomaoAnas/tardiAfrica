// lib/features/verification/data/repositories/verification_repository_impl.dart
import 'package:fpdart/fpdart.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/verification_request_entity.dart';
import '../../domain/repositories/verification_repository.dart';
import '../datasources/verification_remote_datasource.dart';

class VerificationRepositoryImpl implements VerificationRepository {
  final VerificationRemoteDatasource remoteDatasource;

  const VerificationRepositoryImpl(this.remoteDatasource);

  Future<Either<Failure, T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Right(await run());
    } catch (error) {
      return Left(Failure.from(error));
    }
  }

  @override
  Future<Either<Failure, VerificationRequestEntity>> submitRequest({
    required String userId,
    required List<String> documentFilePaths,
    required VerificationDocumentType documentType,
  }) {
    return _guard(() => remoteDatasource.submitRequest(
          documentFilePaths: documentFilePaths,
          documentType: documentType,
        ));
  }

  @override
  Future<Either<Failure, VerificationRequestEntity?>> getMyLatestRequest(String userId) {
    return _guard(() => remoteDatasource.getMyLatestRequest());
  }
}
