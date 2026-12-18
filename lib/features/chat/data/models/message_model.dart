// lib/features/chat/data/models/message_model.dart
import '../../../../core/constants/app_enums.dart';
import '../../domain/entities/message_entity.dart';

class MessageModel extends MessageEntity {
  const MessageModel({
    required super.id,
    required super.conversationId,
    required super.senderId,
    required super.content,
    super.type,
    super.isRead,
    required super.createdAt,
  });

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    return MessageModel(
      id: json['id'] as String,
      conversationId: json['conversationId'] as String,
      senderId: json['senderId'] as String,
      content: json['content'] as String,
      type: MessageTypeX.fromString(json['type'] as String? ?? 'text'),
      isRead: json['isRead'] as bool? ?? false,
      // Le serveur envoie de l'UTC : l'heure affichée doit être locale.
      createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
    );
  }
}
