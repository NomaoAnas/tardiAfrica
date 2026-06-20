// lib/features/chat/domain/usecases/send_message_usecase.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../entities/message_entity.dart';
import '../repositories/chat_repository.dart';

class SendMessageUsecase {
  final ChatRepository repository;
  const SendMessageUsecase(this.repository);

  Future<Either<Failure, MessageEntity>> call({
    required String conversationId,
    required String senderId,
    required String content,
  }) {
    return repository.sendMessage(conversationId: conversationId, senderId: senderId, content: content);
  }
}