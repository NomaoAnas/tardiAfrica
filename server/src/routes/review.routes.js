import { Router } from 'express';
import { requireAuth } from '../middleware/auth.js';
import { validate } from '../middleware/validate.js';
import { writeLimiter } from '../middleware/rateLimits.js';
import {
  createReview,
  createReviewSchema,
  listUserReviews,
  listReviewsSchema,
} from '../controllers/review.controller.js';

const router = Router();

router.use(requireAuth);

router.post('/', writeLimiter, validate(createReviewSchema), createReview);
router.get('/user/:userId', validate(listReviewsSchema, 'query'), listUserReviews);

export default router;
