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

  factory UserProfileModel.fromMap(Map<String, dynamic> map) {
    return UserProfileModel(
      userId: map['userId'] as String,
      publicId: map['publicId'] as String,
      fullName: map['fullName'] as String,
      email: map['email'] as String,
      phone: map['phone'] as String?,
      avatarUrl: map['avatarUrl'] as String?,
      country: map['country'] as String?,
      city: map['city'] as String?,
      ratingAvg: (map['ratingAvg'] as num?)?.toDouble() ?? 0,
      ratingCount: (map['ratingCount'] as num?)?.toInt() ?? 0,
      isVerified: map['isVerified'] as bool? ?? false,
      verificationStatus: VerificationStatusX.fromString(map['verificationStatus'] as String? ?? 'none'),
    );
  }
}