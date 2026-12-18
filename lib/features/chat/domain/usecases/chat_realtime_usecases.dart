// lib/features/chat/domain/usecases/chat_realtime_usecases.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../entities/chat_events.dart';
import '../repositories/chat_repository.dart';

class GetUnreadMessagesCountUsecase {
  final ChatRepository repository;
  const GetUnreadMessagesCountUsecase(this.repository);

  Future<Either<Failure, int>> call() => repository.getUnreadCount();
}

/// Événements temps réel autour d'une conversation : lecture, saisie,
/// reconnexion. Regroupés car ils vivent et meurent avec l'écran de chat.
class ChatPresenceUsecase {
  final ChatRepository repository;
  const ChatPresenceUsecase(this.repository);

  Stream<ReadReceipt> readReceipts(String conversationId) =>
      repository.watchReadReceipts(conversationId);

  Stream<TypingEvent> typing(String conversationId) => repository.watchTyping(conversationId);

  void sendTyping(String conversationId, {required bool isTyping}) =>
      repository.sendTyping(conversationId, isTyping: isTyping);

  void leave(String conversationId) => repository.leaveConversation(conversationId);

  Stream<ConversationUpdate> conversationUpdates() => repository.watchConversationUpdates();

  Stream<void> reconnects() => repository.watchReconnects();
}
