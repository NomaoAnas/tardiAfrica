// lib/features/verification/data/repositories/verification_repository_impl.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/verification_request_entity.dart';
import '../../domain/repositories/verification_repository.dart';
import '../datasources/verification_remote_datasource.dart';

class VerificationRepositoryImpl implements VerificationRepository {
  final VerificationRemoteDatasource remoteDatasource;

  const VerificationRepositoryImpl(this.remoteDatasource);

  @override
  Future<Either<Failure, VerificationRequestEntity>> submitRequest({
    required String userId,
    required List<String> documentFilePaths,
    required VerificationDocumentType documentType,
  }) async {
    try {
      final request = await remoteDatasource.submitRequest(
        userId: userId,
        documentFilePaths: documentFilePaths,
        documentType: documentType,
      );
      return Right(request);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (_) {
      return const Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, VerificationRequestEntity?>> getMyLatestRequest(String userId) async {
    try {
      final request = await remoteDatasource.getMyLatestRequest(userId);
      return Right(request);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (_) {
      return const Left(UnknownFailure());
    }
  }
}