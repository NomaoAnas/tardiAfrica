// lib/features/reviews/data/repositories/review_repository_impl.dart
import 'package:fpdart/fpdart.dart';

import '../../../../core/entities/user_summary.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/review.dart';
import '../../domain/repositories/review_repository.dart';
import '../datasources/review_remote_datasource.dart';

class ReviewRepositoryImpl implements ReviewRepository {
  final ReviewRemoteDatasource remoteDatasource;

  const ReviewRepositoryImpl(this.remoteDatasource);

  Future<Either<Failure, T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Right(await run());
    } catch (error) {
      return Left(Failure.from(error));
    }
  }

  @override
  Future<Either<Failure, Review>> createReview({
    required String requestId,
    required int rating,
    String? comment,
  }) {
    return _guard(() => remoteDatasource.createReview(
          requestId: requestId,
          rating: rating,
          comment: comment,
        ));
  }

  @override
  Future<Either<Failure, Paginated<Review>>> getUserReviews(String userId, {String? cursor}) {
    return _guard(() => remoteDatasource.getUserReviews(userId, cursor: cursor));
  }
}
