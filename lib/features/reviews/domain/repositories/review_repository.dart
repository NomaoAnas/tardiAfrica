// lib/features/reviews/domain/repositories/review_repository.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/entities/user_summary.dart';
import '../../../../core/errors/failures.dart';
import '../entities/review.dart';

abstract class ReviewRepository {
  /// Avis sur une livraison terminée, à propos de l'autre partie.
  Future<Either<Failure, Review>> createReview({
    required String requestId,
    required int rating,
    String? comment,
  });

  Future<Either<Failure, Paginated<Review>>> getUserReviews(String userId, {String? cursor});
}
