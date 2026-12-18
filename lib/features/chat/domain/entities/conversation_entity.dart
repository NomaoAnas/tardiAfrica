// lib/features/chat/domain/entities/conversation_entity.dart
import 'package:equatable/equatable.dart';

import '../../../../core/entities/user_summary.dart';

class ConversationEntity extends Equatable {
  final String id;
  final List<String> participantIds;
  final String? tripId;
  final String? lastMessage;
  final DateTime? lastMessageAt;
  final String? lastSenderId;

  /// Messages reçus non lus, du point de vue du membre connecté.
  final int unreadCount;

  /// Résumés des participants, embarqués par l'API.
  final List<UserSummary> participants;
  final DateTime createdAt;

  const ConversationEntity({
    required this.id,
    required this.participantIds,
    this.tripId,
    this.lastMessage,
    this.lastMessageAt,
    this.lastSenderId,
    this.unreadCount = 0,
    this.participants = const [],
    required this.createdAt,
  });

  String otherParticipant(String currentUserId) {
    return participantIds.firstWhere((id) => id != currentUserId, orElse: () => '');
  }

  /// Résumé de l'interlocuteur, s'il a été fourni par l'API.
  UserSummary? partnerOf(String currentUserId) {
    final otherId = otherParticipant(currentUserId);
    for (final participant in participants) {
      if (participant.id == otherId) return participant;
    }
    return null;
  }

  ConversationEntity copyWith({
    String? lastMessage,
    DateTime? lastMessageAt,
    String? lastSenderId,
    int? unreadCount,
  }) {
    return ConversationEntity(
      id: id,
      participantIds: participantIds,
      tripId: tripId,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      lastSenderId: lastSenderId ?? this.lastSenderId,
      unreadCount: unreadCount ?? this.unreadCount,
      participants: participants,
      createdAt: createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        participantIds,
        tripId,
        lastMessage,
        lastMessageAt,
        lastSenderId,
        unreadCount,
        participants,
        createdAt,
      ];
}
