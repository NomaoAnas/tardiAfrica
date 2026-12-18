import 'package:equatable/equatable.dart';

import '../constants/app_enums.dart';

/// Résumé public d'un membre, embarqué par l'API dans les demandes, les
/// conversations et les avis : l'écran l'affiche sans charger le profil
/// complet de chaque personne.
class UserSummary extends Equatable {
  final String id;
  final String publicId;
  final String fullName;
  final String? avatarUrl;
  final VerificationStatus verificationStatus;
  final double ratingAvg;
  final int ratingCount;

  const UserSummary({
    required this.id,
    required this.publicId,
    required this.fullName,
    this.avatarUrl,
    this.verificationStatus = VerificationStatus.none,
    this.ratingAvg = 0,
    this.ratingCount = 0,
  });

  bool get isVerified => verificationStatus == VerificationStatus.approved;

  factory UserSummary.fromJson(Map<String, dynamic> json) {
    return UserSummary(
      id: json['id'] as String,
      publicId: json['publicId'] as String? ?? '',
      fullName: json['fullName'] as String? ?? 'Membre TardiAfrica',
      avatarUrl: json['avatarUrl'] as String?,
      verificationStatus:
          VerificationStatusX.fromString(json['verificationStatus'] as String? ?? 'none'),
      ratingAvg: (json['ratingAvg'] as num?)?.toDouble() ?? 0,
      ratingCount: (json['ratingCount'] as num?)?.toInt() ?? 0,
    );
  }

  /// Lecture tolérante : `null` si le champ est absent ou mal formé.
  static UserSummary? tryParse(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    try {
      return UserSummary.fromJson(json);
    } catch (_) {
      return null;
    }
  }

  @override
  List<Object?> get props =>
      [id, publicId, fullName, avatarUrl, verificationStatus, ratingAvg, ratingCount];
}

/// Page d'une liste paginée par curseur.
class Paginated<T> {
  final List<T> items;
  final String? nextCursor;

  const Paginated(this.items, {this.nextCursor});

  bool get hasMore => nextCursor != null;
}
