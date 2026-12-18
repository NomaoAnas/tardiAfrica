// lib/features/profile/data/models/user_profile_model.dart
import '../../../../core/constants/app_enums.dart';
import '../../domain/entities/user_profile_entity.dart';

class UserProfileModel extends UserProfileEntity {
  const UserProfileModel({
    required super.userId,
    required super.publicId,
    required super.fullName,
    required super.email,
    super.phone,
    super.avatarUrl,
    super.country,
    super.city,
    super.ratingAvg,
    super.ratingCount,
    super.isVerified,
    super.verificationStatus,
  });

  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    return UserProfileModel(
      userId: (json['userId'] ?? json['id']) as String,
      publicId: json['publicId'] as String,
      fullName: json['fullName'] as String,
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String?,
      avatarUrl: json['avatarUrl'] as String?,
      country: json['country'] as String?,
      city: json['city'] as String?,
      ratingAvg: (json['ratingAvg'] as num?)?.toDouble() ?? 0,
      ratingCount: (json['ratingCount'] as num?)?.toInt() ?? 0,
      isVerified: json['isVerified'] as bool? ?? false,
      verificationStatus:
          VerificationStatusX.fromString(json['verificationStatus'] as String? ?? 'none'),
    );
  }
}
