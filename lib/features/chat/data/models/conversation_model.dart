// lib/features/chat/data/models/conversation_model.dart
import '../../domain/entities/conversation_entity.dart';

class ConversationModel extends ConversationEntity {
  const ConversationModel({
    required super.id,
    required super.participantIds,
    super.tripId,
    super.lastMessage,
    super.lastMessageAt,
    required super.createdAt,
  });

  factory ConversationModel.fromMap(String id, Map<String, dynamic> map) {
    return ConversationModel(
      id: id,
      participantIds: (map['participantIds'] as List).map((e) => e.toString()).toList(),
      tripId: map['tripId'] as String?,
      lastMessage: map['lastMessage'] as String?,
      lastMessageAt: map['lastMessageAt'] != null ? DateTime.parse(map['lastMessageAt'] as String) : null,
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }
}