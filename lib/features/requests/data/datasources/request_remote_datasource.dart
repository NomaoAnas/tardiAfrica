// lib/features/requests/data/datasources/request_remote_datasource.dart
import '../../../../core/constants/app_enums.dart';
import '../../../../core/entities/user_summary.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/package_request_entity.dart';
import '../models/package_request_model.dart';

abstract class RequestRemoteDatasource {
  Future<PackageRequestModel> createRequest(Map<String, dynamic> data);
  Future<Paginated<PackageRequestModel>> getMyRequests({String? cursor, RequestStatus? status});
  Future<Paginated<PackageRequestModel>> getReceivedRequests({
    String? cursor,
    RequestStatus? status,
  });
  Future<List<PackageRequestModel>> getTripRequests(String tripId);
  Future<RequestDetail> getRequest(String requestId);
  Future<PackageRequestModel> updateStatus(String requestId, RequestStatus status, {String? note});
  Future<PackageRequestModel> deliver(String requestId, String code);
  Future<PackageRequestModel> regenerateDeliveryCode(String requestId);
}

class RequestRemoteDatasourceImpl implements RequestRemoteDatasource {
  final ApiClient _api;

  const RequestRemoteDatasourceImpl(this._api);

  static const _pageSize = 30;

  List<PackageRequestModel> _parseList(Map<String, dynamic> json) {
    final raw = (json['requests'] as List?) ?? const [];
    return raw
        .map((item) => PackageRequestModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Paginated<PackageRequestModel> _parsePage(Map<String, dynamic> json) =>
      Paginated(_parseList(json), nextCursor: json['nextCursor'] as String?);

  PackageRequestModel _parseOne(Map<String, dynamic> json) =>
      PackageRequestModel.fromJson(json['request'] as Map<String, dynamic>);

  @override
  Future<PackageRequestModel> createRequest(Map<String, dynamic> data) async {
    // `senderId` et `tripOwnerId` sont déduits côté serveur (token + voyage) :
    // les envoyer permettrait d'usurper une identité.
    final body = Map<String, dynamic>.from(data)
      ..remove('senderId')
      ..remove('tripOwnerId')
      ..remove('status')
      ..remove('createdAt');

    return _parseOne(await _api.post('/requests', body: body));
  }

  @override
  Future<Paginated<PackageRequestModel>> getMyRequests({
    String? cursor,
    RequestStatus? status,
  }) async {
    return _parsePage(await _api.get('/requests/mine', query: {
      'limit': _pageSize,
      'cursor': cursor,
      'status': status?.value,
    }));
  }

  @override
  Future<Paginated<PackageRequestModel>> getReceivedRequests({
    String? cursor,
    RequestStatus? status,
  }) async {
    return _parsePage(await _api.get('/requests/received', query: {
      'limit': _pageSize,
      'cursor': cursor,
      'status': status?.value,
    }));
  }

  @override
  Future<List<PackageRequestModel>> getTripRequests(String tripId) async {
    return _parseList(await _api.get('/requests/trip/$tripId'));
  }

  @override
  Future<RequestDetail> getRequest(String requestId) async {
    final json = await _api.get('/requests/$requestId');
    return RequestDetail(
      request: _parseOne(json),
      canReview: json['canReview'] as bool? ?? false,
    );
  }

  /// Un seul endpoint pilote les transitions : c'est le serveur qui décide si
  /// l'appelant a le droit d'accepter, refuser, prendre en charge ou annuler.
  @override
  Future<PackageRequestModel> updateStatus(
    String requestId,
    RequestStatus status, {
    String? note,
  }) async {
    return _parseOne(await _api.patch('/requests/$requestId/status', body: {
      'status': status.value,
      if (note != null) 'note': note,
    }));
  }

  @override
  Future<PackageRequestModel> deliver(String requestId, String code) async {
    return _parseOne(await _api.post('/requests/$requestId/deliver', body: {'code': code}));
  }

  @override
  Future<PackageRequestModel> regenerateDeliveryCode(String requestId) async {
    return _parseOne(await _api.post('/requests/$requestId/delivery-code'));
  }
}
