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

  factory MessageModel.fromMap(String id, Map<String, dynamic> map) {
    return MessageModel(
      id: id,
      conversationId: map['conversationId'] as String,
      senderId: map['senderId'] as String,
      content: map['content'] as String,
      type: MessageTypeX.fromString(map['type'] as String? ?? 'text'),
      isRead: map['isRead'] as bool? ?? false,
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }
}