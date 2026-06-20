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

  @override
  List<Object?> get props => [id, conversationId, senderId, content, type, isRead, createdAt];
}