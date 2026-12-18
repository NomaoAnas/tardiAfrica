import '../../../../core/entities/user_summary.dart';
import '../../domain/entities/conversation_entity.dart';

class ConversationModel extends ConversationEntity {
  const ConversationModel({
    required super.id,
    required super.participantIds,
    super.tripId,
    super.lastMessage,
    super.lastMessageAt,
    super.lastSenderId,
    super.unreadCount,
    super.participants,
    required super.createdAt,
  });

  factory ConversationModel.fromJson(Map<String, dynamic> json) {
    return ConversationModel(
      id: json['id'] as String,
      participantIds: [
        json['participant1Id'] as String,
        json['participant2Id'] as String,
      ],
      tripId: json['tripId'] as String?,
      lastMessage: json['lastMessage'] as String?,
      lastMessageAt: json['lastMessageAt'] != null
          ? DateTime.parse(json['lastMessageAt'] as String).toLocal()
          : null,
      lastSenderId: json['lastSenderId'] as String?,
      unreadCount: (json['unreadCount'] as num?)?.toInt() ?? 0,
      participants: [
        for (final raw in (json['participants'] as List?) ?? const [])
          if (UserSummary.tryParse(raw) case final summary?) summary,
      ],
      createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
    );
  }
}
