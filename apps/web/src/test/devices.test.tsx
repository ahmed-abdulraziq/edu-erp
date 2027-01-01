import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { signOut, staffApi } from '../api/client';
import { sessions } from '../auth/session';
import { applyLocale } from '../i18n';
import { DevicesPage } from '../pages/account/DevicesPage';
import { fakeJwt, json, mockApi } from './api';
import { renderAt, Route } from './render';

const device = (id: string, over: object) => ({
  id, app: 'staff-portal', browser: 'Chrome', system: 'Windows', school: { ar: 'مدارس الأفق', en: 'Horizon' }, ip_address: '192.0.2.4',
  signed_in_at: '2026-12-30T05:00:00Z', last_seen_at: '2026-12-31T05:00:00Z', current: false, ...over,
});

describe('my devices', () => {
  beforeEach(() => {
    applyLocale('ar');
    sessions.set('staff', { accessToken: fakeJwt({ tid: 't' }), refreshToken: 'r', expiresAt: Date.now() + 600_000 });
  });

  it('names each device, keeps this one, and signs out a lost phone', async () => {
    let list = [device('here', { current: true }), device('lost', { browser: 'Safari', system: 'iPhone' })];
    const calls = mockApi({
      'GET /api/core/me/sessions': () => json(list),
      'POST /api/core/me/sessions/lost/end': () => {
        list = list.slice(0, 1);
        return new Response(null, { status: 204 });
      },
    });
    renderAt('/devices', <Route path="/devices" element={<DevicesPage api={staffApi} />} />);
    const here = await screen.findByTestId('this-device');
    expect(here).toHaveTextContent('Chrome على Windows');
    expect(within(here).queryByRole('button')).toBeNull();
    await userEvent.click(within(screen.getByTestId('other-device')).getByRole('button', { name: 'أخرجه' }));
    const dialog = await screen.findByRole('dialog', { name: 'إخراج Safari على iPhone؟' });
    await userEvent.click(within(dialog).getByRole('button', { name: 'أخرجه' }));
    await waitFor(() => expect(screen.queryByTestId('other-device')).toBeNull());
    expect(calls.filter((c) => c.key.endsWith('/end'))).toHaveLength(1);
    expect(screen.queryByRole('button', { name: 'أخرج كل الأجهزة الأخرى' })).toBeNull(); // لا جهاز آخر
  });

  it('leaves the screen at once and ends the session on the server, even with an expired token', async () => {
    const fresh = fakeJwt({ tid: 't', fresh: true });
    const calls = mockApi({
      'POST /api/core/connect/token': () => json({ access_token: fresh, refresh_token: 'r2', expires_in: 600, token_type: 'Bearer' }),
      'POST /api/core/auth/sign-out': () => new Response(null, { status: 204 }),
    });
    sessions.set('staff', { accessToken: fakeJwt({ tid: 't' }), refreshToken: 'r', expiresAt: Date.now() - 1000 });
    signOut('staff');
    expect(sessions.get('staff')).toBeNull();
    await waitFor(() => expect(calls.at(-1)?.key).toBe('POST /api/core/auth/sign-out'));
    expect(calls.at(-1)?.headers.get('Authorization')).toBe(`Bearer ${fresh}`);
    expect(sessions.get('staff')).toBeNull();
  });
});
