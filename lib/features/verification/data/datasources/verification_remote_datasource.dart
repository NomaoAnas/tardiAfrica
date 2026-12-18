// lib/features/verification/data/datasources/verification_remote_datasource.dart
import '../../../../core/constants/app_enums.dart';
import '../../../../core/network/api_client.dart';
import '../models/verification_request_model.dart';

abstract class VerificationRemoteDatasource {
  Future<VerificationRequestModel> submitRequest({
    required List<String> documentFilePaths,
    required VerificationDocumentType documentType,
  });

  Future<VerificationRequestModel?> getMyLatestRequest();

  Future<VerificationStatus> getUserStatus(String userId);
}

class VerificationRemoteDatasourceImpl implements VerificationRemoteDatasource {
  final ApiClient _api;

  const VerificationRemoteDatasourceImpl(this._api);

  /// Les pieces d'identite partent en multipart vers l'API Node, qui les
  /// depose dans un bucket Appwrite prive : contrairement a l'ancien flux,
  /// elles ne sont jamais accessibles via une URL publique.
  @override
  Future<VerificationRequestModel> submitRequest({
    required List<String> documentFilePaths,
    required VerificationDocumentType documentType,
  }) async {
    final json = await _api.upload(
      '/verification',
      field: 'documents',
      filePaths: documentFilePaths,
      fields: {'documentType': documentType.value},
    );
    return VerificationRequestModel.fromJson(json['request'] as Map<String, dynamic>);
  }

  @override
  Future<VerificationRequestModel?> getMyLatestRequest() async {
    final json = await _api.get('/verification/me');
    final request = json['request'];
    if (request == null) return null;
    return VerificationRequestModel.fromJson(request as Map<String, dynamic>);
  }

  @override
  Future<VerificationStatus> getUserStatus(String userId) async {
    final json = await _api.get('/verification/status/$userId');
    return VerificationStatusX.fromString(json['status'] as String? ?? 'none');
  }
}
