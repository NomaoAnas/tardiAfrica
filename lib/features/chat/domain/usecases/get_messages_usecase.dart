// lib/features/chat/domain/usecases/get_messages_usecase.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../entities/message_entity.dart';
import '../repositories/chat_repository.dart';

class GetMessagesUsecase {
  final ChatRepository repository;
  const GetMessagesUsecase(this.repository);

  /// Sans [before], la page la plus récente ; sinon les messages antérieurs.
  Future<Either<Failure, MessagePage>> call(String conversationId, {DateTime? before}) {
    return repository.getMessages(conversationId, before: before);
  }
}
