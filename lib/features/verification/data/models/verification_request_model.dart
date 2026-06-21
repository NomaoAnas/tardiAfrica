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

  factory VerificationRequestModel.fromMap(String id, Map<String, dynamic> map) {
    return VerificationRequestModel(
      id: id,
      userId: map['userId'] as String,
      documentUrls: (map['documentUrls'] as List).map((e) => e.toString()).toList(),
      documentType: _documentTypeFromString(map['documentType'] as String),
      status: VerificationStatusX.fromString(map['status'] as String? ?? 'pending'),
      submittedAt: DateTime.parse(map['submittedAt'] as String),
      reviewedAt: map['reviewedAt'] != null ? DateTime.parse(map['reviewedAt'] as String) : null,
      reviewNote: map['reviewNote'] as String?,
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