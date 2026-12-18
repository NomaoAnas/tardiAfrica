// lib/features/requests/domain/usecases/create_request_usecase.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../entities/package_request_entity.dart';
import '../repositories/package_request_repository.dart';

class CreateRequestUsecase {
  final PackageRequestRepository repository;
  const CreateRequestUsecase(this.repository);

  Future<Either<Failure, PackageRequestEntity>> call({
    required String tripId,
    required double weight,
    String? description,
    required String country,
    required String city,
    String? neighborhood,
    String? recipientName,
    String? recipientPhone,
  }) {
    return repository.createRequest(
      tripId: tripId,
      weight: weight,
      description: description,
      country: country,
      city: city,
      neighborhood: neighborhood,
      recipientName: recipientName,
      recipientPhone: recipientPhone,
    );
  }
}
