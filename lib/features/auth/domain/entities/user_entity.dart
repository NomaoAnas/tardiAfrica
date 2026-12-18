// lib/features/auth/domain/entities/user_entity.dart
import 'package:equatable/equatable.dart';

import '../../../../core/constants/app_enums.dart';

class UserEntity extends Equatable {
  final String id;
  final String fullName;
  final String email;
  final String phone;
  final UserRole role;

  const UserEntity({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    this.role = UserRole.user,
  });

  bool get isAdmin => role == UserRole.admin;

  @override
  List<Object?> get props => [id, fullName, email, phone, role];
}