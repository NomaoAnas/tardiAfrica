// lib/features/requests/data/repositories/package_request_repository_impl.dart
import 'package:fpdart/fpdart.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/entities/user_summary.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/package_request_entity.dart';
import '../../domain/repositories/package_request_repository.dart';
import '../datasources/request_remote_datasource.dart';

class PackageRequestRepositoryImpl implements PackageRequestRepository {
  final RequestRemoteDatasource remoteDatasource;

  const PackageRequestRepositoryImpl(this.remoteDatasource);

  Future<Either<Failure, T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Right(await run());
    } catch (error) {
      return Left(Failure.from(error));
    }
  }

  @override
  Future<Either<Failure, PackageRequestEntity>> createRequest({
    required String tripId,
    required double weight,
    String? description,
    required String country,
    required String city,
    String? neighborhood,
    String? recipientName,
    String? recipientPhone,
  }) {
    return _guard(() => remoteDatasource.createRequest({
          'tripId': tripId,
          'weight': weight,
          'description': description,
          'country': country,
          'city': city,
          'neighborhood': neighborhood,
          'recipientName': recipientName,
          'recipientPhone': recipientPhone,
        }));
  }

  @override
  Future<Either<Failure, Paginated<PackageRequestEntity>>> getMyRequests({String? cursor}) {
    // Le serveur filtre sur l'utilisateur du token.
    return _guard(() => remoteDatasource.getMyRequests(cursor: cursor));
  }

  @override
  Future<Either<Failure, Paginated<PackageRequestEntity>>> getReceivedRequests({
    String? cursor,
    RequestStatus? status,
  }) {
    return _guard(() => remoteDatasource.getReceivedRequests(cursor: cursor, status: status));
  }

  @override
  Future<Either<Failure, List<PackageRequestEntity>>> getTripRequests(String tripId) {
    return _guard(() => remoteDatasource.getTripRequests(tripId));
  }

  @override
  Future<Either<Failure, RequestDetail>> getRequestDetail(String requestId) {
    return _guard(() => remoteDatasource.getRequest(requestId));
  }

  @override
  Future<Either<Failure, PackageRequestEntity>> changeStatus({
    required String requestId,
    required RequestStatus status,
    String? note,
  }) {
    return _guard(() => remoteDatasource.updateStatus(requestId, status, note: note));
  }

  @override
  Future<Either<Failure, PackageRequestEntity>> deliver({
    required String requestId,
    required String code,
  }) {
    return _guard(() => remoteDatasource.deliver(requestId, code));
  }

  @override
  Future<Either<Failure, PackageRequestEntity>> regenerateDeliveryCode(String requestId) {
    return _guard(() => remoteDatasource.regenerateDeliveryCode(requestId));
  }
}
