import { ApiError, publicSis, unwrap, type SisModel } from '../../../api/client';

export type MyApplication = SisModel<'MyApplication'>;
export type PageInfo = SisModel<'ApplyPageInfo'>;

export const maxFileSize = 5 * 1024 * 1024;
export const draftDays = 7;

// جلسة المتقدم في هذا التبويب وحده: تنتهي بإغلاقه، ولا تبقى في جهاز يستعمله غيره
const key = (slug: string) => `edu.apply.${slug}`;
export interface Applicant {
  token: string;
  phone: string;
}

export function readApplicant(slug: string): Applicant | null {
  try {
    const saved = JSON.parse(sessionStorage.getItem(key(slug)) ?? 'null') as Applicant | null;
    return saved?.token ? saved : null;
  } catch {
    return null;
  }
}

export function keepApplicant(slug: string, applicant: Applicant | null) {
  if (applicant) sessionStorage.setItem(key(slug), JSON.stringify(applicant));
  else sessionStorage.removeItem(key(slug));
}

export const signed = (applicant: Applicant) => ({ headers: { 'X-Applicant-Token': applicant.token } });

export const sessionEnded = (e: unknown) => e instanceof ApiError && e.code === 'applicant_session';

const encoder = new TextEncoder();
const batch = 512;

async function hash(text: string): Promise<string> {
  const bytes = new Uint8Array(await crypto.subtle.digest('SHA-256', encoder.encode(text)));
  let hex = '';
  for (const b of bytes) hex += b.toString(16).padStart(2, '0');
  return hex;
}

/** العدد الذي يطلبه الخادم قبل كل رسالة رمز: جزء من الثانية في المعتاد، وثوانٍ حين تكثر الطلبات على المدرسة. */
export async function solve(challenge: SisModel<'ProofChallenge'>): Promise<SisModel<'ProofAnswer'>> {
  for (let from = 0; from < challenge.max; from += batch) {
    const hashes = await Promise.all(Array.from({ length: Math.min(batch, challenge.max - from) }, (_, i) => hash(challenge.salt + String(from + i))));
    const found = hashes.indexOf(challenge.target);
    if (found >= 0) return { token: challenge.token, number: from + found };
  }
  throw new ApiError(409, 'proof_invalid');
}

/** يطلب التحدي ويحلّه ثم يرسل الرمز إلى الجوال. */
export async function sendCode(slug: string, phone: string, locale: string): Promise<void> {
  const path = { params: { path: { slug } } };
  const proof = await solve(await unwrap(publicSis.POST('/apply/{slug}/challenge', path)));
  await unwrap(publicSis.POST('/apply/{slug}/code', { ...path, body: { phone, locale, proof } }));
}
