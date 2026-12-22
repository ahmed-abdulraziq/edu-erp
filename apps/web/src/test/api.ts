import { vi } from 'vitest';

type Handler = (request: Request) => Response | Promise<Response>;

export const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { 'Content-Type': status >= 400 ? 'application/problem+json' : 'application/json' } });

/** خادم وهمي على مستوى fetch: "POST /api/core/auth/password" -> رد. يسجّل الطلبات للفحص. */
export function mockApi(routes: Record<string, Handler>) {
  const calls: { key: string; body: string; headers: Headers }[] = [];
  vi.stubGlobal('fetch', async (input: Request) => {
    const url = new URL(input.url);
    const key = `${input.method} ${url.pathname}`;
    calls.push({ key, body: await input.clone().text(), headers: input.headers });
    const handler = routes[key];
    if (!handler) return json({ code: 'not_mocked', key }, 404);
    return handler(input);
  });
  return calls;
}

export const fakeJwt = (claims: Record<string, unknown>) =>
  `e30.${btoa(JSON.stringify(claims)).replace(/=+$/, '').replace(/\+/g, '-').replace(/\//g, '_')}.sig`;
