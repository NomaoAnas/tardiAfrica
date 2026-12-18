// lib/features/chat/domain/entities/message_entity.dart
import 'package:equatable/equatable.dart';
import '../../../../core/constants/app_enums.dart';

class MessageEntity extends Equatable {
  final String id;
  final String conversationId;
  final String senderId;
  final String content;
  final MessageType type;
  final bool isRead;
  final DateTime createdAt;

  const MessageEntity({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.content,
    this.type = MessageType.text,
    this.isRead = false,
    required this.createdAt,
  });

  MessageEntity markRead() => MessageEntity(
        id: id,
        conversationId: conversationId,
        senderId: senderId,
        content: content,
        type: type,
        isRead: true,
        createdAt: createdAt,
      );

  @override
  List<Object?> get props => [id, conversationId, senderId, content, type, isRead, createdAt];
}

/// Page de messages, du plus ancien au plus récent.
class MessagePage {
  final List<MessageEntity> messages;

  /// Des messages plus anciens restent à charger.
  final bool hasMore;

  const MessagePage(this.messages, {this.hasMore = false});
}
