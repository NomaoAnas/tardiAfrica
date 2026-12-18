import { Router } from 'express';
import { requireAuth, requireAdmin } from '../middleware/auth.js';
import { validate } from '../middleware/validate.js';
import { writeLimiter } from '../middleware/rateLimits.js';
import {
  createReport,
  createReportSchema,
  listReports,
  listReportsSchema,
  resolveReport,
  resolveReportSchema,
} from '../controllers/report.controller.js';

const router = Router();

router.use(requireAuth);

router.post('/', writeLimiter, validate(createReportSchema), createReport);
router.get('/', requireAdmin, validate(listReportsSchema, 'query'), listReports);
router.patch('/:id', requireAdmin, validate(resolveReportSchema), resolveReport);

export default router;
