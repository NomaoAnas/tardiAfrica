import multer from 'multer';
import { ApiError } from '../utils/ApiError.js';

const MAX_FILE_SIZE = 10 * 1024 * 1024; // 10 Mo

const IMAGE_TYPES = ['image/jpeg', 'image/png', 'image/webp', 'image/heic', 'image/heif'];
const DOCUMENT_TYPES = [...IMAGE_TYPES, 'application/pdf'];

/// Les fichiers transitent en memoire : ils sont immediatement repousses vers
/// Appwrite Storage, rien n'est ecrit sur le disque du serveur.
function build(allowedTypes) {
  return multer({
    storage: multer.memoryStorage(),
    limits: { fileSize: MAX_FILE_SIZE, files: 5 },
    fileFilter: (_req, file, cb) => {
      if (!allowedTypes.includes(file.mimetype)) {
        return cb(ApiError.badRequest(`Type de fichier non supporte : ${file.mimetype}`));
      }
      cb(null, true);
    },
  });
}

export const uploadImage = build(IMAGE_TYPES);
export const uploadDocument = build(DOCUMENT_TYPES);
