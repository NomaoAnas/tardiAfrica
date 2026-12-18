import mongoose from 'mongoose';
import bcrypt from 'bcryptjs';

/// Code a usage unique pour la verification d'email. Le code n'est jamais
/// stocke en clair et le document expire tout seul (index TTL).
const otpTokenSchema = new mongoose.Schema(
  {
    userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true, index: true },
    codeHash: { type: String, required: true },
    expiresAt: { type: Date, required: true },
    attempts: { type: Number, default: 0 },
    consumedAt: { type: Date, default: null },
  },
  { timestamps: true },
);

otpTokenSchema.index({ expiresAt: 1 }, { expireAfterSeconds: 0 });

otpTokenSchema.methods.compareCode = function compareCode(plain) {
  return bcrypt.compare(plain, this.codeHash);
};

export const OtpToken = mongoose.model('OtpToken', otpTokenSchema);

export function hashCode(plain) {
  return bcrypt.hash(plain, 8);
}
