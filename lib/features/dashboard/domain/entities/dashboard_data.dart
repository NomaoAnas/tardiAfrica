// lib/features/dashboard/domain/entities/dashboard_data.dart
import '../../../../core/constants/app_enums.dart';
import '../../../requests/domain/entities/package_request_entity.dart';
import '../../../trips/domain/entities/trip_entity.dart';

class MoneyAmount {
  final String currency;
  final double amount;

  const MoneyAmount(this.currency, this.amount);
}

/// Activité d'un membre, côté expéditeur et côté voyageur.
class ActivitySide {
  final Map<RequestStatus, int> counts;
  final List<MoneyAmount> money;

  const ActivitySide({this.counts = const {}, this.money = const []});

  int count(RequestStatus status) => counts[status] ?? 0;

  /// Colis encore en jeu (à traiter, acceptés ou en route).
  int get open =>
      count(RequestStatus.pending) + count(RequestStatus.accepted) + count(RequestStatus.inTransit);

  int get total => counts.values.fold(0, (sum, v) => sum + v);
}

class DashboardData {
  final ActivitySide sender;
  final ActivitySide traveler;
  final double kgTransported;
  final int unreadMessages;
  final int unreadNotifications;
  final List<TripEntity> upcomingTrips;
  final List<PackageRequestEntity> actionRequired;

  const DashboardData({
    required this.sender,
    required this.traveler,
    required this.kgTransported,
    required this.unreadMessages,
    required this.unreadNotifications,
    required this.upcomingTrips,
    required this.actionRequired,
  });

  bool get isEmpty => sender.total == 0 && traveler.total == 0 && upcomingTrips.isEmpty;
}
