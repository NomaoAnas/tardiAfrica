import { ApiError } from '../utils/ApiError.js';

/// Valide `req[source]` avec un schema zod et remplace la valeur par la
/// version parsee (types coerces, champs inconnus retires).
export const validate = (schema, source = 'body') => (req, _res, next) => {
  const result = schema.safeParse(req[source]);
  if (!result.success) {
    const first = result.error.issues[0];
    const path = first.path.join('.');
    return next(ApiError.badRequest(path ? `${path} : ${first.message}` : first.message));
  }
  // req.query est en lecture seule sur Express 5 ; on stocke a part au besoin.
  if (source === 'query') req.validatedQuery = result.data;
  else req[source] = result.data;
  next();
};
