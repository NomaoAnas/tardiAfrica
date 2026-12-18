// lib/features/reviews/domain/usecases/review_usecases.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/entities/user_summary.dart';
import '../../../../core/errors/failures.dart';
import '../entities/review.dart';
import '../repositories/review_repository.dart';

class CreateReviewUsecase {
  final ReviewRepository repository;
  const CreateReviewUsecase(this.repository);

  Future<Either<Failure, Review>> call({
    required String requestId,
    required int rating,
    String? comment,
  }) {
    return repository.createReview(requestId: requestId, rating: rating, comment: comment);
  }
}

class GetUserReviewsUsecase {
  final ReviewRepository repository;
  const GetUserReviewsUsecase(this.repository);

  Future<Either<Failure, Paginated<Review>>> call(String userId, {String? cursor}) {
    return repository.getUserReviews(userId, cursor: cursor);
  }
}
