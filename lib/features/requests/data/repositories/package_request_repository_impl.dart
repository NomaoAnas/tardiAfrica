// lib/features/requests/data/repositories/package_request_repository_impl.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/package_request_entity.dart';
import '../../domain/repositories/package_request_repository.dart';
import '../datasources/request_remote_datasource.dart';
import '../models/package_request_model.dart';

class PackageRequestRepositoryImpl implements PackageRequestRepository {
  final RequestRemoteDatasource remoteDatasource;

  const PackageRequestRepositoryImpl(this.remoteDatasource);

  @override
  Future<Either<Failure, PackageRequestEntity>> createRequest({
    required String tripId,
    required String tripOwnerId,
    required String senderId,
    required double weight,
    String? description,
    required String country,
    required String city,
    String? neighborhood,
  }) async {
    try {
      final tempModel = PackageRequestModel(
        id: '',
        tripId: tripId,
        tripOwnerId: tripOwnerId,
        senderId: senderId,
        weight: weight,
        description: description,
        country: country,
        city: city,
        neighborhood: neighborhood,
        createdAt: DateTime.now(),
      );

      final request = await remoteDatasource.createRequest(tempModel.toCreateMap(), senderId, tripOwnerId);
      return Right(request);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (_) {
      return const Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, List<PackageRequestEntity>>> getMyRequests(String senderId) async {
    try {
      final requests = await remoteDatasource.getMyRequests(senderId);
      return Right(requests);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (_) {
      return const Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, List<PackageRequestEntity>>> getTripRequests(String tripId) async {
    try {
      final requests = await remoteDatasource.getTripRequests(tripId);
      return Right(requests);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (_) {
      return const Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, void>> respondToRequest({
    required String requestId,
    required RequestStatus status,
  }) async {
    try {
      await remoteDatasource.respondToRequest(requestId, status);
      return const Right(null);
    } on AuthException catch (e) {
      return Left(AuthFailure(e.message));
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (_) {
      return const Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, void>> cancelRequest(String requestId) async {
    try {
      await remoteDatasource.cancelRequest(requestId);
      return const Right(null);
    } on AuthException catch (e) {
      return Left(AuthFailure(e.message));
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (_) {
      return const Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, void>> completeRequest(String requestId) async {
    try {
      await remoteDatasource.completeRequest(requestId);
      return const Right(null);
    } on AuthException catch (e) {
      return Left(AuthFailure(e.message));
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (_) {
      return const Left(UnknownFailure());
    }
  }
}