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