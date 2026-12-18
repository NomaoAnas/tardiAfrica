// lib/features/auth/presentation/providers/auth_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/demo/demo_bridge.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/network_providers.dart';
import '../../../../core/network/socket_client.dart';
import '../../../../core/network/token_storage.dart';
import '../../data/datasources/auth_remote_datasource.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/entities/sign_in_result.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/account_security_usecases.dart';
import '../../domain/usecases/get_current_user_usecase.dart';
import '../../domain/usecases/resend_otp_usecase.dart';
import '../../domain/usecases/sign_in_usecase.dart';
import '../../domain/usecases/sign_out_usecase.dart';
import '../../domain/usecases/sign_up_usecase.dart';
import '../../domain/usecases/verify_otp_usecase.dart';

// --- Infrastructure ---
final authRemoteDatasourceProvider = Provider<AuthRemoteDatasource>((ref) {
  return AuthRemoteDatasourceImpl(ref.watch(apiClientProvider));
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(ref.watch(authRemoteDatasourceProvider));
});

// --- Usecases ---
final signUpUsecaseProvider = Provider((ref) => SignUpUsecase(ref.watch(authRepositoryProvider)));
final verifyOtpUsecaseProvider = Provider((ref) => VerifyOtpUsecase(ref.watch(authRepositoryProvider)));
final resendOtpUsecaseProvider = Provider((ref) => ResendOtpUsecase(ref.watch(authRepositoryProvider)));
final signInUsecaseProvider = Provider((ref) => SignInUsecase(ref.watch(authRepositoryProvider)));
final signOutUsecaseProvider = Provider((ref) => SignOutUsecase(ref.watch(authRepositoryProvider)));
final getCurrentUserUsecaseProvider =
    Provider((ref) => GetCurrentUserUsecase(ref.watch(authRepositoryProvider)));
final changePasswordUsecaseProvider =
    Provider((ref) => ChangePasswordUsecase(ref.watch(authRepositoryProvider)));
final signOutEverywhereUsecaseProvider =
    Provider((ref) => SignOutEverywhereUsecase(ref.watch(authRepositoryProvider)));

// --- État d'authentification global ---
class AuthState {
  const AuthState({
    this.user,
    this.isLoading = false,
    this.isCheckingSession = true,
    this.errorMessage,
    this.pendingUserId,
    this.pendingEmail,
  });

  final UserEntity? user;
  final bool isLoading;
  final bool isCheckingSession;
  final String? errorMessage;
  final String? pendingUserId;
  final String? pendingEmail;

  bool get isAuthenticated => user != null;

  AuthState copyWith({
    UserEntity? user,
    bool? isLoading,
    bool? isCheckingSession,
    String? errorMessage,
    String? pendingUserId,
    String? pendingEmail,
    bool clearError = false,
    bool clearPending = false,
    bool clearUser = false,
  }) {
    return AuthState(
      user: clearUser ? null : (user ?? this.user),
      isLoading: isLoading ?? this.isLoading,
      isCheckingSession: isCheckingSession ?? this.isCheckingSession,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      pendingUserId: clearPending ? null : (pendingUserId ?? this.pendingUserId),
      pendingEmail: clearPending ? null : (pendingEmail ?? this.pendingEmail),
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier({
    required SignUpUsecase signUp,
    required VerifyOtpUsecase verifyOtp,
    required ResendOtpUsecase resendOtp,
    required SignInUsecase signIn,
    required SignOutUsecase signOut,
    required GetCurrentUserUsecase getCurrentUser,
    required ChangePasswordUsecase changePassword,
    required SignOutEverywhereUsecase signOutEverywhere,
  })  : _signUp = signUp,
        _verifyOtp = verifyOtp,
        _resendOtp = resendOtp,
        _signIn = signIn,
        _signOut = signOut,
        _getCurrentUser = getCurrentUser,
        _changePassword = changePassword,
        _signOutEverywhere = signOutEverywhere,
        super(const AuthState()) {
    // Un 401 peut survenir depuis n'importe quel écran (token expiré côté
    // serveur). Plutôt que de laisser chaque appel échouer en silence, on
    // ramène l'application à l'état déconnecté : le routeur renvoie au login.
    ApiClient.onUnauthorized = _handleSessionExpired;

    Future.microtask(_checkCurrentSession);
  }

  final SignUpUsecase _signUp;
  final VerifyOtpUsecase _verifyOtp;
  final ResendOtpUsecase _resendOtp;
  final SignInUsecase _signIn;
  final SignOutUsecase _signOut;
  final GetCurrentUserUsecase _getCurrentUser;
  final ChangePasswordUsecase _changePassword;
  final SignOutEverywhereUsecase _signOutEverywhere;

  void _handleSessionExpired() {
    if (!mounted || state.user == null) return;
    SocketClient.instance.disconnect();
    TokenStorage.clear();
    state = const AuthState(isCheckingSession: false);
  }

  Future<void> _checkCurrentSession() async {
    state = state.copyWith(isLoading: true, isCheckingSession: true, clearError: true);

    DemoBridge.log('session : vérification');
    final result = await _getCurrentUser();
    DemoBridge.log('session : ${result.fold((f) => 'échec ${f.message}', (u) => 'ok ${u?.id}')} monté=$mounted');
    if (!mounted) return;

    result.fold(
      (_) => state = const AuthState(isCheckingSession: false),
      (user) => state = state.copyWith(
        isLoading: false,
        isCheckingSession: false,
        user: user,
        clearUser: user == null,
      ),
    );
  }

  /// Retourne l'identifiant du compte créé (pour l'écran OTP), null si échec.
  Future<String?> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, isCheckingSession: false, clearError: true);

    final result = await _signUp(fullName: fullName, email: email, password: password);
    return result.fold(
      (failure) {
        state = state.copyWith(isLoading: false, errorMessage: failure.message);
        return null;
      },
      (userId) {
        state = state.copyWith(
          isLoading: false,
          pendingUserId: userId,
          pendingEmail: email,
        );
        return userId;
      },
    );
  }

  Future<bool> verifyOtp({required String userId, required String secret}) async {
    state = state.copyWith(isLoading: true, isCheckingSession: false, clearError: true);

    final result = await _verifyOtp(userId: userId, secret: secret);
    return result.fold(
      (failure) {
        state = state.copyWith(isLoading: false, errorMessage: failure.message);
        return false;
      },
      (user) {
        state = state.copyWith(isLoading: false, user: user, clearPending: true);
        return true;
      },
    );
  }

  Future<String?> resendOtp({required String email}) async {
    state = state.copyWith(isLoading: true, clearError: true);

    final result = await _resendOtp(email: email);
    return result.fold(
      (failure) {
        state = state.copyWith(isLoading: false, errorMessage: failure.message);
        return null;
      },
      (userId) {
        state = state.copyWith(isLoading: false, pendingUserId: userId);
        return userId;
      },
    );
  }

  /// Retourne le résultat pour que l'UI décide de la navigation (accueil si
  /// authentifié, écran OTP si le compte doit encore être vérifié).
  Future<SignInResult?> signIn({required String email, required String password}) async {
    state = state.copyWith(isLoading: true, isCheckingSession: false, clearError: true);

    final result = await _signIn(email: email, password: password);
    return result.fold(
      (failure) {
        state = state.copyWith(isLoading: false, errorMessage: failure.message);
        return null;
      },
      (signInResult) {
        if (signInResult.requiresVerification) {
          state = state.copyWith(
            isLoading: false,
            pendingUserId: signInResult.pendingUserId,
            pendingEmail: signInResult.pendingEmail,
          );
        } else {
          state = state.copyWith(
            isLoading: false,
            user: signInResult.user,
            clearPending: true,
          );
        }
        return signInResult;
      },
    );
  }

  Future<void> signOut() async {
    state = state.copyWith(isLoading: true, isCheckingSession: false, clearError: true);
    await _signOut();
    if (!mounted) return;
    state = const AuthState(isCheckingSession: false);
  }

  /// Retourne le message d'erreur, ou null en cas de succès. La session
  /// courante reste ouverte (le serveur a émis un nouveau token).
  Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final result = await _changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
    return result.fold((failure) => failure.message, (_) => null);
  }

  /// Déconnecte tous les appareils, celui-ci compris.
  Future<String?> signOutEverywhere() async {
    final result = await _signOutEverywhere();
    return result.fold(
      (failure) => failure.message,
      (_) {
        if (mounted) state = const AuthState(isCheckingSession: false);
        return null;
      },
    );
  }
}

final authNotifierProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(
    signUp: ref.watch(signUpUsecaseProvider),
    verifyOtp: ref.watch(verifyOtpUsecaseProvider),
    resendOtp: ref.watch(resendOtpUsecaseProvider),
    signIn: ref.watch(signInUsecaseProvider),
    signOut: ref.watch(signOutUsecaseProvider),
    getCurrentUser: ref.watch(getCurrentUserUsecaseProvider),
    changePassword: ref.watch(changePasswordUsecaseProvider),
    signOutEverywhere: ref.watch(signOutEverywhereUsecaseProvider),
  );
});
