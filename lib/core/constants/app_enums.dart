enum TripStatus { active, full, completed, cancelled, expired }

enum RequestStatus { pending, accepted, rejected, completed, cancelled }

enum UserRole { user, admin }

enum NotificationType {
  newRequest,
  requestAccepted,
  requestRejected,
  statusChange,
  newMessage,
}

enum ReportTargetType { user, trip, request, message }

enum ReportStatus { pending, reviewed, closed }

/// Extensions pour convertir vers/depuis les strings stockées dans Appwrite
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
  String get value => name;

  static RequestStatus fromString(String value) {
    return RequestStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => RequestStatus.pending,
    );
  }
}

enum MessageType { text, image }

extension MessageTypeX on MessageType {
  String get value => name;

  static MessageType fromString(String value) {
    return MessageType.values.firstWhere((e) => e.name == value, orElse: () => MessageType.text);
  }
}