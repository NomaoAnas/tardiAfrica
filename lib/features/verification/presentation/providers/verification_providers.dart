// lib/features/verification/presentation/providers/verification_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/network/appwrite_client.dart';
import '../../data/datasources/verification_remote_datasource.dart';
import '../../data/repositories/verification_repository_impl.dart';
import '../../domain/repositories/verification_repository.dart';
import '../../domain/usecases/get_my_verification_status_usecase.dart';
import '../../domain/usecases/submit_verification_request_usecase.dart';

final verificationRemoteDatasourceProvider = Provider<VerificationRemoteDatasource>((ref) {
  return VerificationRemoteDatasourceImpl(AppwriteClientProvider.databases, AppwriteClientProvider.storage);
});

final verificationRepositoryProvider = Provider<VerificationRepository>((ref) {
  return VerificationRepositoryImpl(ref.watch(verificationRemoteDatasourceProvider));
});

final submitVerificationRequestUsecaseProvider =
    Provider((ref) => SubmitVerificationRequestUsecase(ref.watch(verificationRepositoryProvider)));
final getMyVerificationStatusUsecaseProvider =
    Provider((ref) => GetMyVerificationStatusUsecase(ref.watch(verificationRepositoryProvider)));

class VerificationState {
  final VerificationStatus status;
  final bool isLoading;
  final String? errorMessage;
  final String? reviewNote;

  const VerificationState({
    this.status = VerificationStatus.none,
    this.isLoading = false,
    this.errorMessage,
    this.reviewNote,
  });

  VerificationState copyWith({
    VerificationStatus? status,
    bool? isLoading,
    String? errorMessage,
    String? reviewNote,
    bool clearError = false,
  }) {
    return VerificationState(
      status: status ?? this.status,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      reviewNote: reviewNote ?? this.reviewNote,
    );
  }
}

class VerificationNotifier extends StateNotifier<VerificationState> {
  final SubmitVerificationRequestUsecase _submitRequest;
  final GetMyVerificationStatusUsecase _getMyStatus;

  VerificationNotifier({
    required SubmitVerificationRequestUsecase submitRequest,
    required GetMyVerificationStatusUsecase getMyStatus,
  })  : _submitRequest = submitRequest,
        _getMyStatus = getMyStatus,
        super(const VerificationState());

  Future<void> loadMyVerificationStatus(String userId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _getMyStatus(userId);
    result.fold(
      (failure) => state = state.copyWith(isLoading: false, errorMessage: failure.message),
      (request) => state = state.copyWith(
        isLoading: false,
        status: request?.status ?? VerificationStatus.none,
        reviewNote: request?.reviewNote,
      ),
    );
  }

  Future<bool> submitRequest({
    required String userId,
    required List<String> documentFilePaths,
    required VerificationDocumentType documentType,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _submitRequest(
      userId: userId,
      documentFilePaths: documentFilePaths,
      documentType: documentType,
    );
    return result.fold(
      (failure) {
        state = state.copyWith(isLoading: false, errorMessage: failure.message);
        return false;
      },
      (request) {
        state = state.copyWith(isLoading: false, status: request.status);
        return true;
      },
    );
  }
}

final verificationNotifierProvider = StateNotifierProvider<VerificationNotifier, VerificationState>((ref) {
  return VerificationNotifier(
    submitRequest: ref.watch(submitVerificationRequestUsecaseProvider),
    getMyStatus: ref.watch(getMyVerificationStatusUsecaseProvider),
  );
});