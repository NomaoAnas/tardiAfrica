import { Router } from 'express';
import { requireAuth } from '../middleware/auth.js';
import { validate } from '../middleware/validate.js';
import { codeLimiter, writeLimiter } from '../middleware/rateLimits.js';
import {
  createRequest,
  createRequestSchema,
  deliverRequest,
  deliverSchema,
  getMyRequests,
  getReceivedRequests,
  getRequest,
  getTripRequests,
  listRequestsSchema,
  regenerateDeliveryCode,
  updateRequestStatus,
  updateStatusSchema,
} from '../controllers/request.controller.js';

const router = Router();

router.use(requireAuth);

// Routes litterales avant `/:id`.
router.get('/mine', validate(listRequestsSchema, 'query'), getMyRequests);
router.get('/received', validate(listRequestsSchema, 'query'), getReceivedRequests);
router.get('/trip/:tripId', getTripRequests);
router.post('/', writeLimiter, validate(createRequestSchema), createRequest);
router.get('/:id', getRequest);
router.patch('/:id/status', writeLimiter, validate(updateStatusSchema), updateRequestStatus);
router.post('/:id/deliver', codeLimiter, validate(deliverSchema), deliverRequest);
router.post('/:id/delivery-code', writeLimiter, regenerateDeliveryCode);

export default router;
