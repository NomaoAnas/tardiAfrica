import { Router } from 'express';
import rateLimit from 'express-rate-limit';
import { validate } from '../middleware/validate.js';
import { requireAuth } from '../middleware/auth.js';
import {
  signUp,
  signUpSchema,
  verifyOtp,
  verifyOtpSchema,
  resendOtp,
  resendOtpSchema,
  signIn,
  signInSchema,
  signOut,
  me,
  changePassword,
  changePasswordSchema,
  signOutAll,
} from '../controllers/auth.controller.js';

const router = Router();

/// Les endpoints d'authentification sont les plus exposes au bruteforce.
const authLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  limit: 30,
  standardHeaders: 'draft-7',
  legacyHeaders: false,
  message: { error: { message: 'Trop de tentatives, reessayez dans quelques minutes' } },
});

const otpLimiter = rateLimit({
  windowMs: 60 * 60 * 1000,
  limit: 10,
  standardHeaders: 'draft-7',
  legacyHeaders: false,
  message: { error: { message: 'Trop de demandes de code, reessayez plus tard' } },
});

router.post('/signup', authLimiter, validate(signUpSchema), signUp);
router.post('/verify-otp', authLimiter, validate(verifyOtpSchema), verifyOtp);
router.post('/resend-otp', otpLimiter, validate(resendOtpSchema), resendOtp);
router.post('/signin', authLimiter, validate(signInSchema), signIn);
router.post('/signout', signOut);
router.get('/me', requireAuth, me);
router.post('/change-password', requireAuth, authLimiter, validate(changePasswordSchema), changePassword);
router.post('/signout-all', requireAuth, signOutAll);

export default router;
