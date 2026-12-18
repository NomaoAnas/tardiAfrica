import mongoose from 'mongoose';

const verificationRequestSchema = new mongoose.Schema(
  {
    userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true, index: true },
    documentUrls: { type: [String], required: true },
    documentType: {
      type: String,
      enum: ['national_id', 'passport', 'driving_license'],
      required: true,
    },
    status: {
      type: String,
      enum: ['none', 'pending', 'approved', 'rejected'],
      default: 'pending',
      index: true,
    },
    submittedAt: { type: Date, default: Date.now },
    reviewedAt: { type: Date, default: null },
    reviewNote: { type: String, default: null },
  },
  { timestamps: true },
);

verificationRequestSchema.methods.toPublicJSON = function toPublicJSON() {
  return {
    id: this._id.toString(),
    userId: this.userId.toString(),
    documentUrls: this.documentUrls,
    documentType: this.documentType,
    status: this.status,
    submittedAt: this.submittedAt.toISOString(),
    reviewedAt: this.reviewedAt ? this.reviewedAt.toISOString() : null,
    reviewNote: this.reviewNote,
  };
};

export const VerificationRequest = mongoose.model('VerificationRequest', verificationRequestSchema);
