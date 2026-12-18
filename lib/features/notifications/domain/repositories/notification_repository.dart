// lib/features/notifications/domain/repositories/notification_repository.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/entities/user_summary.dart';
import '../../../../core/errors/failures.dart';
import '../entities/app_notification.dart';

abstract class NotificationRepository {
  Future<Either<Failure, Paginated<AppNotification>>> getNotifications({String? cursor});
  Future<Either<Failure, int>> getUnreadCount();
  Future<Either<Failure, void>> markRead(String id);
  Future<Either<Failure, void>> markAllRead();
}
