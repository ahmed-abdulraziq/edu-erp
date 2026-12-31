import { screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { sessions } from '../auth/session';
import { LoginPage } from '../pages/auth/LoginPage';
import { AcceptInvitationPage } from '../pages/auth/PasswordPages';
import { fakeJwt, json, mockApi } from './api';
import { renderAt, Route } from './render';

async function typeCode(code: string) {
  const user = userEvent.setup();
  const first = await screen.findByLabelText('الرقم 1');
  await user.click(first);
  await user.keyboard(code);
}

describe('staff sign-in', () => {
  it('asks for the authenticator code after the password and keeps the session', async () => {
    const access = fakeJwt({ sub: 'p1', tid: 't1' });
    const calls = mockApi({
      'POST /api/core/auth/password': () => json({ mfa_token: 'm1', mfa: 'verify' }),
      'POST /api/core/connect/token': () => json({ access_token: access, refresh_token: 'r1', token_type: 'Bearer', expires_in: 600 }),
    });
    const user = userEvent.setup();
    renderAt('/login', <><Route path="/login" element={<LoginPage app="staff" />} /><Route path="/" element={<p>home</p>} /></>);

    await user.type(screen.getByLabelText(/البريد أو رقم الجوال/), 'admin@school.test');
    await user.type(screen.getByLabelText(/كلمة المرور/), 'admin-password-1');
    await user.click(screen.getByRole('button', { name: 'دخول' }));

    expect(await screen.findByText('رمز تطبيق المصادقة')).toBeInTheDocument();
    await typeCode('123456');

    expect(await screen.findByText('home')).toBeInTheDocument();
    expect(sessions.get('staff')?.accessToken).toBe(access);
    const token = calls.find((c) => c.key === 'POST /api/core/connect/token')!;
    const form = new URLSearchParams(token.body);
    expect(form.get('grant_type')).toBe('urn:edu-erp:grant-type:mfa');
    expect(form.get('client_id')).toBe('staff-portal');
    expect(form.get('mfa_token')).toBe('m1');
    expect(form.get('code')).toBe('123456');
  });

  it('shows the enrolment QR and secret on first sign-in', async () => {
    mockApi({
      'POST /api/core/auth/password': () => json({ mfa_token: 'm1', mfa: 'enroll' }),
      'POST /api/core/auth/mfa/totp/setup': () => json({ secret: 'JBSWY3DPEHPK3PXP', otpauth_uri: 'otpauth://totp/edu-erp:a?secret=JBSWY3DPEHPK3PXP', mfa_token: 'm2' }),
    });
    const user = userEvent.setup();
    renderAt('/ops/login', <Route path="/ops/login" element={<LoginPage app="ops" />} />);

    await user.type(screen.getByLabelText(/البريد أو رقم الجوال/), 'ops@edu.test');
    await user.type(screen.getByLabelText(/كلمة المرور/), 'pw-1234567890');
    await user.click(screen.getByRole('button', { name: 'دخول' }));

    expect(await screen.findByText('فعّل التحقق متعدد العوامل')).toBeInTheDocument();
    expect(screen.getByTestId('totp-secret')).toHaveTextContent('JBSWY3DPEHPK3PXP');
    expect(screen.getByAltText('QR')).toHaveAttribute('src', expect.stringMatching(/^data:image\/png/));
  });

  it('shows the server error in the current language and keeps the user on the code step', async () => {
    mockApi({
      'POST /api/core/auth/password': () => json({ mfa_token: 'm1', mfa: 'verify' }),
      'POST /api/core/connect/token': () => json({ error: 'invalid_grant', error_description: 'invalid_code' }, 400),
    });
    const user = userEvent.setup();
    renderAt('/login', <Route path="/login" element={<LoginPage app="staff" />} />);
    await user.type(screen.getByLabelText(/البريد أو رقم الجوال/), 'a@b.test');
    await user.type(screen.getByLabelText(/كلمة المرور/), 'x');
    await user.click(screen.getByRole('button', { name: 'دخول' }));
    await typeCode('000000');

    expect(await screen.findByRole('alert')).toHaveTextContent('الرمز غير صحيح أو انتهت صلاحيته.');
    await waitFor(() => expect(sessions.get('staff')).toBeNull());
  });

  it.each(['#token=T-1.a~b', '?token=T-1.a~b'])('takes the invitation from the link: %s', async (link) => {
    const calls = mockApi({ 'POST /api/core/auth/invitations/accept': () => new Response(null, { status: 204 }) });
    const user = userEvent.setup();
    renderAt(`/accept-invitation${link}`, <Route path="/accept-invitation" element={<AcceptInvitationPage />} />);

    await user.type(screen.getByLabelText(/^كلمة المرور الجديدة/), 'admin-password-1');
    await user.type(screen.getByLabelText(/^تأكيد كلمة المرور/), 'admin-password-1');
    await user.click(screen.getByRole('button', { name: 'تعيين كلمة المرور' }));

    expect(await screen.findByText(/حسابك جاهز/)).toBeInTheDocument();
    expect(JSON.parse(calls[0]!.body)).toEqual({ token: 'T-1.a~b', password: 'admin-password-1' });
  });
});
