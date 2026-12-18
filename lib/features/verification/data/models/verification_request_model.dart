// lib/features/verification/data/models/verification_request_model.dart
import '../../../../core/constants/app_enums.dart';
import '../../domain/entities/verification_request_entity.dart';

class VerificationRequestModel extends VerificationRequestEntity {
  const VerificationRequestModel({
    required super.id,
    required super.userId,
    required super.documentUrls,
    required super.documentType,
    super.status,
    required super.submittedAt,
    super.reviewedAt,
    super.reviewNote,
  });

  factory VerificationRequestModel.fromJson(Map<String, dynamic> json) {
    return VerificationRequestModel(
      id: json['id'] as String,
      userId: json['userId'] as String,
      documentUrls: (json['documentUrls'] as List?)?.map((e) => e.toString()).toList() ?? const [],
      documentType: _documentTypeFromString(json['documentType'] as String? ?? 'national_id'),
      status: VerificationStatusX.fromString(json['status'] as String? ?? 'pending'),
      submittedAt: DateTime.parse(json['submittedAt'] as String),
      reviewedAt: json['reviewedAt'] != null ? DateTime.parse(json['reviewedAt'] as String) : null,
      reviewNote: json['reviewNote'] as String?,
    );
  }

  static VerificationDocumentType _documentTypeFromString(String value) {
    switch (value) {
      case 'passport':
        return VerificationDocumentType.passport;
      case 'driving_license':
        return VerificationDocumentType.drivingLicense;
      default:
        return VerificationDocumentType.nationalId;
    }
  }
}
