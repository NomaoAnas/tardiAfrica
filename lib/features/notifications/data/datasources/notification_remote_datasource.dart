// lib/features/notifications/data/datasources/notification_remote_datasource.dart
import '../../../../core/entities/user_summary.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/app_notification.dart';

abstract class NotificationRemoteDatasource {
  Future<Paginated<AppNotification>> getNotifications({String? cursor});
  Future<int> getUnreadCount();
  Future<void> markRead(String id);
  Future<void> markAllRead();
}

class NotificationRemoteDatasourceImpl implements NotificationRemoteDatasource {
  final ApiClient _api;

  const NotificationRemoteDatasourceImpl(this._api);

  @override
  Future<Paginated<AppNotification>> getNotifications({String? cursor}) async {
    final json = await _api.get('/notifications', query: {'limit': 30, 'cursor': cursor});
    return Paginated(
      [
        for (final raw in (json['notifications'] as List?) ?? const [])
          AppNotification.fromJson(raw as Map<String, dynamic>),
      ],
      nextCursor: json['nextCursor'] as String?,
    );
  }

  @override
  Future<int> getUnreadCount() async {
    final json = await _api.get('/notifications/unread-count');
    return (json['count'] as num?)?.toInt() ?? 0;
  }

  @override
  Future<void> markRead(String id) async {
    await _api.patch('/notifications/$id/read');
  }

  @override
  Future<void> markAllRead() async {
    await _api.post('/notifications/read-all');
  }
}
