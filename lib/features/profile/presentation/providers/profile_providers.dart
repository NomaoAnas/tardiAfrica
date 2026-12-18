// lib/features/profile/presentation/providers/profile_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/demo/demo_bridge.dart';
import '../../../../core/network/network_providers.dart';
import '../../data/datasources/profile_remote_datasource.dart';
import '../../data/repositories/profile_repository_impl.dart';
import '../../domain/entities/user_profile_entity.dart';
import '../../domain/repositories/profile_repository.dart';
import '../../domain/usecases/check_public_id_availability_usecase.dart';
import '../../domain/usecases/get_profile_by_public_id_usecase.dart';
import '../../domain/usecases/get_profile_usecase.dart';
import '../../domain/usecases/update_profile_usecase.dart';
import '../../domain/usecases/upload_avatar_usecase.dart';

// --- Infrastructure ---
final profileRemoteDatasourceProvider = Provider<ProfileRemoteDatasource>((ref) {
  return ProfileRemoteDatasourceImpl(ref.watch(apiClientProvider));
});

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepositoryImpl(ref.watch(profileRemoteDatasourceProvider));
});

// --- Usecases ---
final getProfileUsecaseProvider = Provider((ref) => GetProfileUsecase(ref.watch(profileRepositoryProvider)));
final getProfileByPublicIdUsecaseProvider =
    Provider((ref) => GetProfileByPublicIdUsecase(ref.watch(profileRepositoryProvider)));
final updateProfileUsecaseProvider =
    Provider((ref) => UpdateProfileUsecase(ref.watch(profileRepositoryProvider)));
final checkPublicIdAvailabilityUsecaseProvider =
    Provider((ref) => CheckPublicIdAvailabilityUsecase(ref.watch(profileRepositoryProvider)));
final uploadAvatarUsecaseProvider =
    Provider((ref) => UploadAvatarUsecase(ref.watch(profileRepositoryProvider)));

// --- État du profil courant (mon profil) ---
class MyProfileState {
  final UserProfileEntity? profile;
  final bool isLoading;
  final String? errorMessage;

  const MyProfileState({this.profile, this.isLoading = false, this.errorMessage});

  MyProfileState copyWith({UserProfileEntity? profile, bool? isLoading, String? errorMessage, bool clearError = false}) {
    return MyProfileState(
      profile: profile ?? this.profile,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class MyProfileNotifier extends StateNotifier<MyProfileState> {
  final GetProfileUsecase _getProfile;
  final UpdateProfileUsecase _updateProfile;
  final CheckPublicIdAvailabilityUsecase _checkPublicId;
  final UploadAvatarUsecase _uploadAvatar;

  MyProfileNotifier({
    required GetProfileUsecase getProfile,
    required UpdateProfileUsecase updateProfile,
    required CheckPublicIdAvailabilityUsecase checkPublicId,
    required UploadAvatarUsecase uploadAvatar,
  })  : _getProfile = getProfile,
        _updateProfile = updateProfile,
        _checkPublicId = checkPublicId,
        _uploadAvatar = uploadAvatar,
        super(const MyProfileState());

  Future<void> loadProfile(String userId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _getProfile(userId);
    DemoBridge.log('profil : ${result.fold((f) => 'échec ${f.message}', (p) => 'ok')} monté=$mounted');
    result.fold(
      (failure) => state = state.copyWith(isLoading: false, errorMessage: failure.message),
      (profile) => state = state.copyWith(isLoading: false, profile: profile),
    );
  }

  Future<bool> checkPublicIdAvailable(String publicId, String currentUserId) async {
    final result = await _checkPublicId(publicId, currentUserId: currentUserId);
    return result.fold((failure) => false, (available) => available);
  }

  Future<bool> updateProfile({
    required String userId,
    String? fullName,
    String? publicId,
    String? phone,
    String? country,
    String? city,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _updateProfile(
      userId: userId,
      fullName: fullName,
      publicId: publicId,
      phone: phone,
      country: country,
      city: city,
    );
    return result.fold(
      (failure) {
        state = state.copyWith(isLoading: false, errorMessage: failure.message);
        return false;
      },
      (profile) {
        state = state.copyWith(isLoading: false, profile: profile);
        return true;
      },
    );
  }

  Future<bool> uploadAvatar({required String userId, required String filePath}) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _uploadAvatar(userId: userId, filePath: filePath);
    return result.fold(
      (failure) {
        state = state.copyWith(isLoading: false, errorMessage: failure.message);
        return false;
      },
      (avatarUrl) {
        // copyWith conserve les champs non concernés (statut de vérification,
        // note moyenne) : les reconstruire à la main les perdait.
        state = state.copyWith(
          isLoading: false,
          profile: state.profile?.copyWith(avatarUrl: avatarUrl),
        );
        return true;
      },
    );
  }
}

final myProfileNotifierProvider = StateNotifierProvider<MyProfileNotifier, MyProfileState>((ref) {
  return MyProfileNotifier(
    getProfile: ref.watch(getProfileUsecaseProvider),
    updateProfile: ref.watch(updateProfileUsecaseProvider),
    checkPublicId: ref.watch(checkPublicIdAvailabilityUsecaseProvider),
    uploadAvatar: ref.watch(uploadAvatarUsecaseProvider),
  );
});

/// Profil d'un autre membre, par identifiant technique.
/// C'est ce que les liens `/public-profile/:userId` fournissent.
final profileByUserIdProvider = FutureProvider.family<UserProfileEntity, String>((ref, userId) async {
  final result = await ref.watch(getProfileUsecaseProvider)(userId);
  return result.fold(
    (failure) => throw Exception(failure.message),
    (profile) => profile,
  );
});

/// Recherche d'un membre par son identifiant public (.prenom).
final publicProfileProvider =
    FutureProvider.family<UserProfileEntity, String>((ref, publicId) async {
  final usecase = ref.watch(getProfileByPublicIdUsecaseProvider);
  final result = await usecase(publicId);
  return result.fold(
    (failure) => throw Exception(failure.message),
    (profile) => profile,
  );
});