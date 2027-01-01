import { ApiError, publicSis, unwrap, type SisModel } from '../../../api/client';
import { solve } from '../proof';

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

/** يطلب التحدي ويحلّه ثم يرسل الرمز إلى الجوال. */
export async function sendCode(slug: string, phone: string, locale: string): Promise<void> {
  const path = { params: { path: { slug } } };
  const proof = await solve(await unwrap(publicSis.POST('/apply/{slug}/challenge', path)));
  await unwrap(publicSis.POST('/apply/{slug}/code', { ...path, body: { phone, locale, proof } }));
}
