import { Router } from 'express';
import { requireAuth } from '../middleware/auth.js';
import { validate } from '../middleware/validate.js';
import { messageLimiter } from '../middleware/rateLimits.js';
import {
  openConversation,
  openConversationSchema,
  getMyConversations,
  listConversationsSchema,
  getUnreadCount,
  getMessages,
  listMessagesSchema,
  sendMessage,
  sendMessageSchema,
  markAsRead,
} from '../controllers/chat.controller.js';

const router = Router();

router.use(requireAuth);

router.get('/conversations', validate(listConversationsSchema, 'query'), getMyConversations);
router.post('/conversations', validate(openConversationSchema), openConversation);
router.get('/unread-count', getUnreadCount);
router.get('/conversations/:id/messages', validate(listMessagesSchema, 'query'), getMessages);
router.post(
  '/conversations/:id/messages',
  messageLimiter,
  validate(sendMessageSchema),
  sendMessage,
);
router.patch('/conversations/:id/read', markAsRead);

export default router;
