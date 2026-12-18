enum TripStatus { active, full, completed, cancelled, expired }

/// Cycle de vie d'un colis :
/// pending → accepted → inTransit → completed, avec sorties possibles vers
/// rejected (voyageur) ou cancelled (expéditeur, avant la prise en charge).
enum RequestStatus { pending, accepted, inTransit, rejected, completed, cancelled }

enum UserRole { user, admin }

enum NotificationType {
  requestNew,
  requestAccepted,
  requestRejected,
  requestCancelled,
  requestInTransit,
  requestDelivered,
  reviewReceived,
  verificationApproved,
  verificationRejected,
  securityAlert,
  unknown,
}

enum ReportTargetType { user, trip, request, message }

enum ReportReason { fraud, prohibitedItem, harassment, noShow, damagedPackage, fakeProfile, other }

enum ReportStatus { pending, reviewed, closed }

/// Convertit les noms Dart (camelCase) vers/depuis les valeurs de l'API
/// (snake_case) : `inTransit` <-> `in_transit`.
String _toSnake(String name) =>
    name.replaceAllMapped(RegExp('[A-Z]'), (m) => '_${m[0]!.toLowerCase()}');

T _fromSnake<T extends Enum>(List<T> values, String? value, T fallback) {
  return values.firstWhere((e) => _toSnake(e.name) == value, orElse: () => fallback);
}

/// Extensions pour convertir vers/depuis les chaînes renvoyées par l'API
extension TripStatusX on TripStatus {
  String get value => name;

  static TripStatus fromString(String value) {
    return TripStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => TripStatus.active,
    );
  }
}

extension RequestStatusX on RequestStatus {
  String get value => _toSnake(name);

  /// La demande mobilise encore le voyageur et l'expéditeur.
  bool get isOpen =>
      this == RequestStatus.pending ||
      this == RequestStatus.accepted ||
      this == RequestStatus.inTransit;

  static RequestStatus fromString(String value) =>
      _fromSnake(RequestStatus.values, value, RequestStatus.pending);
}

extension UserRoleX on UserRole {
  static UserRole fromString(String? value) =>
      UserRole.values.firstWhere((e) => e.name == value, orElse: () => UserRole.user);
}

extension NotificationTypeX on NotificationType {
  static NotificationType fromString(String? value) =>
      _fromSnake(NotificationType.values, value, NotificationType.unknown);
}

extension ReportTargetTypeX on ReportTargetType {
  String get value => name;
}

extension ReportReasonX on ReportReason {
  String get value => _toSnake(name);

  String get label => switch (this) {
        ReportReason.fraud => 'Arnaque ou fraude',
        ReportReason.prohibitedItem => 'Objet interdit',
        ReportReason.harassment => 'Harcèlement ou propos déplacés',
        ReportReason.noShow => 'Absent au rendez-vous',
        ReportReason.damagedPackage => 'Colis perdu ou abîmé',
        ReportReason.fakeProfile => 'Faux profil',
        ReportReason.other => 'Autre raison',
      };

  static ReportReason fromString(String? value) =>
      _fromSnake(ReportReason.values, value, ReportReason.other);
}

extension ReportStatusX on ReportStatus {
  String get value => name;

  static ReportStatus fromString(String? value) =>
      ReportStatus.values.firstWhere((e) => e.name == value, orElse: () => ReportStatus.pending);
}

enum MessageType { text, image }

extension MessageTypeX on MessageType {
  String get value => name;

  static MessageType fromString(String value) {
    return MessageType.values.firstWhere((e) => e.name == value, orElse: () => MessageType.text);
  }
}

enum VerificationStatus { none, pending, approved, rejected }

enum VerificationDocumentType { nationalId, passport, drivingLicense }

extension VerificationStatusX on VerificationStatus {
  String get value => name;

  static VerificationStatus fromString(String value) {
    return VerificationStatus.values.firstWhere((e) => e.name == value, orElse: () => VerificationStatus.none);
  }
}

extension VerificationDocumentTypeX on VerificationDocumentType {
  String get value => _toSnake(name);

  String get label => switch (this) {
        VerificationDocumentType.nationalId => "Carte d'identité",
        VerificationDocumentType.passport => 'Passeport',
        VerificationDocumentType.drivingLicense => 'Permis de conduire',
      };

  static VerificationDocumentType fromString(String? value) => _fromSnake(
        VerificationDocumentType.values,
        value,
        VerificationDocumentType.nationalId,
      );
}
