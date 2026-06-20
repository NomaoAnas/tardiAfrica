// lib/features/requests/presentation/providers/request_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/network/appwrite_client.dart';
import '../../data/datasources/request_remote_datasource.dart';
import '../../data/repositories/package_request_repository_impl.dart';
import '../../domain/entities/package_request_entity.dart';
import '../../domain/repositories/package_request_repository.dart';
import '../../domain/usecases/cancel_request_usecase.dart';
import '../../domain/usecases/create_request_usecase.dart';
import '../../domain/usecases/get_my_requests_usecase.dart';
import '../../domain/usecases/get_trip_requests_usecase.dart';
import '../../domain/usecases/respond_to_request_usecase.dart';

// --- Infrastructure ---
final requestRemoteDatasourceProvider = Provider<RequestRemoteDatasource>((ref) {
  return RequestRemoteDatasourceImpl(AppwriteClientProvider.databases);
});

final requestRepositoryProvider = Provider<PackageRequestRepository>((ref) {
  return PackageRequestRepositoryImpl(ref.watch(requestRemoteDatasourceProvider));
});

// --- Usecases ---
final createRequestUsecaseProvider = Provider((ref) => CreateRequestUsecase(ref.watch(requestRepositoryProvider)));
final getMyRequestsUsecaseProvider = Provider((ref) => GetMyRequestsUsecase(ref.watch(requestRepositoryProvider)));
final getTripRequestsUsecaseProvider =
    Provider((ref) => GetTripRequestsUsecase(ref.watch(requestRepositoryProvider)));
final respondToRequestUsecaseProvider =
    Provider((ref) => RespondToRequestUsecase(ref.watch(requestRepositoryProvider)));
final cancelRequestUsecaseProvider = Provider((ref) => CancelRequestUsecase(ref.watch(requestRepositoryProvider)));

// --- État "Mes demandes" (expéditeur) ---
class MyRequestsState {
  final List<PackageRequestEntity> requests;
  final bool isLoading;
  final String? errorMessage;

  const MyRequestsState({this.requests = const [], this.isLoading = false, this.errorMessage});

  MyRequestsState copyWith({List<PackageRequestEntity>? requests, bool? isLoading, String? errorMessage, bool clearError = false}) {
    return MyRequestsState(
      requests: requests ?? this.requests,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class MyRequestsNotifier extends StateNotifier<MyRequestsState> {
  final CreateRequestUsecase _createRequest;
  final GetMyRequestsUsecase _getMyRequests;
  final CancelRequestUsecase _cancelRequest;

  MyRequestsNotifier({
    required CreateRequestUsecase createRequest,
    required GetMyRequestsUsecase getMyRequests,
    required CancelRequestUsecase cancelRequest,
  })  : _createRequest = createRequest,
        _getMyRequests = getMyRequests,
        _cancelRequest = cancelRequest,
        super(const MyRequestsState());

  Future<void> loadMyRequests(String senderId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _getMyRequests(senderId);
    result.fold(
      (failure) => state = state.copyWith(isLoading: false, errorMessage: failure.message),
      (requests) => state = state.copyWith(isLoading: false, requests: requests),
    );
  }

  Future<bool> createRequest({
    required String tripId,
    required String tripOwnerId,
    required String senderId,
    required double weight,
    String? description,
    required String country,
    required String city,
    String? neighborhood,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _createRequest(
      tripId: tripId,
      tripOwnerId: tripOwnerId,
      senderId: senderId,
      weight: weight,
      description: description,
      country: country,
      city: city,
      neighborhood: neighborhood,
    );
    return result.fold(
      (failure) {
        state = state.copyWith(isLoading: false, errorMessage: failure.message);
        return false;
      },
      (request) {
        state = state.copyWith(isLoading: false, requests: [request, ...state.requests]);
        return true;
      },
    );
  }

  Future<bool> cancelRequest(String requestId) async {
    final result = await _cancelRequest(requestId);
    return result.fold(
      (failure) {
        state = state.copyWith(errorMessage: failure.message);
        return false;
      },
      (_) {
        state = state.copyWith(
          requests: [
            for (final r in state.requests)
              if (r.id == requestId)
                PackageRequestEntity(
                  id: r.id,
                  tripId: r.tripId,
                  tripOwnerId: r.tripOwnerId,
                  senderId: r.senderId,
                  weight: r.weight,
                  description: r.description,
                  country: r.country,
                  city: r.city,
                  neighborhood: r.neighborhood,
                  status: RequestStatus.cancelled,
                  createdAt: r.createdAt,
                )
              else
                r,
          ],
        );
        return true;
      },
    );
  }
}

final myRequestsNotifierProvider = StateNotifierProvider<MyRequestsNotifier, MyRequestsState>((ref) {
  return MyRequestsNotifier(
    createRequest: ref.watch(createRequestUsecaseProvider),
    getMyRequests: ref.watch(getMyRequestsUsecaseProvider),
    cancelRequest: ref.watch(cancelRequestUsecaseProvider),
  );
});

// --- État "Demandes reçues sur un voyage" (voyageur) ---
class TripRequestsState {
  final List<PackageRequestEntity> requests;
  final bool isLoading;
  final String? errorMessage;

  const TripRequestsState({this.requests = const [], this.isLoading = false, this.errorMessage});

  TripRequestsState copyWith({List<PackageRequestEntity>? requests, bool? isLoading, String? errorMessage, bool clearError = false}) {
    return TripRequestsState(
      requests: requests ?? this.requests,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class TripRequestsNotifier extends StateNotifier<TripRequestsState> {
  final GetTripRequestsUsecase _getTripRequests;
  final RespondToRequestUsecase _respondToRequest;

  TripRequestsNotifier({
    required GetTripRequestsUsecase getTripRequests,
    required RespondToRequestUsecase respondToRequest,
  })  : _getTripRequests = getTripRequests,
        _respondToRequest = respondToRequest,
        super(const TripRequestsState());

  Future<void> loadTripRequests(String tripId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _getTripRequests(tripId);
    result.fold(
      (failure) => state = state.copyWith(isLoading: false, errorMessage: failure.message),
      (requests) => state = state.copyWith(isLoading: false, requests: requests),
    );
  }

  Future<bool> respond(String requestId, RequestStatus status) async {
    final result = await _respondToRequest(requestId: requestId, status: status);
    return result.fold(
      (failure) {
        state = state.copyWith(errorMessage: failure.message);
        return false;
      },
      (_) {
        state = state.copyWith(
          requests: [
            for (final r in state.requests)
              if (r.id == requestId)
                PackageRequestEntity(
                  id: r.id,
                  tripId: r.tripId,
                  tripOwnerId: r.tripOwnerId,
                  senderId: r.senderId,
                  weight: r.weight,
                  description: r.description,
                  country: r.country,
                  city: r.city,
                  neighborhood: r.neighborhood,
                  status: status,
                  createdAt: r.createdAt,
                )
              else
                r,
          ],
        );
        return true;
      },
    );
  }
}

final tripRequestsNotifierProvider = StateNotifierProvider<TripRequestsNotifier, TripRequestsState>((ref) {
  return TripRequestsNotifier(
    getTripRequests: ref.watch(getTripRequestsUsecaseProvider),
    respondToRequest: ref.watch(respondToRequestUsecaseProvider),
  );
});