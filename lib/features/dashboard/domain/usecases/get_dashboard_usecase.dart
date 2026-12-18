// lib/features/dashboard/domain/usecases/get_dashboard_usecase.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../entities/dashboard_data.dart';
import '../repositories/dashboard_repository.dart';

class GetDashboardUsecase {
  final DashboardRepository repository;
  const GetDashboardUsecase(this.repository);

  Future<Either<Failure, DashboardData>> call() => repository.getDashboard();
}
