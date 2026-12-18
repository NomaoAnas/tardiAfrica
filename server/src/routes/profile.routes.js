import { Router } from 'express';
import { requireAuth } from '../middleware/auth.js';
import { validate } from '../middleware/validate.js';
import { uploadImage } from '../middleware/upload.js';
import {
  getMyProfile,
  getProfile,
  getProfileByPublicId,
  checkPublicIdAvailability,
  checkPublicIdSchema,
  updateMyProfile,
  updateProfileSchema,
  uploadAvatar,
  getBlockedUsers,
  blockUser,
  unblockUser,
  getRelationship,
} from '../controllers/profile.controller.js';

const router = Router();

router.use(requireAuth);

// Les routes litterales doivent preceder `/:userId` pour ne pas etre capturees.
router.get('/me', getMyProfile);
router.patch('/me', validate(updateProfileSchema), updateMyProfile);
router.post('/me/avatar', uploadImage.single('file'), uploadAvatar);
router.get('/me/blocked', getBlockedUsers);
router.get('/check-public-id', validate(checkPublicIdSchema, 'query'), checkPublicIdAvailability);
router.get('/public-id/:publicId', getProfileByPublicId);
router.get('/:userId', getProfile);
router.get('/:userId/relationship', getRelationship);
router.post('/:userId/block', blockUser);
router.delete('/:userId/block', unblockUser);

export default router;
