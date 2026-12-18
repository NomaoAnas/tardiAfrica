// lib/features/requests/presentation/providers/request_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/network_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../trips/presentation/providers/trip_providers.dart';
import '../../data/datasources/request_remote_datasource.dart';
import '../../data/repositories/package_request_repository_impl.dart';
import '../../domain/entities/package_request_entity.dart';
import '../../domain/repositories/package_request_repository.dart';
import '../../domain/usecases/cancel_request_usecase.dart';
import '../../domain/usecases/create_request_usecase.dart';
import '../../domain/usecases/get_my_requests_usecase.dart';
import '../../domain/usecases/get_trip_requests_usecase.dart';
import '../../domain/usecases/request_tracking_usecases.dart';
import '../../domain/usecases/respond_to_request_usecase.dart';

// --- Infrastructure ---
final requestRemoteDatasourceProvider = Provider<RequestRemoteDatasource>((ref) {
  return RequestRemoteDatasourceImpl(ref.watch(apiClientProvider));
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
final getRequestDetailUsecaseProvider =
    Provider((ref) => GetRequestDetailUsecase(ref.watch(requestRepositoryProvider)));
final getReceivedRequestsUsecaseProvider =
    Provider((ref) => GetReceivedRequestsUsecase(ref.watch(requestRepositoryProvider)));
final deliverRequestUsecaseProvider =
    Provider((ref) => DeliverRequestUsecase(ref.watch(requestRepositoryProvider)));
final regenerateDeliveryCodeUsecaseProvider =
    Provider((ref) => RegenerateDeliveryCodeUsecase(ref.watch(requestRepositoryProvider)));

/// Remplace une demande par sa version à jour, en conservant l'ordre.
List<PackageRequestEntity> _replace(
  List<PackageRequestEntity> requests,
  PackageRequestEntity updated,
) {
  return [for (final r in requests) if (r.id == updated.id) updated else r];
}

// --- Liste paginée générique ---
class RequestListState {
  final List<PackageRequestEntity> requests;
  final bool isLoading;
  final bool isLoadingMore;
  final String? nextCursor;
  final String? errorMessage;

  /// Vrai dès qu'un premier chargement a abouti (même vide).
  final bool hasLoaded;

  const RequestListState({
    this.requests = const [],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.nextCursor,
    this.errorMessage,
    this.hasLoaded = false,
  });

  bool get hasMore => nextCursor != null;

  RequestListState copyWith({
    List<PackageRequestEntity>? requests,
    bool? isLoading,
    bool? isLoadingMore,
    String? nextCursor,
    bool clearCursor = false,
    String? errorMessage,
    bool clearError = false,
    bool? hasLoaded,
  }) {
    return RequestListState(
      requests: requests ?? this.requests,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      nextCursor: clearCursor ? null : (nextCursor ?? this.nextCursor),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      hasLoaded: hasLoaded ?? this.hasLoaded,
    );
  }
}

// --- État "Mes demandes" (expéditeur) ---
typedef MyRequestsState = RequestListState;

class MyRequestsNotifier extends StateNotifier<RequestListState> {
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
        super(const RequestListState());

  Future<void> loadMyRequests() async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _getMyRequests();
    if (!mounted) return;
    result.fold(
      (failure) => state = state.copyWith(isLoading: false, errorMessage: failure.message),
      (page) => state = RequestListState(
        requests: page.items,
        nextCursor: page.nextCursor,
        hasLoaded: true,
      ),
    );
  }

  Future<void> loadMore() async {
    if (!state.hasMore || state.isLoadingMore || state.isLoading) return;
    state = state.copyWith(isLoadingMore: true);
    final result = await _getMyRequests(cursor: state.nextCursor);
    if (!mounted) return;
    result.fold(
      (failure) => state = state.copyWith(isLoadingMore: false, errorMessage: failure.message),
      (page) => state = state.copyWith(
        isLoadingMore: false,
        requests: [...state.requests, ...page.items],
        nextCursor: page.nextCursor,
        clearCursor: page.nextCursor == null,
      ),
    );
  }

  /// Recharge seulement si la liste a déjà été affichée (mise à jour reçue
  /// en temps réel alors que l'écran est en mémoire).
  Future<void> refreshIfLoaded() async {
    if (state.hasLoaded) await loadMyRequests();
  }

  void upsert(PackageRequestEntity request) {
    if (state.requests.any((r) => r.id == request.id)) {
      state = state.copyWith(requests: _replace(state.requests, request));
    }
  }

  Future<bool> createRequest({
    required String tripId,
    required double weight,
    String? description,
    required String country,
    required String city,
    String? neighborhood,
    String? recipientName,
    String? recipientPhone,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _createRequest(
      tripId: tripId,
      weight: weight,
      description: description,
      country: country,
      city: city,
      neighborhood: neighborhood,
      recipientName: recipientName,
      recipientPhone: recipientPhone,
    );
    if (!mounted) return result.isRight();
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
    if (!mounted) return result.isRight();
    return result.fold(
      (failure) {
        state = state.copyWith(errorMessage: failure.message);
        return false;
      },
      (updated) {
        upsert(updated);
        return true;
      },
    );
  }
}

final myRequestsNotifierProvider = StateNotifierProvider<MyRequestsNotifier, RequestListState>((ref) {
  // Recréé au changement de compte : jamais de colis d’un autre membre à l’écran.
  ref.watch(authNotifierProvider.select((s) => s.user?.id));
  return MyRequestsNotifier(
    createRequest: ref.watch(createRequestUsecaseProvider),
    getMyRequests: ref.watch(getMyRequestsUsecaseProvider),
    cancelRequest: ref.watch(cancelRequestUsecaseProvider),
  );
});

// --- Colis reçus sur tous mes voyages (voyageur) ---
class ReceivedRequestsNotifier extends StateNotifier<RequestListState> {
  ReceivedRequestsNotifier(this._getReceived) : super(const RequestListState());

  final GetReceivedRequestsUsecase _getReceived;

  RequestStatus? _filter;
  RequestStatus? get filter => _filter;

  Future<void> load({RequestStatus? status}) async {
    _filter = status;
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _getReceived(status: status);
    if (!mounted) return;
    result.fold(
      (failure) => state = state.copyWith(isLoading: false, errorMessage: failure.message),
      (page) => state = RequestListState(
        requests: page.items,
        nextCursor: page.nextCursor,
        hasLoaded: true,
      ),
    );
  }

  Future<void> loadMore() async {
    if (!state.hasMore || state.isLoadingMore || state.isLoading) return;
    state = state.copyWith(isLoadingMore: true);
    final result = await _getReceived(cursor: state.nextCursor, status: _filter);
    if (!mounted) return;
    result.fold(
      (failure) => state = state.copyWith(isLoadingMore: false, errorMessage: failure.message),
      (page) => state = state.copyWith(
        isLoadingMore: false,
        requests: [...state.requests, ...page.items],
        nextCursor: page.nextCursor,
        clearCursor: page.nextCursor == null,
      ),
    );
  }

  Future<void> refreshIfLoaded() async {
    if (state.hasLoaded) await load(status: _filter);
  }

  void upsert(PackageRequestEntity request) {
    if (!state.requests.any((r) => r.id == request.id)) return;
    // Une demande qui ne correspond plus au filtre sort de la liste.
    final keep = _filter == null || request.status == _filter;
    state = state.copyWith(
      requests: keep
          ? _replace(state.requests, request)
          : state.requests.where((r) => r.id != request.id).toList(),
    );
  }
}

final receivedRequestsNotifierProvider =
    StateNotifierProvider<ReceivedRequestsNotifier, RequestListState>((ref) {
  // Recréé au changement de compte : jamais de colis d’un autre membre à l’écran.
  ref.watch(authNotifierProvider.select((s) => s.user?.id));
  return ReceivedRequestsNotifier(ref.watch(getReceivedRequestsUsecaseProvider));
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

  String? _tripId;

  TripRequestsNotifier({
    required GetTripRequestsUsecase getTripRequests,
    required RespondToRequestUsecase respondToRequest,
  })  : _getTripRequests = getTripRequests,
        _respondToRequest = respondToRequest,
        super(const TripRequestsState());

  Future<void> loadTripRequests(String tripId) async {
    // Changer de voyage ne doit pas afficher un instant les demandes du précédent.
    if (_tripId != tripId) state = const TripRequestsState();
    _tripId = tripId;
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _getTripRequests(tripId);
    if (!mounted) return;
    result.fold(
      (failure) => state = state.copyWith(isLoading: false, errorMessage: failure.message),
      (requests) => state = state.copyWith(isLoading: false, requests: requests),
    );
  }

  void upsert(PackageRequestEntity request) {
    if (state.requests.any((r) => r.id == request.id)) {
      state = state.copyWith(requests: _replace(state.requests, request));
    }
  }

  Future<bool> respond(String requestId, RequestStatus status) async {
    final result = await _respondToRequest(requestId: requestId, status: status);
    if (!mounted) return result.isRight();
    return result.fold(
      (failure) {
        state = state.copyWith(errorMessage: failure.message);
        return false;
      },
      (updated) {
        upsert(updated);
        return true;
      },
    );
  }
}

final tripRequestsNotifierProvider = StateNotifierProvider<TripRequestsNotifier, TripRequestsState>((ref) {
  // Recréé au changement de compte : jamais de colis d’un autre membre à l’écran.
  ref.watch(authNotifierProvider.select((s) => s.user?.id));
  return TripRequestsNotifier(
    getTripRequests: ref.watch(getTripRequestsUsecaseProvider),
    respondToRequest: ref.watch(respondToRequestUsecaseProvider),
  );
});

// --- Suivi détaillé ---
final requestDetailProvider =
    FutureProvider.autoDispose.family<RequestDetail, String>((ref, requestId) async {
  final result = await ref.watch(getRequestDetailUsecaseProvider)(requestId);
  return result.fold((failure) => throw Exception(failure.message), (detail) => detail);
});

/// Actions sur une demande, depuis n'importe quel écran.
///
/// Chaque action renvoie `null` en cas de succès, ou le message d'erreur à
/// afficher. La version à jour renvoyée par le serveur est propagée à toutes
/// les listes en mémoire, pour qu'un statut ne soit jamais affiché différemment
/// d'un écran à l'autre.
class RequestActions {
  RequestActions(this._ref);

  final Ref _ref;

  Future<String?> changeStatus(String requestId, RequestStatus status, {String? note}) {
    return _run(
      () => _ref.read(respondToRequestUsecaseProvider)(
        requestId: requestId,
        status: status,
        note: note,
      ),
      // Accepter ou libérer une réservation modifie le poids du voyage.
      touchesTripWeight: true,
    );
  }

  Future<String?> cancel(String requestId) => changeStatus(requestId, RequestStatus.cancelled);

  Future<String?> deliver(String requestId, String code) {
    return _run(() => _ref.read(deliverRequestUsecaseProvider)(requestId: requestId, code: code));
  }

  Future<String?> regenerateCode(String requestId) {
    return _run(() => _ref.read(regenerateDeliveryCodeUsecaseProvider)(requestId));
  }

  Future<String?> _run(
    Future<Either<Failure, PackageRequestEntity>> Function() action, {
    bool touchesTripWeight = false,
  }) async {
    final result = await action();
    return result.fold(
      (failure) => failure.message,
      (request) {
        propagate(request);
        if (touchesTripWeight) _ref.invalidate(tripDetailProvider(request.tripId));
        return null;
      },
    );
  }

  /// Diffuse une demande à jour à toutes les vues qui l'affichent.
  void propagate(PackageRequestEntity request) {
    _ref.read(myRequestsNotifierProvider.notifier).upsert(request);
    _ref.read(receivedRequestsNotifierProvider.notifier).upsert(request);
    _ref.read(tripRequestsNotifierProvider.notifier).upsert(request);
    _ref.invalidate(requestDetailProvider(request.id));
  }

  /// Une notification annonce un changement fait par l'autre partie : on
  /// recharge ce qui est déjà affiché.
  void onRemoteChange(String requestId) {
    _ref.invalidate(requestDetailProvider(requestId));
    _ref.read(myRequestsNotifierProvider.notifier).refreshIfLoaded();
    _ref.read(receivedRequestsNotifierProvider.notifier).refreshIfLoaded();
  }
}

final requestActionsProvider = Provider<RequestActions>((ref) => RequestActions(ref));
