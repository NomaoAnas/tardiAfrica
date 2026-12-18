import crypto from 'node:crypto';
import { env } from '../config/env.js';
import { OtpToken, hashCode } from '../models/OtpToken.js';
import { sendOtpEmail } from './mail.service.js';
import { ApiError } from '../utils/ApiError.js';

const MAX_ATTEMPTS = 5;

function generateCode() {
  const max = 10 ** env.otpLength;
  return crypto.randomInt(0, max).toString().padStart(env.otpLength, '0');
}

/// Invalide les codes precedents et en emet un nouveau. Un seul code actif
/// par utilisateur a la fois, pour eviter qu'un ancien email ne reste valide.
export async function issueOtp(user) {
  await OtpToken.deleteMany({ userId: user._id });

  const code = generateCode();
  await OtpToken.create({
    userId: user._id,
    codeHash: await hashCode(code),
    expiresAt: new Date(Date.now() + env.otpTtlMinutes * 60_000),
  });

  await sendOtpEmail({ to: user.email, fullName: user.fullName, code });
  return code;
}

/// Verifie le code et le consomme. Leve une ApiError 400 si invalide/expire.
export async function consumeOtp(userId, code) {
  const token = await OtpToken.findOne({ userId, consumedAt: null }).sort({ createdAt: -1 });

  if (!token || token.expiresAt.getTime() < Date.now()) {
    throw ApiError.badRequest('Code OTP invalide ou expire');
  }

  if (token.attempts >= MAX_ATTEMPTS) {
    await OtpToken.deleteOne({ _id: token._id });
    throw ApiError.badRequest('Trop de tentatives. Demandez un nouveau code.');
  }

  const matches = await token.compareCode(code);
  if (!matches) {
    token.attempts += 1;
    await token.save();
    throw ApiError.badRequest('Code OTP invalide ou expire');
  }

  await OtpToken.deleteOne({ _id: token._id });
}
