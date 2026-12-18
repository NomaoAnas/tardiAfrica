// lib/features/notifications/domain/entities/app_notification.dart
import 'package:equatable/equatable.dart';

import '../../../../core/constants/app_enums.dart';

class AppNotification extends Equatable {
  final String id;
  final NotificationType type;
  final String title;
  final String body;
  final Map<String, dynamic> data;
  final bool isRead;
  final DateTime createdAt;

  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    this.data = const {},
    this.isRead = false,
    required this.createdAt,
  });

  String? get requestId => data['requestId'] as String?;
  String? get tripId => data['tripId'] as String?;

  /// Écran à ouvrir quand on touche la notification.
  String? get route {
    if (requestId != null) return '/request/$requestId';
    if (tripId != null) return '/trip/$tripId';
    return switch (type) {
      NotificationType.verificationApproved ||
      NotificationType.verificationRejected =>
        '/request-verification',
      NotificationType.securityAlert => '/security',
      _ => null,
    };
  }

  AppNotification markRead() => AppNotification(
        id: id,
        type: type,
        title: title,
        body: body,
        data: data,
        isRead: true,
        createdAt: createdAt,
      );

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id'] as String,
      type: NotificationTypeX.fromString(json['type'] as String?),
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      data: Map<String, dynamic>.from(json['data'] as Map? ?? const {}),
      isRead: json['isRead'] as bool? ?? false,
      createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
    );
  }

  @override
  List<Object?> get props => [id, type, title, body, isRead, createdAt];
}
