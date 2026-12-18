/// Erreur applicative portant un code HTTP. Toute erreur non-ApiError est
/// convertie en 500 par le middleware d'erreur, sans fuiter de details internes.
export class ApiError extends Error {
  constructor(statusCode, message, details) {
    super(message);
    this.name = 'ApiError';
    this.statusCode = statusCode;
    this.details = details;
  }

  static badRequest(message = 'Requete invalide', details) {
    return new ApiError(400, message, details);
  }

  static unauthorized(message = 'Authentification requise') {
    return new ApiError(401, message);
  }

  static forbidden(message = "Vous n'etes pas autorise a effectuer cette action") {
    return new ApiError(403, message);
  }

  static notFound(message = 'Ressource introuvable') {
    return new ApiError(404, message);
  }

  static conflict(message = 'Conflit de donnees') {
    return new ApiError(409, message);
  }

  static internal(message = 'Une erreur inattendue est survenue') {
    return new ApiError(500, message);
  }
}
