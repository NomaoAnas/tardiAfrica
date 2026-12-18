// lib/features/dashboard/data/datasources/dashboard_remote_datasource.dart
import '../../../../core/constants/app_enums.dart';
import '../../../../core/network/api_client.dart';
import '../../../requests/data/models/package_request_model.dart';
import '../../../trips/data/models/trip_model.dart';
import '../../domain/entities/dashboard_data.dart';

abstract class DashboardRemoteDatasource {
  Future<DashboardData> getDashboard();
}

class DashboardRemoteDatasourceImpl implements DashboardRemoteDatasource {
  final ApiClient _api;

  const DashboardRemoteDatasourceImpl(this._api);

  static ActivitySide _side(Map<String, dynamic>? json, String moneyKey) {
    final counts = <RequestStatus, int>{};
    (json?['counts'] as Map? ?? const {}).forEach((key, value) {
      counts[RequestStatusX.fromString(key as String)] = (value as num).toInt();
    });
    return ActivitySide(
      counts: counts,
      money: [
        for (final raw in (json?[moneyKey] as List?) ?? const [])
          MoneyAmount(
            (raw as Map)['currency'] as String? ?? 'FCFA',
            (raw['amount'] as num).toDouble(),
          ),
      ],
    );
  }

  @override
  Future<DashboardData> getDashboard() async {
    final json = await _api.get('/dashboard');
    final traveler = json['traveler'] as Map<String, dynamic>?;

    return DashboardData(
      sender: _side(json['sender'] as Map<String, dynamic>?, 'spent'),
      traveler: _side(traveler, 'earned'),
      kgTransported: (traveler?['kgTransported'] as num?)?.toDouble() ?? 0,
      unreadMessages: (json['unreadMessages'] as num?)?.toInt() ?? 0,
      unreadNotifications: (json['unreadNotifications'] as num?)?.toInt() ?? 0,
      upcomingTrips: [
        for (final raw in (json['upcomingTrips'] as List?) ?? const [])
          TripModel.fromJson(raw as Map<String, dynamic>),
      ],
      actionRequired: [
        for (final raw in (json['actionRequired'] as List?) ?? const [])
          PackageRequestModel.fromJson(raw as Map<String, dynamic>),
      ],
    );
  }
}
