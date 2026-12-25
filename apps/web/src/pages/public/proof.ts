import { ApiError, type SisModel } from '../../api/client';

const encoder = new TextEncoder();
const batch = 512;

async function hash(text: string): Promise<string> {
  const bytes = new Uint8Array(await crypto.subtle.digest('SHA-256', encoder.encode(text)));
  let hex = '';
  for (const b of bytes) hex += b.toString(16).padStart(2, '0');
  return hex;
}

/** العدد الذي يطلبه الخادم من كل زائر قبل أن يرسل رمزًا: جزء من الثانية في المعتاد، وثوانٍ حين تكثر الطلبات. الخدمتان تطلبانه بالشكل نفسه. */
export async function solve(challenge: SisModel<'ProofChallenge'>): Promise<SisModel<'ProofAnswer'>> {
  for (let from = 0; from < challenge.max; from += batch) {
    const hashes = await Promise.all(Array.from({ length: Math.min(batch, challenge.max - from) }, (_, i) => hash(challenge.salt + String(from + i))));
    const found = hashes.indexOf(challenge.target);
    if (found >= 0) return { token: challenge.token, number: from + found };
  }
  throw new ApiError(409, 'proof_invalid');
}
