// lib/features/requests/domain/repositories/package_request_repository.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/errors/failures.dart';
import '../entities/package_request_entity.dart';

abstract class PackageRequestRepository {
  Future<Either<Failure, PackageRequestEntity>> createRequest({
    required String tripId,
    required String tripOwnerId,
    required String senderId,
    required double weight,
    String? description,
    required String country,
    required String city,
    String? neighborhood,
  });

  /// Demandes envoyées PAR moi (en tant qu'expéditeur)
  Future<Either<Failure, List<PackageRequestEntity>>> getMyRequests(String senderId);

  /// Demandes reçues sur un voyage précis (en tant que voyageur)
  Future<Either<Failure, List<PackageRequestEntity>>> getTripRequests(String tripId);

  /// Le voyageur accepte ou refuse une demande
  Future<Either<Failure, void>> respondToRequest({
    required String requestId,
    required RequestStatus status, // accepted ou rejected
  });

  /// L'expéditeur annule sa propre demande
  Future<Either<Failure, void>> cancelRequest(String requestId);

  Future<Either<Failure, void>> completeRequest(String requestId);
}