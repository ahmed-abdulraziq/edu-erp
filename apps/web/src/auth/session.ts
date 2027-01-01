// الجلسة لكل واجهة على حدة (لوحة التشغيل وبوابة الموظفين وبوابة الطالب)، في ذاكرة التبويب لا في التخزين الدائم:
// تنتهي بإغلاقه. رمز الوصول 10 دقائق، ويُجدَّد قبل انتهائه برمز التجديد (يتبدّل مع كل استخدام).

export type App = 'staff' | 'ops' | 'student';

export interface Tokens {
  accessToken: string;
  refreshToken?: string;
  expiresAt: number;
}

export interface Claims {
  sub?: string;
  tid?: string;
  pid?: string;
  op?: string;
  exp?: number;
}

const clients: Record<App, string> = { staff: 'staff-portal', ops: 'ops-console', student: 'student-portal' };
export const clientIdOf = (app: App): string => clients[app];

const storageKey = (app: App) => `edu.session.${app}`;
const listeners = new Set<() => void>();

export const sessions = {
  get(app: App): Tokens | null {
    const raw = sessionStorage.getItem(storageKey(app));
    return raw ? (JSON.parse(raw) as Tokens) : null;
  },
  set(app: App, tokens: Tokens): void {
    sessionStorage.setItem(storageKey(app), JSON.stringify(tokens));
    listeners.forEach((l) => l());
  },
  clear(app: App): void {
    sessionStorage.removeItem(storageKey(app));
    listeners.forEach((l) => l());
  },
  subscribe(listener: () => void): () => void {
    listeners.add(listener);
    return () => listeners.delete(listener);
  },
};

export function claimsOf(accessToken: string | undefined): Claims {
  const payload = accessToken?.split('.')[1];
  if (!payload) return {};
  try {
    const json = atob(payload.replace(/-/g, '+').replace(/_/g, '/'));
    return JSON.parse(new TextDecoder().decode(Uint8Array.from(json, (c) => c.charCodeAt(0)))) as Claims;
  } catch {
    return {};
  }
}

// رمز الجهاز الموثوق (بعد رمز الرسالة): دائم على هذا الجهاز، ومفتاحه بصمة المعرّف لا المعرّف نفسه.
async function deviceKey(login: string): Promise<string> {
  const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(login.trim().toLowerCase()));
  return `edu.device.${Array.from(new Uint8Array(digest).slice(0, 12), (b) => b.toString(16).padStart(2, '0')).join('')}`;
}

export const devices = {
  async get(login: string): Promise<string | undefined> {
    return localStorage.getItem(await deviceKey(login)) ?? undefined;
  },
  async set(login: string, token: string): Promise<void> {
    localStorage.setItem(await deviceKey(login), token);
  },
};
