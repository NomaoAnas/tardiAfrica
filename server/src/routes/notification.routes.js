import { Router } from 'express';
import { requireAuth } from '../middleware/auth.js';
import { validate } from '../middleware/validate.js';
import {
  listNotifications,
  listNotificationsSchema,
  getUnreadCount,
  markRead,
  markAllRead,
} from '../controllers/notification.controller.js';

const router = Router();

router.use(requireAuth);

router.get('/', validate(listNotificationsSchema, 'query'), listNotifications);
router.get('/unread-count', getUnreadCount);
router.post('/read-all', markAllRead);
router.patch('/:id/read', markRead);

export default router;
