// lib/features/reviews/domain/entities/review.dart
import 'package:equatable/equatable.dart';

import '../../../../core/entities/user_summary.dart';

class Review extends Equatable {
  final String id;
  final String requestId;
  final String authorId;
  final String targetId;
  final int rating;
  final String? comment;

  /// Rôle de l'auteur dans l'échange : `sender` ou `traveler`.
  final String role;
  final UserSummary? author;
  final DateTime createdAt;

  const Review({
    required this.id,
    required this.requestId,
    required this.authorId,
    required this.targetId,
    required this.rating,
    this.comment,
    required this.role,
    this.author,
    required this.createdAt,
  });

  factory Review.fromJson(Map<String, dynamic> json) {
    return Review(
      id: json['id'] as String,
      requestId: json['requestId'] as String,
      authorId: json['authorId'] as String,
      targetId: json['targetId'] as String,
      rating: (json['rating'] as num).toInt(),
      comment: json['comment'] as String?,
      role: json['role'] as String? ?? 'sender',
      author: UserSummary.tryParse(json['author']),
      createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
    );
  }

  @override
  List<Object?> get props => [id, rating, comment, createdAt];
}
