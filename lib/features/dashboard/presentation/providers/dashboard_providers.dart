// lib/features/dashboard/presentation/providers/dashboard_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/network_providers.dart';
import '../../data/datasources/dashboard_remote_datasource.dart';
import '../../data/repositories/dashboard_repository_impl.dart';
import '../../domain/entities/dashboard_data.dart';
import '../../domain/repositories/dashboard_repository.dart';
import '../../domain/usecases/get_dashboard_usecase.dart';

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return DashboardRepositoryImpl(DashboardRemoteDatasourceImpl(ref.watch(apiClientProvider)));
});

final getDashboardUsecaseProvider =
    Provider((ref) => GetDashboardUsecase(ref.watch(dashboardRepositoryProvider)));

final dashboardProvider = FutureProvider.autoDispose<DashboardData>((ref) async {
  final result = await ref.watch(getDashboardUsecaseProvider)();
  return result.fold((failure) => throw Exception(failure.message), (data) => data);
});
