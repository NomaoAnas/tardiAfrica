import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/network/appwrite_client.dart';
import '../../data/datasources/trip_remote_datasource.dart';
import '../../data/repositories/trip_repository_impl.dart';
import '../../domain/entities/trip_entity.dart';
import '../../domain/repositories/trip_repository.dart';
import '../../domain/usecases/create_trip_usecase.dart';
import '../../domain/usecases/delete_trip_usecase.dart';
import '../../domain/usecases/get_available_trips_usecase.dart';
import '../../domain/usecases/get_my_trips_usecase.dart';
import '../../domain/usecases/get_trip_by_id_usecase.dart';
import '../../domain/usecases/update_trip_status_usecase.dart';
import '../../domain/usecases/update_trip_usecase.dart';

// --- Infrastructure ---
final tripRemoteDatasourceProvider = Provider<TripRemoteDatasource>((ref) {
  return TripRemoteDatasourceImpl(AppwriteClientProvider.databases);
});

final tripRepositoryProvider = Provider<TripRepository>((ref) {
  return TripRepositoryImpl(ref.watch(tripRemoteDatasourceProvider));
});

// --- Usecases ---
final createTripUsecaseProvider = Provider((ref) => CreateTripUsecase(ref.watch(tripRepositoryProvider)));
final updateTripUsecaseProvider = Provider((ref) => UpdateTripUsecase(ref.watch(tripRepositoryProvider)));
final deleteTripUsecaseProvider = Provider((ref) => DeleteTripUsecase(ref.watch(tripRepositoryProvider)));
final updateTripStatusUsecaseProvider =
    Provider((ref) => UpdateTripStatusUsecase(ref.watch(tripRepositoryProvider)));
final getMyTripsUsecaseProvider = Provider((ref) => GetMyTripsUsecase(ref.watch(tripRepositoryProvider)));
final getTripByIdUsecaseProvider = Provider((ref) => GetTripByIdUsecase(ref.watch(tripRepositoryProvider)));
final getAvailableTripsUsecaseProvider =
    Provider((ref) => GetAvailableTripsUsecase(ref.watch(tripRepositoryProvider)));

// --- État "Mes voyages" ---
class MyTripsState {
  final List<TripEntity> trips;
  final bool isLoading;
  final String? errorMessage;

  const MyTripsState({this.trips = const [], this.isLoading = false, this.errorMessage});

  MyTripsState copyWith({List<TripEntity>? trips, bool? isLoading, String? errorMessage, bool clearError = false}) {
    return MyTripsState(
      trips: trips ?? this.trips,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class MyTripsNotifier extends StateNotifier<MyTripsState> {
  final CreateTripUsecase _createTrip;
  final UpdateTripUsecase _updateTrip;
  final DeleteTripUsecase _deleteTrip;
  final UpdateTripStatusUsecase _updateTripStatus;
  final GetMyTripsUsecase _getMyTrips;

  MyTripsNotifier({
    required CreateTripUsecase createTrip,
    required UpdateTripUsecase updateTrip,
    required DeleteTripUsecase deleteTrip,
    required UpdateTripStatusUsecase updateTripStatus,
    required GetMyTripsUsecase getMyTrips,
  })  : _createTrip = createTrip,
        _updateTrip = updateTrip,
        _deleteTrip = deleteTrip,
        _updateTripStatus = updateTripStatus,
        _getMyTrips = getMyTrips,
        super(const MyTripsState());

  Future<void> loadMyTrips(String ownerId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _getMyTrips(ownerId);
    result.fold(
      (failure) => state = state.copyWith(isLoading: false, errorMessage: failure.message),
      (trips) => state = state.copyWith(isLoading: false, trips: trips),
    );
  }

  Future<bool> createTrip({
    required String ownerId,
    required String departureCountry,
    required String departureCity,
    required String arrivalCountry,
    required String arrivalCity,
    required DateTime departureDate,
    required String departureTime,
    required double availableWeight,
    required double pricePerKg,
    String? description,
    DateTime? requestDeadline,
    String? dropZone,
    List<String>? acceptedPackageTypes,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _createTrip(
      ownerId: ownerId,
      departureCountry: departureCountry,
      departureCity: departureCity,
      arrivalCountry: arrivalCountry,
      arrivalCity: arrivalCity,
      departureDate: departureDate,
      departureTime: departureTime,
      availableWeight: availableWeight,
      pricePerKg: pricePerKg,
      description: description,
      requestDeadline: requestDeadline,
      dropZone: dropZone,
      acceptedPackageTypes: acceptedPackageTypes,
    );
    return result.fold(
      (failure) {
        state = state.copyWith(isLoading: false, errorMessage: failure.message);
        return false;
      },
      (trip) {
        state = state.copyWith(isLoading: false, trips: [trip, ...state.trips]);
        return true;
      },
    );
  }

  Future<bool> deleteTrip(String tripId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _deleteTrip(tripId);
    return result.fold(
      (failure) {
        state = state.copyWith(isLoading: false, errorMessage: failure.message);
        return false;
      },
      (_) {
        state = state.copyWith(
          isLoading: false,
          trips: state.trips.where((t) => t.id != tripId).toList(),
        );
        return true;
      },
    );
  }

  Future<bool> updateTripStatus(String tripId, TripStatus status) async {
    final result = await _updateTripStatus(tripId: tripId, status: status);
    return result.fold(
      (failure) {
        state = state.copyWith(errorMessage: failure.message);
        return false;
      },
      (_) {
        state = state.copyWith(
          trips: [
            for (final t in state.trips)
              if (t.id == tripId)
                TripEntity(
                  id: t.id,
                  ownerId: t.ownerId,
                  departureCountry: t.departureCountry,
                  departureCity: t.departureCity,
                  arrivalCountry: t.arrivalCountry,
                  arrivalCity: t.arrivalCity,
                  departureDate: t.departureDate,
                  departureTime: t.departureTime,
                  availableWeight: t.availableWeight,
                  pricePerKg: t.pricePerKg,
                  description: t.description,
                  requestDeadline: t.requestDeadline,
                  dropZone: t.dropZone,
                  acceptedPackageTypes: t.acceptedPackageTypes,
                  status: status,
                  createdAt: t.createdAt,
                )
              else
                t,
          ],
        );
        return true;
      },
    );
  }
}

final myTripsNotifierProvider = StateNotifierProvider<MyTripsNotifier, MyTripsState>((ref) {
  return MyTripsNotifier(
    createTrip: ref.watch(createTripUsecaseProvider),
    updateTrip: ref.watch(updateTripUsecaseProvider),
    deleteTrip: ref.watch(deleteTripUsecaseProvider),
    updateTripStatus: ref.watch(updateTripStatusUsecaseProvider),
    getMyTrips: ref.watch(getMyTripsUsecaseProvider),
  );
});

/// Détail d'un voyage
final tripDetailProvider = FutureProvider.family<TripEntity, String>((ref, tripId) async {
  final usecase = ref.watch(getTripByIdUsecaseProvider);
  final result = await usecase(tripId);
  return result.fold(
    (failure) => throw Exception(failure.message),
    (trip) => trip,
  );
});

/// Feed des voyages disponibles pour l'accueil / recherche
final availableTripsProvider = FutureProvider.autoDispose<List<TripEntity>>((ref) async {
  final usecase = ref.watch(getAvailableTripsUsecaseProvider);
  final result = await usecase();
  return result.fold(
    (failure) => throw Exception(failure.message),
    (trips) => trips,
  );
});