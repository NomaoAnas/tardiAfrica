// lib/features/chat/domain/usecases/get_messages_usecase.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../entities/message_entity.dart';
import '../repositories/chat_repository.dart';

class GetMessagesUsecase {
  final ChatRepository repository;
  const GetMessagesUsecase(this.repository);

  Future<Either<Failure, List<MessageEntity>>> call(String conversationId) {
    return repository.getMessages(conversationId);
  }
}