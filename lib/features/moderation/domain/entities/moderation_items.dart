// lib/features/moderation/domain/entities/moderation_items.dart
import '../../../../core/constants/app_enums.dart';
import '../../../../core/entities/user_summary.dart';

/// Demande de vérification d'identité en attente d'examen.
class PendingVerification {
  final String id;
  final String userId;
  final UserSummary? user;
  final VerificationDocumentType documentType;
  final int documentCount;
  final DateTime submittedAt;

  const PendingVerification({
    required this.id,
    required this.userId,
    this.user,
    required this.documentType,
    required this.documentCount,
    required this.submittedAt,
  });

  factory PendingVerification.fromJson(Map<String, dynamic> json) {
    return PendingVerification(
      id: json['id'] as String,
      userId: json['userId'] as String,
      user: UserSummary.tryParse(json['user']),
      documentType: VerificationDocumentTypeX.fromString(json['documentType'] as String?),
      documentCount: (json['documentCount'] as num?)?.toInt() ?? 0,
      submittedAt: DateTime.parse(json['submittedAt'] as String).toLocal(),
    );
  }
}

class ModerationReport {
  final String id;
  final UserSummary? reporter;
  final ReportTargetType targetType;
  final String targetId;
  final ReportReason reason;
  final String? details;
  final ReportStatus status;
  final DateTime createdAt;

  const ModerationReport({
    required this.id,
    this.reporter,
    required this.targetType,
    required this.targetId,
    required this.reason,
    this.details,
    required this.status,
    required this.createdAt,
  });

  factory ModerationReport.fromJson(Map<String, dynamic> json) {
    return ModerationReport(
      id: json['id'] as String,
      reporter: UserSummary.tryParse(json['reporter']),
      targetType: ReportTargetType.values.firstWhere(
        (t) => t.name == json['targetType'],
        orElse: () => ReportTargetType.user,
      ),
      targetId: json['targetId'] as String,
      reason: ReportReasonX.fromString(json['reason'] as String?),
      details: json['details'] as String?,
      status: ReportStatusX.fromString(json['status'] as String?),
      createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
    );
  }
}
