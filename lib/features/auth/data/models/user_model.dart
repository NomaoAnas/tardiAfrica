// lib/features/auth/data/models/user_model.dart
import 'package:appwrite/models.dart' as models;
import '../../domain/entities/user_entity.dart';

class UserModel extends UserEntity {
  const UserModel({
    required super.id,
    required super.fullName,
    required super.email,
    required super.phone,
  });

  factory UserModel.fromAppwrite(models.User account) {
    return UserModel(
      id: account.$id,
      fullName: account.name,
      email: account.email,
      phone: account.phone,
    );
  } 
}