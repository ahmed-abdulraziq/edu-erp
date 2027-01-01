import { screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { createHash } from 'node:crypto';
import { sessions } from '../auth/session';
import { applyLocale } from '../i18n';
import { LegalPage } from '../pages/public/legal';
import { legalVersion } from '../pages/public/legalText';
import { SignupPage } from '../pages/public/signup/SignupPage';
import { fakeJwt, json, mockApi } from './api';
import { renderAt, Route } from './render';

const challenge = { token: 'proof', salt: 'ملح', target: createHash('sha256').update('ملح7').digest('hex'), max: 20 };
const page = { challenge, terms_version: legalVersion, trial_days: 30, trial_students: 100 };
const state = (step: string, code_sent = true) => ({ step, email: 'hind@school.test', phone: '+966512345678', code_sent });
const routes = (
  <>
    <Route path="/signup" element={<SignupPage />} />
    <Route path="/terms" element={<LegalPage kind="terms" />} />
    <Route path="/login" element={<p>صفحة الدخول</p>} />
    <Route path="/" element={<p>رئيسية المدرسة</p>} />
  </>
);

beforeEach(() => {
  applyLocale('ar');
  sessionStorage.clear();
  sessions.clear('staff');
});

async function fill(user: ReturnType<typeof userEvent.setup>) {
  await user.type(await screen.findByLabelText(/^اسم المدرسة/), 'مدارس الأفق');
  await user.type(screen.getByLabelText(/^السجل التجاري/), '٤٠٣٠٠٠٠٠٠١');
  await user.type(screen.getByLabelText(/^عدد الطلاب/), '420');
  await user.type(screen.getByLabelText(/^اسمك/), 'هند العتيبي');
  await user.type(screen.getByLabelText(/^بريد العمل/), 'hind@school.test');
  await user.type(screen.getByLabelText(/^الجوال/), '٠٥١٢٣٤٥٦٧٨');
}

describe('a school signing up alone', () => {
  it('goes from its details to its own home without anyone else', async () => {
    const user = userEvent.setup();
    const calls = mockApi({
      'GET /api/core/signup': () => json(page),
      'POST /api/core/signup': () => json({ token: 'mine', state: state('email') }, 201),
      'POST /api/core/signup/email': () => json(state('phone')),
      'POST /api/core/signup/phone': () => json(state('password', false)),
      'POST /api/core/signup/complete': () => json({ tenant_id: 't', trial_ends_on: '2027-01-24', login: { mfa: 'enroll', mfa_token: 'm1' } }, 201),
      'POST /api/core/auth/mfa/totp/setup': () => json({ secret: 'ABCD', otpauth_uri: 'otpauth://totp/x?secret=ABCD', mfa_token: 'm2' }),
      'POST /api/core/connect/token': () => json({ access_token: fakeJwt({ tid: 't' }), refresh_token: 'r', expires_in: 600 }),
    });
    renderAt('/signup', routes);
    await fill(user);
    const next = screen.getByRole('button', { name: 'التالي: تأكيد البريد' });
    expect(next).toBeDisabled(); // بلا موافقة على الشروط
    await user.click(screen.getByRole('checkbox'));
    await user.click(next);
    expect(await screen.findByText(/hind@school\.test/)).toBeInTheDocument();
    const sent = JSON.parse(calls.find((c) => c.key === 'POST /api/core/signup')!.body) as Record<string, unknown>;
    expect(sent).toMatchObject({ commercial_registration: '4030000001', students: 420, phone: '+966512345678', terms_version: legalVersion, proof: { token: 'proof', number: 7 } });
    await user.type(screen.getByLabelText('الرقم 1'), '111111');
    expect(await screen.findByText(/051 234 5678/)).toBeInTheDocument();
    await user.type(screen.getByLabelText('الرقم 1'), '222222');
    await user.type(await screen.findByLabelText(/^كلمة المرور الجديدة/), 'long-enough-password');
    await user.type(screen.getByLabelText(/^تأكيد كلمة المرور/), 'long-enough-password');
    await user.click(screen.getByRole('button', { name: 'أنشئ مدرستي' }));
    expect(await screen.findByTestId('totp-secret')).toHaveTextContent('ABCD');
    await user.type(screen.getByLabelText('الرقم 1'), '333333');
    expect(await screen.findByText('رئيسية المدرسة')).toBeInTheDocument();
    expect(sessions.get('staff')?.refreshToken).toBe('r');
    expect(sessionStorage.getItem('edu.signup')).toBeNull();
  });

  it('continues from its step after a reload, and corrects a registration that is taken', async () => {
    const user = userEvent.setup();
    sessionStorage.setItem('edu.signup', 'mine');
    const calls = mockApi({
      'GET /api/core/signup': () => json(page),
      'POST /api/core/signup/state': () => json(state('password', false)),
      'POST /api/core/signup/complete': () => json({ code: 'registration_used' }, 409),
    });
    renderAt('/signup', routes);
    await user.type(await screen.findByLabelText(/^كلمة المرور الجديدة/), 'long-enough-password');
    await user.type(screen.getByLabelText(/^تأكيد كلمة المرور/), 'long-enough-password');
    await user.click(screen.getByRole('button', { name: 'أنشئ مدرستي' }));
    await user.type(await screen.findByLabelText(/^السجل التجاري/), '4030000002');
    await user.click(screen.getByRole('button', { name: 'أنشئ مدرستي' }));
    await waitFor(() => expect(calls.filter((c) => c.key.endsWith('/complete'))).toHaveLength(2));
    expect(calls.at(-1)!.body).toContain('4030000002');
  });

  it('says so when signup is closed, and shows a draft of the terms', async () => {
    mockApi({ 'GET /api/core/signup': () => json({ code: 'not_found' }, 404) });
    const { unmount } = renderAt('/signup', routes);
    expect(await screen.findByText('التسجيل الذاتي لم يُفتح بعد')).toBeInTheDocument();
    unmount();
    renderAt('/terms', routes);
    expect(screen.getByText(/مسودة قبل المراجعة القانونية/)).toBeInTheDocument();
  });
});
