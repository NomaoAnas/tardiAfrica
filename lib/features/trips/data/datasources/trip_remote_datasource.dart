import 'package:flutter/foundation.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/network/api_client.dart';
import '../models/trip_model.dart';

abstract class TripRemoteDatasource {
  Future<TripModel> createTrip(Map<String, dynamic> data);
  Future<TripModel> updateTrip(String tripId, Map<String, dynamic> data);
  Future<void> updateTripStatus(String tripId, TripStatus status);
  Future<void> deleteTrip(String tripId);
  Future<TripModel> getTripById(String tripId);
  Future<List<TripModel>> getMyTrips();
  Future<List<TripModel>> getUserTrips(String userId);
  Future<List<TripModel>> getAvailableTrips({int limit = 20});
  Future<List<TripModel>> searchTrips({
    String? departureCountry,
    String? departureCity,
    String? arrivalCountry,
    String? arrivalCity,
    DateTime? date,
  });
}

class TripRemoteDatasourceImpl implements TripRemoteDatasource {
  final ApiClient _api;

  const TripRemoteDatasourceImpl(this._api);

  /// Convertit la liste renvoyée par l'API en `TripModel`, en ignorant les
  /// entrées incomplètes plutôt que de faire échouer tout le feed.
  List<TripModel> _parseList(Map<String, dynamic> json) {
    final raw = (json['trips'] as List?) ?? const [];
    final trips = <TripModel>[];

    for (final item in raw) {
      try {
        trips.add(TripModel.fromJson(item as Map<String, dynamic>));
      } catch (e) {
        debugPrint('Voyage ignoré (données invalides) : $e');
      }
    }
    return trips;
  }

  TripModel _parseOne(Map<String, dynamic> json) =>
      TripModel.fromJson(json['trip'] as Map<String, dynamic>);

  @override
  Future<TripModel> createTrip(Map<String, dynamic> data) async {
    // `ownerId` est déterminé par le serveur à partir du token : l'envoyer
    // depuis le client n'aurait aucune valeur de sécurité.
    final body = Map<String, dynamic>.from(data)..remove('ownerId');
    body['currency'] ??= 'FCFA';

    return _parseOne(await _api.post('/trips', body: body));
  }

  @override
  Future<TripModel> updateTrip(String tripId, Map<String, dynamic> data) async {
    return _parseOne(await _api.patch('/trips/$tripId', body: data));
  }

  @override
  Future<void> updateTripStatus(String tripId, TripStatus status) async {
    await _api.patch('/trips/$tripId/status', body: {'status': status.value});
  }

  @override
  Future<void> deleteTrip(String tripId) async {
    await _api.delete('/trips/$tripId');
  }

  @override
  Future<TripModel> getTripById(String tripId) async {
    return _parseOne(await _api.get('/trips/$tripId'));
  }

  @override
  Future<List<TripModel>> getMyTrips() async {
    return _parseList(await _api.get('/trips/mine'));
  }

  /// Voyages publics d'un autre membre (profil public).
  @override
  Future<List<TripModel>> getUserTrips(String userId) async {
    return _parseList(await _api.get('/trips/user/$userId'));
  }

  @override
  Future<List<TripModel>> getAvailableTrips({int limit = 20}) async {
    return _parseList(await _api.get('/trips', query: {'limit': limit}));
  }

  @override
  Future<List<TripModel>> searchTrips({
    String? departureCountry,
    String? departureCity,
    String? arrivalCountry,
    String? arrivalCity,
    DateTime? date,
  }) async {
    String? clean(String? value) {
      final trimmed = value?.trim();
      return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
    }

    return _parseList(await _api.get('/trips/search', query: {
      'departureCountry': clean(departureCountry),
      'departureCity': clean(departureCity),
      'arrivalCountry': clean(arrivalCountry),
      'arrivalCity': clean(arrivalCity),
      // Date seule (AAAA-MM-JJ) : le jour choisi ne doit pas glisser d'un
      // fuseau horaire à l'autre entre l'appareil et le serveur.
      'date': date == null
          ? null
          : '${date.year.toString().padLeft(4, '0')}-'
              '${date.month.toString().padLeft(2, '0')}-'
              '${date.day.toString().padLeft(2, '0')}',
    }));
  }
}
