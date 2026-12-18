import { Router } from 'express';
import { requireAuth } from '../middleware/auth.js';
import { validate } from '../middleware/validate.js';
import { writeLimiter } from '../middleware/rateLimits.js';
import {
  createTrip,
  createTripSchema,
  getTrip,
  updateTrip,
  updateTripSchema,
  updateTripStatus,
  updateStatusSchema,
  deleteTrip,
  getMyTrips,
  getAvailableTrips,
  getUserTrips,
  listTripsSchema,
  searchTrips,
  searchTripsSchema,
} from '../controllers/trip.controller.js';

const router = Router();

router.use(requireAuth);

// Ordre important : `/mine` et `/search` avant `/:id`.
router.get('/mine', getMyTrips);
router.get('/search', validate(searchTripsSchema, 'query'), searchTrips);
router.get('/user/:userId', getUserTrips);
router.get('/', validate(listTripsSchema, 'query'), getAvailableTrips);
router.post('/', writeLimiter, validate(createTripSchema), createTrip);
router.get('/:id', getTrip);
router.patch('/:id', validate(updateTripSchema), updateTrip);
router.patch('/:id/status', validate(updateStatusSchema), updateTripStatus);
router.delete('/:id', deleteTrip);

export default router;
