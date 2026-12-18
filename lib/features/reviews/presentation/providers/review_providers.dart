// lib/features/reviews/presentation/providers/review_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/entities/user_summary.dart';
import '../../../../core/network/network_providers.dart';
import '../../../profile/presentation/providers/profile_providers.dart';
import '../../../requests/presentation/providers/request_providers.dart';
import '../../data/datasources/review_remote_datasource.dart';
import '../../data/repositories/review_repository_impl.dart';
import '../../domain/entities/review.dart';
import '../../domain/repositories/review_repository.dart';
import '../../domain/usecases/review_usecases.dart';

final reviewRepositoryProvider = Provider<ReviewRepository>((ref) {
  return ReviewRepositoryImpl(ReviewRemoteDatasourceImpl(ref.watch(apiClientProvider)));
});

final createReviewUsecaseProvider =
    Provider((ref) => CreateReviewUsecase(ref.watch(reviewRepositoryProvider)));
final getUserReviewsUsecaseProvider =
    Provider((ref) => GetUserReviewsUsecase(ref.watch(reviewRepositoryProvider)));

/// Premiers avis reçus par un membre (profil public).
final userReviewsProvider =
    FutureProvider.autoDispose.family<Paginated<Review>, String>((ref, userId) async {
  final result = await ref.watch(getUserReviewsUsecaseProvider)(userId);
  return result.fold((failure) => throw Exception(failure.message), (page) => page);
});

/// Publie un avis. Renvoie `null` en cas de succès, sinon le message d'erreur.
Future<String?> submitReview(
  WidgetRef ref, {
  required String requestId,
  required int rating,
  String? comment,
}) async {
  final result = await ref.read(createReviewUsecaseProvider)(
    requestId: requestId,
    rating: rating,
    comment: comment,
  );
  return result.fold((failure) => failure.message, (review) {
    // La note moyenne du membre et l'invitation à noter ont changé.
    ref.invalidate(userReviewsProvider(review.targetId));
    ref.invalidate(profileByUserIdProvider(review.targetId));
    ref.invalidate(requestDetailProvider(requestId));
    return null;
  });
}
