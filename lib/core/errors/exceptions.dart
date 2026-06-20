// lib/core/errors/exceptions.dart
class ServerException implements Exception {
  final String message;
  const ServerException(this.message);
}

class AuthException implements Exception {
  final String message;
  const AuthException(this.message);
}

class NetworkException implements Exception {
  final String message;
  const NetworkException([this.message = "Pas de connexion internet"]);
}

class NotFoundException implements Exception {
  final String message;
  const NotFoundException([this.message = "Ressource introuvable"]);
}