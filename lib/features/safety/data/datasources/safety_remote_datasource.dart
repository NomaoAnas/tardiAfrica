// lib/features/safety/data/datasources/safety_remote_datasource.dart
import '../../../../core/constants/app_enums.dart';
import '../../../../core/entities/user_summary.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/relationship.dart';

abstract class SafetyRemoteDatasource {
  Future<void> report({
    required ReportTargetType targetType,
    required String targetId,
    required ReportReason reason,
    String? details,
  });
  Future<void> blockUser(String userId);
  Future<void> unblockUser(String userId);
  Future<List<UserSummary>> getBlockedUsers();
  Future<Relationship> getRelationship(String userId);
}

class SafetyRemoteDatasourceImpl implements SafetyRemoteDatasource {
  final ApiClient _api;

  const SafetyRemoteDatasourceImpl(this._api);

  @override
  Future<void> report({
    required ReportTargetType targetType,
    required String targetId,
    required ReportReason reason,
    String? details,
  }) async {
    await _api.post('/reports', body: {
      'targetType': targetType.value,
      'targetId': targetId,
      'reason': reason.value,
      'details': details,
    });
  }

  @override
  Future<void> blockUser(String userId) async {
    await _api.post('/profiles/$userId/block');
  }

  @override
  Future<void> unblockUser(String userId) async {
    await _api.delete('/profiles/$userId/block');
  }

  @override
  Future<List<UserSummary>> getBlockedUsers() async {
    final json = await _api.get('/profiles/me/blocked');
    return [
      for (final raw in (json['users'] as List?) ?? const [])
        UserSummary.fromJson(raw as Map<String, dynamic>),
    ];
  }

  @override
  Future<Relationship> getRelationship(String userId) async {
    final json = await _api.get('/profiles/$userId/relationship');
    return Relationship(
      blockedByMe: json['blockedByMe'] as bool? ?? false,
      blockedMe: json['blockedMe'] as bool? ?? false,
    );
  }
}
