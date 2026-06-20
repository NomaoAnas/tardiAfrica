// lib/features/chat/domain/entities/conversation_entity.dart
import 'package:equatable/equatable.dart';

class ConversationEntity extends Equatable {
  final String id;
  final List<String> participantIds;
  final String? tripId;
  final String? lastMessage;
  final DateTime? lastMessageAt;
  final DateTime createdAt;

  const ConversationEntity({
    required this.id,
    required this.participantIds,
    this.tripId,
    this.lastMessage,
    this.lastMessageAt,
    required this.createdAt,
  });

  String otherParticipant(String currentUserId) {
    return participantIds.firstWhere((id) => id != currentUserId, orElse: () => '');
  }

  @override
  List<Object?> get props => [id, participantIds, tripId, lastMessage, lastMessageAt, createdAt];
}