// lib/features/verification/domain/entities/verification_request_entity.dart
import 'package:equatable/equatable.dart';
import '../../../../core/constants/app_enums.dart';

class VerificationRequestEntity extends Equatable {
  final String id;
  final String userId;
  final List<String> documentUrls;
  final VerificationDocumentType documentType;
  final VerificationStatus status;
  final DateTime submittedAt;
  final DateTime? reviewedAt;
  final String? reviewNote;

  const VerificationRequestEntity({
    required this.id,
    required this.userId,
    required this.documentUrls,
    required this.documentType,
    this.status = VerificationStatus.pending,
    required this.submittedAt,
    this.reviewedAt,
    this.reviewNote,
  });

  @override
  List<Object?> get props =>
      [id, userId, documentUrls, documentType, status, submittedAt, reviewedAt, reviewNote];
}