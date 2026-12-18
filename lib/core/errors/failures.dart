// lib/core/errors/failures.dart
import 'package:equatable/equatable.dart';

import 'exceptions.dart';

abstract class Failure extends Equatable {
  final String message;
  const Failure(this.message);

  @override
  List<Object> get props => [message];

  /// Traduit une exception de la couche data en `Failure` présentable.
  ///
  /// Centralisé ici pour que chaque repository n'ait plus à énumérer tous les
  /// types d'exceptions possibles.
  static Failure from(Object error) {
    return switch (error) {
      AuthException e => AuthFailure(e.message),
      ForbiddenException e => ForbiddenFailure(e.message),
      ValidationException e => ValidationFailure(e.message),
      ConflictException e => ConflictFailure(e.message),
      NotFoundException e => NotFoundFailure(e.message),
      NetworkException e => NetworkFailure(e.message),
      ServerException e => ServerFailure(e.message),
      _ => const UnknownFailure(),
    };
  }
}

class ServerFailure extends Failure {
  const ServerFailure(super.message);
}

class NetworkFailure extends Failure {
  const NetworkFailure([super.message = "Pas de connexion internet"]);
}

class AuthFailure extends Failure {
  const AuthFailure(super.message);
}

class ForbiddenFailure extends Failure {
  const ForbiddenFailure([super.message = "Vous n'êtes pas autorisé à effectuer cette action"]);
}

class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

class ConflictFailure extends Failure {
  const ConflictFailure(super.message);
}

class NotFoundFailure extends Failure {
  const NotFoundFailure([super.message = "Ressource introuvable"]);
}

class UnknownFailure extends Failure {
  const UnknownFailure([super.message = "Une erreur inattendue est survenue"]);
}
