// خطوات الدخول بكلمة المرور ثم التحقق الثاني، كما في /auth/password ومنحة mfa في نقطة الرموز.
import { publicCore, requestToken, unwrap } from '../api/client';
import { clientIdOf, devices, sessions, type App } from './session';

export type MfaMode = 'verify' | 'enroll' | 'sms' | 'device';

export interface PasswordStep {
  mode: MfaMode;
  mfaToken: string;
  phoneHint?: string | null;
}

export async function passwordStep(login: string, password: string): Promise<PasswordStep> {
  const data = await unwrap(
    publicCore.POST('/auth/password', { body: { login, password, device_token: (await devices.get(login)) ?? null } }),
  );
  return { mode: data.mfa as MfaMode, mfaToken: data.mfa_token, phoneHint: data.phone_hint };
}

export async function totpSetup(mfaToken: string) {
  const data = await unwrap(publicCore.POST('/auth/mfa/totp/setup', { body: { mfa_token: mfaToken } }));
  return { secret: data.secret, otpauthUri: data.otpauth_uri, mfaToken: data.mfa_token };
}

export async function resendSms(mfaToken: string): Promise<PasswordStep> {
  const data = await unwrap(publicCore.POST('/auth/mfa/sms/resend', { body: { mfa_token: mfaToken } }));
  return { mode: data.mfa as MfaMode, mfaToken: data.mfa_token, phoneHint: data.phone_hint };
}

/** الخطوة الثانية: تحفظ الجلسة، ورمز الجهاز الموثوق إن أعطاه الخادم (بعد رمز الرسالة). */
export async function completeMfa(app: App, login: string, mfaToken: string, code?: string): Promise<void> {
  const tokens = await requestToken({
    grant_type: 'urn:edu-erp:grant-type:mfa',
    client_id: clientIdOf(app),
    mfa_token: mfaToken,
    code,
  });
  if (tokens.deviceToken) await devices.set(login, tokens.deviceToken);
  sessions.set(app, { accessToken: tokens.accessToken, refreshToken: tokens.refreshToken, expiresAt: tokens.expiresAt });
}
