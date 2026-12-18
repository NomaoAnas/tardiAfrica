import { Client, Storage, ID, Permission, Role } from 'node-appwrite';
import { InputFile } from 'node-appwrite/file';
import { env } from '../config/env.js';
import { ApiError } from '../utils/ApiError.js';
import { logger } from '../utils/logger.js';

/// Les fichiers restent heberges sur Appwrite Storage : seul le controle
/// d'acces change. Le client Flutter n'a plus de cle Appwrite, il televerse
/// en multipart vers cette API qui repousse le fichier avec la cle serveur.
let storage = null;

function getStorage() {
  if (!env.appwrite.enabled) {
    throw ApiError.internal(
      "Le stockage n'est pas configure (APPWRITE_PROJECT_ID / APPWRITE_API_KEY manquants)",
    );
  }
  if (!storage) {
    const client = new Client()
      .setEndpoint(env.appwrite.endpoint)
      .setProject(env.appwrite.projectId)
      .setKey(env.appwrite.apiKey);
    storage = new Storage(client);
  }
  return storage;
}

function publicUrl(bucketId, fileId) {
  return `${env.appwrite.endpoint}/storage/buckets/${bucketId}/files/${fileId}/view?project=${env.appwrite.projectId}`;
}

/**
 * Televerse un buffer vers un bucket Appwrite.
 * @param {object} options
 * @param {string} options.bucketId
 * @param {Buffer} options.buffer
 * @param {string} options.filename
 * @param {string} [options.fileId] identifiant fixe (permet de remplacer un fichier)
 * @param {boolean} [options.publicRead] true = lisible par tous, false = lisible par personne sauf via cle serveur
 * @returns {Promise<{fileId: string, url: string}>}
 */
export async function uploadFile({ bucketId, buffer, filename, fileId, publicRead = true }) {
  const s = getStorage();
  const id = fileId ?? ID.unique();

  // Un fileId fixe (ex: l'avatar d'un utilisateur) doit remplacer l'ancien
  // fichier : Appwrite refuse la creation si l'id existe deja.
  if (fileId) {
    try {
      await s.deleteFile(bucketId, fileId);
    } catch {
      // Pas de fichier precedent : rien a supprimer.
    }
  }

  try {
    const file = await s.createFile(
      bucketId,
      id,
      InputFile.fromBuffer(buffer, filename),
      publicRead ? [Permission.read(Role.any())] : [],
    );
    return { fileId: file.$id, url: publicUrl(bucketId, file.$id) };
  } catch (error) {
    logger.error('Echec upload Appwrite', error?.message ?? error);
    throw ApiError.internal("Erreur lors de l'upload du fichier");
  }
}

export async function deleteFile(bucketId, fileId) {
  try {
    await getStorage().deleteFile(bucketId, fileId);
  } catch {
    // Suppression best-effort : un fichier deja absent n'est pas une erreur.
  }
}

export const buckets = env.appwrite.buckets;

/// Relit un fichier prive avec la cle serveur. Sert a la moderation : les
/// pieces d'identite ne sont jamais exposees par une URL publique.
export async function readFile(bucketId, fileId) {
  const s = getStorage();
  try {
    const [meta, content] = await Promise.all([
      s.getFile(bucketId, fileId),
      s.getFileView(bucketId, fileId),
    ]);
    return { mimeType: meta.mimeType, buffer: Buffer.from(content) };
  } catch (error) {
    logger.error('Lecture Appwrite impossible', error?.message ?? error);
    throw ApiError.notFound('Document introuvable');
  }
}

/// Retrouve l'identifiant de fichier dans une URL de consultation Appwrite.
export function fileIdFromUrl(url) {
  return /\/files\/([^/]+)\/view/.exec(url ?? '')?.[1] ?? null;
}
