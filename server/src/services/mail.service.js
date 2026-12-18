import nodemailer from 'nodemailer';
import { env } from '../config/env.js';
import { logger } from '../utils/logger.js';

let transporter = null;

function getTransporter() {
  if (!env.smtp.enabled) return null;
  if (!transporter) {
    transporter = nodemailer.createTransport({
      host: env.smtp.host,
      port: env.smtp.port,
      secure: env.smtp.secure,
      auth: env.smtp.user ? { user: env.smtp.user, pass: env.smtp.password } : undefined,
    });
  }
  return transporter;
}

/// Envoie le code OTP. Si aucun SMTP n'est configure (developpement), le code
/// est ecrit dans les logs pour que le flux reste testable sans serveur mail.
export async function sendOtpEmail({ to, fullName, code }) {
  if (env.otpDebugLog) {
    logger.info(`OTP pour ${to} : ${code}`);
  }

  const mailer = getTransporter();
  if (!mailer) return;

  const minutes = env.otpTtlMinutes;
  try {
    await mailer.sendMail({
      from: env.smtp.from,
      to,
      subject: `${code} — votre code de verification TardiAfrica`,
      text: `Bonjour ${fullName},\n\nVotre code de verification TardiAfrica est : ${code}\nIl expire dans ${minutes} minutes.\n\nSi vous n'etes pas a l'origine de cette demande, ignorez cet email.`,
      html: `
        <div style="font-family:system-ui,-apple-system,Segoe UI,Roboto,sans-serif;max-width:480px;margin:0 auto;padding:32px 24px;color:#1A1A1A">
          <h1 style="font-size:20px;margin:0 0 8px">Bonjour ${fullName},</h1>
          <p style="color:#6B6B6B;margin:0 0 24px">Voici votre code de verification TardiAfrica.</p>
          <div style="background:#FFF4ED;border:1px solid #FFD9C2;border-radius:16px;padding:24px;text-align:center">
            <span style="font-size:34px;font-weight:700;letter-spacing:10px;color:#E8702A">${code}</span>
          </div>
          <p style="color:#6B6B6B;font-size:14px;margin:24px 0 0">Ce code expire dans ${minutes} minutes. Si vous n'etes pas a l'origine de cette demande, ignorez cet email.</p>
        </div>`,
    });
  } catch (error) {
    logger.error("Echec de l'envoi de l'email OTP", error?.message ?? error);
    // On ne fait pas echouer l'inscription pour un probleme d'email : le code
    // reste valide et l'utilisateur peut demander un renvoi.
  }
}
