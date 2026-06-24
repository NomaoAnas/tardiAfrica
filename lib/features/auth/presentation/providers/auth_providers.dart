// lib/features/auth/presentation/providers/auth_providers.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/appwrite_client.dart';
import '../../data/datasources/auth_remote_datasource.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/entities/sign_in_result.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/get_current_user_usecase.dart';
import '../../domain/usecases/resend_otp_usecase.dart';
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
final resendOtpUsecaseProvider = Provider((ref) => ResendOtpUsecase(ref.watch(authRepositoryProvider)));
final signInUsecaseProvider = Provider((ref) => SignInUsecase(ref.watch(authRepositoryProvider)));
final signOutUsecaseProvider = Provider((ref) => SignOutUsecase(ref.watch(authRepositoryProvider)));
final getCurrentUserUsecaseProvider =
    Provider((ref) => GetCurrentUserUsecase(ref.watch(authRepositoryProvider)));

// --- État d'authentification global ---
class AuthState {
  final UserEntity? user;
  final bool isLoading;
  final bool isCheckingSession;
  final String? errorMessage;
  final String? pendingUserId;
  final String? pendingEmail;

  const AuthState({
    this.user,
    this.isLoading = false,
    this.isCheckingSession = true,
    this.errorMessage,
    this.pendingUserId,
    this.pendingEmail,
  });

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
  }) {
    return AuthState(
      user: user ?? this.user,
      isLoading: isLoading ?? this.isLoading,
      isCheckingSession: isCheckingSession ?? this.isCheckingSession,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      pendingUserId: clearPending ? null : (pendingUserId ?? this.pendingUserId),
      pendingEmail: clearPending ? null : (pendingEmail ?? this.pendingEmail),
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final SignUpUsecase _signUp;
  final VerifyOtpUsecase _verifyOtp;
  final ResendOtpUsecase _resendOtp;
  final SignInUsecase _signIn;
  final SignOutUsecase _signOut;
  final GetCurrentUserUsecase _getCurrentUser;

  AuthNotifier({
    required SignUpUsecase signUp,
    required VerifyOtpUsecase verifyOtp,
    required ResendOtpUsecase resendOtp,
    required SignInUsecase signIn,
    required SignOutUsecase signOut,
    required GetCurrentUserUsecase getCurrentUser,
  })  : _signUp = signUp,
        _verifyOtp = verifyOtp,
        _resendOtp = resendOtp,
        _signIn = signIn,
        _signOut = signOut,
        _getCurrentUser = getCurrentUser,
        super(const AuthState()) {
    Future.microtask(() => _checkCurrentSession());
  }

  Future<void> _checkCurrentSession() async {
    print('🔍 _checkCurrentSession: Début de la vérification');
    state = state.copyWith(isLoading: true, isCheckingSession: true, clearError: true);
    final result = await _getCurrentUser();
    result.fold(
      (failure) {
        print('🔍 _checkCurrentSession: Échec - ${failure.message}');
        state = state.copyWith(
          isLoading: false,
          isCheckingSession: false,
          user: null,
        );
      },
      (user) {
        // ✅ Correction avec ! car user n'est pas null dans le fold du succès
        print('🔍 _checkCurrentSession: Succès - User: ${user?.id}');
        state = state.copyWith(
          isLoading: false,
          isCheckingSession: false,
          user: user,
        );
      },
    );
  }

  /// Retourne le userId si succès (pour naviguer vers l'écran OTP), null sinon
  Future<String?> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    print('📝 signUp: Début - email: $email');
    state = state.copyWith(isLoading: true, isCheckingSession: false, clearError: true);
    final result = await _signUp(fullName: fullName, email: email, password: password);
    return result.fold(
      (failure) {
        print('❌ signUp: Échec - ${failure.message}');
        state = state.copyWith(isLoading: false, errorMessage: failure.message);
        return null;
      },
      (userId) {
        print('✅ signUp: Succès - userId: $userId');
        state = state.copyWith(
          isLoading: false,
          pendingUserId: userId,
          pendingEmail: email,
        );
        print('📝 signUp: État après succès - pendingUserId: ${state.pendingUserId}, pendingEmail: ${state.pendingEmail}');
        return userId;
      },
    );
  }

  Future<bool> verifyOtp({required String userId, required String secret}) async {
    print('🔐 verifyOtp: Début - userId: $userId');
    state = state.copyWith(isLoading: true, isCheckingSession: false, clearError: true);
    final result = await _verifyOtp(userId: userId, secret: secret);
    return result.fold(
      (failure) {
        print('❌ verifyOtp: Échec - ${failure.message}');
        state = state.copyWith(isLoading: false, errorMessage: failure.message);
        return false;
      },
      (user) {
        // ✅ Correction avec ! car user n'est pas null dans le fold du succès
        print('✅ verifyOtp: Succès - User: ${user.id}');
        state = state.copyWith(
          isLoading: false,
          user: user,
          clearPending: true,
        );
        return true;
      },
    );
  }

  Future<String?> resendOtp({required String email}) async {
    print('📧 resendOtp: Début - email: $email');
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _resendOtp(email: email);
    return result.fold(
      (failure) {
        print('❌ resendOtp: Échec - ${failure.message}');
        state = state.copyWith(isLoading: false, errorMessage: failure.message);
        return null;
      },
      (userId) {
        print('✅ resendOtp: Succès - userId: $userId');
        state = state.copyWith(isLoading: false);
        return userId;
      },
    );
  }

  /// Retourne le SignInResult pour que l'UI décide où naviguer
  /// (Home si authentifié, OTP si vérification requise), null si échec.
  Future<SignInResult?> signIn({required String email, required String password}) async {
    print('🔑 signIn: Début - email: $email');
    state = state.copyWith(isLoading: true, isCheckingSession: false, clearError: true);
    final result = await _signIn(email: email, password: password);
    return result.fold(
      (failure) {
        print('❌ signIn: Échec - ${failure.message}');
        state = state.copyWith(isLoading: false, errorMessage: failure.message);
        return null;
      },
      (signInResult) {
        if (signInResult.requiresVerification) {
          print('⏳ signIn: Vérification requise - userId: ${signInResult.pendingUserId}');
          state = state.copyWith(
            isLoading: false,
            pendingUserId: signInResult.pendingUserId,
            pendingEmail: signInResult.pendingEmail,
          );
        } else {
          // ✅ Correction avec ?. car signInResult.user peut être null
          print('✅ signIn: Succès - User: ${signInResult.user?.id}');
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
    print('🚪 signOut: Début');
    state = state.copyWith(isLoading: true, isCheckingSession: false, clearError: true);
    await _signOut();
    state = const AuthState(isCheckingSession: true);
    print('🚪 signOut: Terminé');
    Future.microtask(() => _checkCurrentSession());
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
  );
});