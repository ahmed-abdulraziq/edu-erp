// العملاء المولَّدون من العقد (core.ts وsis.ts): كل استدعاء للواجهات يمر من هنا، ولا fetch مكتوب يدويًا.
import createClient, { type Middleware } from 'openapi-fetch';
import type { components as CoreSchemas, paths as CorePaths } from './core';
import type { components as SisSchemas, paths as SisPaths } from './sis';
import { claimsOf, clientIdOf, sessions, type App, type Tokens } from '../auth/session';
import { tracingMiddleware } from '../telemetry';

export type CoreModel<K extends keyof CoreSchemas['schemas']> = CoreSchemas['schemas'][K];
export type SisModel<K extends keyof SisSchemas['schemas']> = SisSchemas['schemas'][K];

/** خطأ من الواجهة برمزه الثابت (code في Problem Details، أو error_description من نقطة الرموز). */
export class ApiError extends Error {
  constructor(
    readonly status: number,
    readonly code: string,
    readonly fields: Record<string, string[]> = {},
  ) {
    super(code);
  }
}

export function toApiError(status: number, body: unknown): ApiError {
  const b = (body ?? {}) as { code?: string; error?: string; error_description?: string; errors?: Record<string, string[]> };
  if (b.errors) return new ApiError(status, 'validation', b.errors);
  const code = b.code ?? b.error_description ?? b.error;
  if (code) return new ApiError(status, code);
  return new ApiError(status, status === 403 ? 'forbidden' : 'generic');
}

/** يعيد البيانات أو يرمي ApiError: لا يمر خطأ صامتًا. */
export async function unwrap<T>(call: Promise<{ data?: T; error?: unknown; response: Response }>): Promise<T> {
  let result: { data?: T; error?: unknown; response: Response };
  try {
    result = await call;
  } catch {
    throw new ApiError(0, 'network');
  }
  if (!result.response.ok) throw toApiError(result.response.status, result.error);
  return result.data as T;
}

// الأصل نفسه دائمًا (nginx أو Vite يمرّر /api إلى الخدمتين)؛ عنوان كامل لأن Request خارج المتصفح لا يقبل النسبي
const origin = typeof window === 'undefined' ? 'http://localhost' : window.location.origin;
const coreUrl = `${origin}/api/core`;
const sisUrl = `${origin}/api/sis`;

// الرابط الحاضر لـ fetch عند كل طلب (لا عند الإنشاء)، لتستبدله الاختبارات
const currentFetch = (input: Request) => globalThis.fetch(input);

const formBody = (body: Record<string, unknown>) =>
  new URLSearchParams(Object.entries(body).filter(([, v]) => v != null).map(([k, v]) => [k, String(v)]));

/** عميل النواة بلا جلسة: للدخول وما قبله. */
export const publicCore = createClient<CorePaths>({ baseUrl: coreUrl, fetch: currentFetch });
publicCore.use(tracingMiddleware('core', () => undefined));

/** عميل الطلاب بلا جلسة: صفحة الدفع من رابط الرسالة وحدها. */
export const publicSis = createClient<SisPaths>({ baseUrl: sisUrl, fetch: currentFetch });
publicSis.use(tracingMiddleware('sis', () => undefined));

export async function requestToken(body: CoreModel<'TokenRequest'>): Promise<Tokens & { deviceToken?: string }> {
  const data = await unwrap(
    publicCore.POST('/connect/token', {
      body,
      bodySerializer: formBody,
      headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    }),
  );
  return {
    accessToken: data.access_token,
    refreshToken: data.refresh_token,
    expiresAt: Date.now() + data.expires_in * 1000,
    deviceToken: data.device_token,
  };
}

// تجديد واحد في وقت واحد لكل واجهة، قبل انتهاء الرمز بدقيقة
const refreshing = new Map<App, Promise<Tokens | null>>();

async function freshTokens(app: App): Promise<Tokens | null> {
  const tokens = sessions.get(app);
  if (!tokens || tokens.expiresAt - Date.now() > 60_000 || !tokens.refreshToken) return tokens;
  let pending = refreshing.get(app);
  if (!pending) {
    pending = requestToken({ grant_type: 'refresh_token', client_id: clientIdOf(app), refresh_token: tokens.refreshToken })
      .then((next) => {
        const saved = { accessToken: next.accessToken, refreshToken: next.refreshToken, expiresAt: next.expiresAt };
        sessions.set(app, saved);
        return saved;
      })
      .catch(() => {
        sessions.clear(app);
        return null;
      })
      .finally(() => refreshing.delete(app));
    refreshing.set(app, pending);
  }
  return pending;
}

function authMiddleware(app: App): Middleware {
  return {
    async onRequest({ request }) {
      const tokens = await freshTokens(app);
      if (tokens) request.headers.set('Authorization', `Bearer ${tokens.accessToken}`);
      return request;
    },
    onResponse({ response }) {
      if (response.status === 401) sessions.clear(app); // انتهت الجلسة: تعيد الواجهة للدخول
      return undefined;
    },
  };
}

/** الخروج: الشاشة تعود للدخول فورًا، والخادم ينهي الجلسة. إن لم يصله الطلب انتهت وحدها بعد نصف ساعة. */
export function signOut(app: App): void {
  const tokens = sessions.get(app);
  sessions.clear(app);
  if (!tokens) return;
  const end = async () => {
    const expired = tokens.expiresAt - Date.now() < 5_000 && tokens.refreshToken;
    const access = expired ? (await requestToken({ grant_type: 'refresh_token', client_id: clientIdOf(app), refresh_token: tokens.refreshToken })).accessToken : tokens.accessToken;
    await publicCore.POST('/auth/sign-out', { headers: { Authorization: `Bearer ${access}` }, keepalive: true });
  };
  void end().catch(() => undefined);
}

const inside = /^\/in\/([0-9a-f-]{36})(?=\/|$)/;

/** مدرسة يفتحها موظف المجموعة: التطبيق نفسه تحت ‎/in/{المدرسة}، فتبقى الشاشات وروابطها كما هي وتُقرأ من تلك المدرسة. */
export const viewedSchool = (): string | undefined => inside.exec(window.location.pathname)?.[1];

const viewMiddleware: Middleware = {
  onRequest({ request }) {
    const school = viewedSchool();
    if (school) request.headers.set('X-School', school);
    return request;
  },
};

export function createApi(app: App) {
  const tenant = () => claimsOf(sessions.get(app)?.accessToken).tid;
  const core = createClient<CorePaths>({ baseUrl: coreUrl, fetch: currentFetch });
  const sis = createClient<SisPaths>({ baseUrl: sisUrl, fetch: currentFetch });
  core.use(authMiddleware(app), tracingMiddleware('core', tenant));
  sis.use(authMiddleware(app), tracingMiddleware('sis', tenant));
  if (app === 'staff') sis.use(viewMiddleware);
  return { app, core, sis };
}

export type Api = ReturnType<typeof createApi>;
export const staffApi = createApi('staff');
export const opsApi = createApi('ops');
export const studentApi = createApi('student');
