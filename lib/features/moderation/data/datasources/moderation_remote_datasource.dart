// lib/features/moderation/data/datasources/moderation_remote_datasource.dart
import 'dart:typed_data';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/moderation_items.dart';

abstract class ModerationRemoteDatasource {
  Future<List<PendingVerification>> getPendingVerifications();
  Future<void> reviewVerification(String id, {required bool approve, String? note});
  Future<Uint8List> getVerificationDocument(String id, int index);
  Future<List<ModerationReport>> getReports(ReportStatus status);
  Future<void> resolveReport(String id, {required ReportStatus status, String? note});
}

class ModerationRemoteDatasourceImpl implements ModerationRemoteDatasource {
  final ApiClient _api;

  const ModerationRemoteDatasourceImpl(this._api);

  @override
  Future<List<PendingVerification>> getPendingVerifications() async {
    final json = await _api.get('/verification/pending');
    return [
      for (final raw in (json['requests'] as List?) ?? const [])
        PendingVerification.fromJson(raw as Map<String, dynamic>),
    ];
  }

  @override
  Future<void> reviewVerification(String id, {required bool approve, String? note}) async {
    await _api.patch('/verification/$id/review', body: {
      'status': approve ? 'approved' : 'rejected',
      'reviewNote': note,
    });
  }

  @override
  Future<Uint8List> getVerificationDocument(String id, int index) {
    return _api.getBytes('/verification/$id/documents/$index');
  }

  @override
  Future<List<ModerationReport>> getReports(ReportStatus status) async {
    final json = await _api.get('/reports', query: {'status': status.value, 'limit': 50});
    return [
      for (final raw in (json['reports'] as List?) ?? const [])
        ModerationReport.fromJson(raw as Map<String, dynamic>),
    ];
  }

  @override
  Future<void> resolveReport(String id, {required ReportStatus status, String? note}) async {
    await _api.patch('/reports/$id', body: {'status': status.value, 'resolutionNote': note});
  }
}
