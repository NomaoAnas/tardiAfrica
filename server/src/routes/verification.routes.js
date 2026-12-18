import { Router } from 'express';
import { requireAuth, requireAdmin } from '../middleware/auth.js';
import { validate } from '../middleware/validate.js';
import { uploadDocument } from '../middleware/upload.js';
import {
  submitVerification,
  submitSchema,
  getMyLatestRequest,
  getUserStatus,
  reviewVerification,
  reviewSchema,
  listPendingVerifications,
  getVerificationDocument,
} from '../controllers/verification.controller.js';

const router = Router();

router.use(requireAuth);

router.get('/me', getMyLatestRequest);
router.get('/status/:userId', getUserStatus);
router.get('/pending', requireAdmin, listPendingVerifications);
router.get('/:id/documents/:index', requireAdmin, getVerificationDocument);
router.post('/', uploadDocument.array('documents', 5), validate(submitSchema), submitVerification);
router.patch('/:id/review', requireAdmin, validate(reviewSchema), reviewVerification);

export default router;
