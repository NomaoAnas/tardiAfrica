// lib/features/chat/domain/entities/chat_events.dart

/// L'interlocuteur a lu les messages de la conversation.
class ReadReceipt {
  final String readerId;

  const ReadReceipt({required this.readerId});
}

/// L'interlocuteur commence ou arrête d'écrire.
class TypingEvent {
  final String userId;
  final bool isTyping;

  const TypingEvent({required this.userId, required this.isTyping});
}

/// Changement d'une conversation (nouveau message, lecture) poussé par le
/// serveur, pour la liste et le badge de l'onglet Messages.
class ConversationUpdate {
  final String conversationId;
  final String? lastMessage;
  final DateTime? lastMessageAt;
  final String? lastSenderId;
  final int? unreadCount;

  const ConversationUpdate({
    required this.conversationId,
    this.lastMessage,
    this.lastMessageAt,
    this.lastSenderId,
    this.unreadCount,
  });

  factory ConversationUpdate.fromJson(Map<String, dynamic> json) {
    final at = json['lastMessageAt'] as String?;
    return ConversationUpdate(
      conversationId: json['conversationId'] as String? ?? '',
      lastMessage: json['lastMessage'] as String?,
      lastMessageAt: at != null ? DateTime.tryParse(at)?.toLocal() : null,
      lastSenderId: json['lastSenderId'] as String?,
      unreadCount: (json['unreadCount'] as num?)?.toInt(),
    );
  }
}
