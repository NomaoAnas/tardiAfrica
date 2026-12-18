// lib/features/notifications/data/repositories/notification_repository_impl.dart
import 'package:fpdart/fpdart.dart';

import '../../../../core/entities/user_summary.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/repositories/notification_repository.dart';
import '../datasources/notification_remote_datasource.dart';

class NotificationRepositoryImpl implements NotificationRepository {
  final NotificationRemoteDatasource remoteDatasource;

  const NotificationRepositoryImpl(this.remoteDatasource);

  Future<Either<Failure, T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Right(await run());
    } catch (error) {
      return Left(Failure.from(error));
    }
  }

  @override
  Future<Either<Failure, Paginated<AppNotification>>> getNotifications({String? cursor}) {
    return _guard(() => remoteDatasource.getNotifications(cursor: cursor));
  }

  @override
  Future<Either<Failure, int>> getUnreadCount() => _guard(remoteDatasource.getUnreadCount);

  @override
  Future<Either<Failure, void>> markRead(String id) => _guard(() => remoteDatasource.markRead(id));

  @override
  Future<Either<Failure, void>> markAllRead() => _guard(remoteDatasource.markAllRead);
}
