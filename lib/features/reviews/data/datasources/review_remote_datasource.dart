// lib/features/reviews/data/datasources/review_remote_datasource.dart
import '../../../../core/entities/user_summary.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/review.dart';

abstract class ReviewRemoteDatasource {
  Future<Review> createReview({required String requestId, required int rating, String? comment});
  Future<Paginated<Review>> getUserReviews(String userId, {String? cursor});
}

class ReviewRemoteDatasourceImpl implements ReviewRemoteDatasource {
  final ApiClient _api;

  const ReviewRemoteDatasourceImpl(this._api);

  @override
  Future<Review> createReview({
    required String requestId,
    required int rating,
    String? comment,
  }) async {
    final json = await _api.post('/reviews', body: {
      'requestId': requestId,
      'rating': rating,
      'comment': comment,
    });
    return Review.fromJson(json['review'] as Map<String, dynamic>);
  }

  @override
  Future<Paginated<Review>> getUserReviews(String userId, {String? cursor}) async {
    final json = await _api.get('/reviews/user/$userId', query: {'limit': 20, 'cursor': cursor});
    return Paginated(
      [
        for (final raw in (json['reviews'] as List?) ?? const [])
          Review.fromJson(raw as Map<String, dynamic>),
      ],
      nextCursor: json['nextCursor'] as String?,
    );
  }
}
