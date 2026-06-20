// lib/features/chat/domain/usecases/watch_messages_usecase.dart
import '../entities/message_entity.dart';
import '../repositories/chat_repository.dart';

class WatchMessagesUsecase {
  final ChatRepository repository;
  const WatchMessagesUsecase(this.repository);

  Stream<MessageEntity> call(String conversationId) => repository.watchMessages(conversationId);
}