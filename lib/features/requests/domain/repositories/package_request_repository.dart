// lib/features/requests/domain/repositories/package_request_repository.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/entities/user_summary.dart';
import '../../../../core/errors/failures.dart';
import '../entities/package_request_entity.dart';

abstract class PackageRequestRepository {
  Future<Either<Failure, PackageRequestEntity>> createRequest({
    required String tripId,
    required double weight,
    String? description,
    required String country,
    required String city,
    String? neighborhood,
    String? recipientName,
    String? recipientPhone,
  });

  /// Demandes envoyées PAR moi (en tant qu'expéditeur), page par page.
  Future<Either<Failure, Paginated<PackageRequestEntity>>> getMyRequests({String? cursor});

  /// Toutes les demandes reçues sur mes voyages (en tant que voyageur).
  Future<Either<Failure, Paginated<PackageRequestEntity>>> getReceivedRequests({
    String? cursor,
    RequestStatus? status,
  });

  /// Demandes reçues sur un voyage précis (en tant que voyageur)
  Future<Either<Failure, List<PackageRequestEntity>>> getTripRequests(String tripId);

  /// Suivi détaillé, réservé aux deux parties.
  Future<Either<Failure, RequestDetail>> getRequestDetail(String requestId);

  /// Accepter, refuser, prendre en charge (voyageur) ou annuler (expéditeur).
  Future<Either<Failure, PackageRequestEntity>> changeStatus({
    required String requestId,
    required RequestStatus status,
    String? note,
  });

  /// Le voyageur confirme la remise avec le code du destinataire.
  Future<Either<Failure, PackageRequestEntity>> deliver({
    required String requestId,
    required String code,
  });

  /// L'expéditeur remplace un code divulgué ou bloqué.
  Future<Either<Failure, PackageRequestEntity>> regenerateDeliveryCode(String requestId);
}
