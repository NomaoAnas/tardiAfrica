import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/appwrite_client.dart';
import '../../data/datasources/auth_remote_datasource.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/entities/sign_in_result.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/get_current_user_usecase.dart';
import '../../domain/usecases/sign_in_usecase.dart';
import '../../domain/usecases/sign_out_usecase.dart';
import '../../domain/usecases/sign_up_usecase.dart';
import '../../domain/usecases/verify_otp_usecase.dart';

// --- Infrastructure ---
final authRemoteDatasourceProvider = Provider<AuthRemoteDatasource>((ref) {
  return AuthRemoteDatasourceImpl(
    AppwriteClientProvider.account,
    AppwriteClientProvider.databases,
  );
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(ref.watch(authRemoteDatasourceProvider));
});

// --- Usecases ---
final signUpUsecaseProvider = Provider((ref) => SignUpUsecase(ref.watch(authRepositoryProvider)));
final verifyOtpUsecaseProvider = Provider((ref) => VerifyOtpUsecase(ref.watch(authRepositoryProvider)));
final signInUsecaseProvider = Provider((ref) => SignInUsecase(ref.watch(authRepositoryProvider)));
final signOutUsecaseProvider = Provider((ref) => SignOutUsecase(ref.watch(authRepositoryProvider)));
final getCurrentUserUsecaseProvider =
    Provider((ref) => GetCurrentUserUsecase(ref.watch(authRepositoryProvider)));

// --- État d'authentification global ---
class AuthState {
  final UserEntity? user;
  final bool isLoading;
  final String? errorMessage;
  final String? pendingUserId; // userId en attente de vérification OTP
  final String? pendingEmail; // email associé, pour affichage/renvoi de code

  const AuthState({
    this.user,
    this.isLoading = false,
    this.errorMessage,
    this.pendingUserId,
    this.pendingEmail,
  });

  bool get isAuthenticated => user != null;

  AuthState copyWith({
    UserEntity? user,
    bool? isLoading,
    String? errorMessage,
    String? pendingUserId,
    String? pendingEmail,
    bool clearError = false,
    bool clearPending = false,
  }) {
    return AuthState(
      user: user ?? this.user,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      pendingUserId: clearPending ? null : (pendingUserId ?? this.pendingUserId),
      pendingEmail: clearPending ? null : (pendingEmail ?? this.pendingEmail),
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final SignUpUsecase _signUp;
  final VerifyOtpUsecase _verifyOtp;
  final SignInUsecase _signIn;
  final SignOutUsecase _signOut;
  final GetCurrentUserUsecase _getCurrentUser;

  AuthNotifier({
    required SignUpUsecase signUp,
    required VerifyOtpUsecase verifyOtp,
    required SignInUsecase signIn,
    required SignOutUsecase signOut,
    required GetCurrentUserUsecase getCurrentUser,
  })  : _signUp = signUp,
        _verifyOtp = verifyOtp,
        _signIn = signIn,
        _signOut = signOut,
        _getCurrentUser = getCurrentUser,
        super(const AuthState()) {
    _checkCurrentSession();
  }

  Future<void> _checkCurrentSession() async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _getCurrentUser();
    result.fold(
      (failure) => state = state.copyWith(isLoading: false, user: null),
      (user) => state = state.copyWith(isLoading: false, user: user),
    );
  }

  /// Retourne le userId si succès (pour naviguer vers l'écran OTP), null sinon
  Future<String?> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _signUp(fullName: fullName, email: email, password: password);
    return result.fold(
      (failure) {
        state = state.copyWith(isLoading: false, errorMessage: failure.message);
        return null;
      },
      (userId) {
        state = state.copyWith(isLoading: false, pendingUserId: userId, pendingEmail: email);
        return userId;
      },
    );
  }

  Future<bool> verifyOtp({required String userId, required String secret}) async {
    state = state.copyWith(isLoading: true, clearError: true);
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

  /// Retourne le SignInResult pour que l'UI décide où naviguer
  /// (Home si authentifié, OTP si vérification requise), null si échec.
  Future<SignInResult?> signIn({required String email, required String password}) async {
    state = state.copyWith(isLoading: true, clearError: true);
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
          state = state.copyWith(isLoading: false, user: signInResult.user, clearPending: true);
        }
        return signInResult;
      },
    );
  }

  Future<void> signOut() async {
    state = state.copyWith(isLoading: true, clearError: true);
    await _signOut();
    state = const AuthState();
  }
}

final authNotifierProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(
    signUp: ref.watch(signUpUsecaseProvider),
    verifyOtp: ref.watch(verifyOtpUsecaseProvider),
    signIn: ref.watch(signInUsecaseProvider),
    signOut: ref.watch(signOutUsecaseProvider),
    getCurrentUser: ref.watch(getCurrentUserUsecaseProvider),
  );
});