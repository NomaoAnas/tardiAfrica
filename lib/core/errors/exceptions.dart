// lib/core/errors/exceptions.dart

/// Exceptions levées par la couche data (datasources). Elles reflètent les
/// codes HTTP renvoyés par l'API Node et sont converties en `Failure` par les
/// repositories.
abstract class AppException implements Exception {
  final String message;
  const AppException(this.message);

  @override
  String toString() => '$runtimeType: $message';
}

/// 5xx — le serveur a échoué.
class ServerException extends AppException {
  const ServerException(super.message);
}

/// 401 — pas de session valide, ou identifiants incorrects.
class AuthException extends AppException {
  const AuthException(super.message);
}

/// 403 — authentifié, mais l'action est interdite sur cette ressource.
class ForbiddenException extends AppException {
  const ForbiddenException([super.message = "Vous n'êtes pas autorisé à effectuer cette action"]);
}

/// 400 / 422 — données envoyées invalides.
class ValidationException extends AppException {
  const ValidationException(super.message);
}

/// 409 — conflit (email déjà pris, identifiant public déjà utilisé…).
class ConflictException extends AppException {
  const ConflictException(super.message);
}

/// Pas de réseau, DNS injoignable ou délai dépassé.
class NetworkException extends AppException {
  const NetworkException([super.message = "Pas de connexion internet"]);
}

/// 404 — la ressource n'existe pas (ou plus).
class NotFoundException extends AppException {
  const NotFoundException([super.message = "Ressource introuvable"]);
}
