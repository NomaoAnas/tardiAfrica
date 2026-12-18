// lib/features/notifications/domain/usecases/notification_usecases.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/entities/user_summary.dart';
import '../../../../core/errors/failures.dart';
import '../entities/app_notification.dart';
import '../repositories/notification_repository.dart';

class GetNotificationsUsecase {
  final NotificationRepository repository;
  const GetNotificationsUsecase(this.repository);

  Future<Either<Failure, Paginated<AppNotification>>> call({String? cursor}) {
    return repository.getNotifications(cursor: cursor);
  }
}

class GetUnreadNotificationCountUsecase {
  final NotificationRepository repository;
  const GetUnreadNotificationCountUsecase(this.repository);

  Future<Either<Failure, int>> call() => repository.getUnreadCount();
}

class MarkNotificationReadUsecase {
  final NotificationRepository repository;
  const MarkNotificationReadUsecase(this.repository);

  /// Sans identifiant, toutes les notifications sont marquées comme lues.
  Future<Either<Failure, void>> call([String? id]) {
    return id == null ? repository.markAllRead() : repository.markRead(id);
  }
}
