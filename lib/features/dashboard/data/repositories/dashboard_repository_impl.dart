// lib/features/dashboard/data/repositories/dashboard_repository_impl.dart
import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/entities/dashboard_data.dart';
import '../../domain/repositories/dashboard_repository.dart';
import '../datasources/dashboard_remote_datasource.dart';

class DashboardRepositoryImpl implements DashboardRepository {
  final DashboardRemoteDatasource remoteDatasource;

  const DashboardRepositoryImpl(this.remoteDatasource);

  @override
  Future<Either<Failure, DashboardData>> getDashboard() async {
    try {
      return Right(await remoteDatasource.getDashboard());
    } catch (error) {
      return Left(Failure.from(error));
    }
  }
}
