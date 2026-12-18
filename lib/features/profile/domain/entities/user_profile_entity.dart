// lib/features/profile/domain/entities/user_profile_entity.dart
import 'package:equatable/equatable.dart';
import '../../../../core/constants/app_enums.dart';

class UserProfileEntity extends Equatable {
  final String userId;
  final String publicId;
  final String fullName;
  final String email;
  final String? phone;
  final String? avatarUrl;
  final String? country;
  final String? city;
  final double ratingAvg;
  final int ratingCount;
  final bool isVerified; // email/OTP confirmé
  final VerificationStatus verificationStatus; // badge identité

  const UserProfileEntity({
    required this.userId,
    required this.publicId,
    required this.fullName,
    required this.email,
    this.phone,
    this.avatarUrl,
    this.country,
    this.city,
    this.ratingAvg = 0,
    this.ratingCount = 0,
    this.isVerified = false,
    this.verificationStatus = VerificationStatus.none,
  });

  UserProfileEntity copyWith({
    String? fullName,
    String? publicId,
    String? phone,
    String? avatarUrl,
    String? country,
    String? city,
    VerificationStatus? verificationStatus,
  }) {
    return UserProfileEntity(
      userId: userId,
      publicId: publicId ?? this.publicId,
      fullName: fullName ?? this.fullName,
      email: email,
      phone: phone ?? this.phone,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      country: country ?? this.country,
      city: city ?? this.city,
      ratingAvg: ratingAvg,
      ratingCount: ratingCount,
      isVerified: isVerified,
      verificationStatus: verificationStatus ?? this.verificationStatus,
    );
  }

  @override
  List<Object?> get props => [
        userId,
        publicId,
        fullName,
        email,
        phone,
        avatarUrl,
        country,
        city,
        ratingAvg,
        ratingCount,
        isVerified,
        verificationStatus,
      ];
}