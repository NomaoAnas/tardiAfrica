// lib/features/chat/domain/usecases/mark_conversation_read_usecase.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../repositories/chat_repository.dart';

class MarkConversationReadUsecase {
  final ChatRepository repository;
  const MarkConversationReadUsecase(this.repository);

  Future<Either<Failure, void>> call(String conversationId) =>
      repository.markAsRead(conversationId);
}
