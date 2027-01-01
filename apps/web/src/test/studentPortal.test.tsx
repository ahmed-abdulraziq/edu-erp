import { screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { RequireSession } from '../components/common';
import { sessions } from '../auth/session';
import { applyLocale } from '../i18n';
import { StudentLoginPage } from '../pages/student/StudentLoginPage';
import { StudentHomePage, StudentShell } from '../pages/student/StudentPortal';
import { fakeJwt, json, mockApi } from './api';
import { renderAt, Route } from './render';

const t = (ar: string, en = ar) => ({ ar, en });
const page = (
  <>
    <Route path="/student/login" element={<StudentLoginPage />} />
    <Route path="/student" element={<RequireSession app="student"><StudentShell /></RequireSession>}>
      <Route index element={<StudentHomePage />} />
    </Route>
  </>
);

beforeEach(() => applyLocale('ar'));

it('the student signs in with the first-time code, chooses a password, and sees their own page', async () => {
  const user = userEvent.setup();
  const calls = mockApi({
    'POST /api/core/connect/token': () => json({ access_token: fakeJwt({ tid: 't' }), refresh_token: 'r', token_type: 'Bearer', expires_in: 600 }),
    'GET /api/sis/student/me': () => json({ name: t('سيف تركي المطيري'), student_number: '1', gender: 'male', grade: t('الأول المتوسط'), section: 'A', school: t('مدرسة المثال') }),
    'GET /api/sis/student/announcements': () => json([{ id: 'a', title: t('معرض العلوم'), text: t('في البهو'), starts_on: '2026-12-20', ends_on: '2026-12-31' }]),
    'GET /api/sis/student/attendance': () => json({ student_id: 's', gender: 'male', from: '2026-08-23', to: '2026-12-24', term_code: 'T1', counts: { days: 77, present: 71, absent: 2, late: 3, excused: 1 }, last_absent: null, last_late: null, days: [] }),
    'GET /api/sis/student/results': () => json({ student_id: 's', gender: 'male', results: [], cumulative: null, volunteer: null }),
  });
  renderAt('/student', page);
  await user.click(await screen.findByRole('button', { name: /أول مرة/ })); // بلا جلسة: صفحة الدخول
  await user.type(screen.getByLabelText('اسم الدخول'), 'school.2026-0001');
  await user.type(screen.getByLabelText('رمز أول مرة'), '7k4m-29qx');
  await user.type(screen.getByLabelText('كلمة مرور جديدة'), 'river-tree-7');
  await user.type(screen.getByLabelText('كلمة المرور مرة أخرى'), 'river-tree');
  expect(screen.getByText('الكلمتان مختلفتان')).toBeInTheDocument();
  expect(screen.getByRole('button', { name: 'دخول' })).toBeDisabled();
  await user.type(screen.getByLabelText('كلمة المرور مرة أخرى'), '-7');
  await user.click(screen.getByRole('button', { name: 'دخول' }));
  expect(await screen.findByRole('heading', { name: 'أهلًا سيف' })).toBeInTheDocument();
  expect(Object.fromEntries(new URLSearchParams(calls[0]!.body))).toEqual({ grant_type: 'urn:edu-erp:grant-type:student', client_id: 'student-portal', username: 'school.2026-0001', code: '7k4m-29qx', new_password: 'river-tree-7' });
  expect(await screen.findByText('معرض العلوم')).toBeInTheDocument();
  expect(await screen.findByTestId('my-attendance')).toHaveTextContent('71');
  expect(sessions.get('staff')).toBeNull();
});

it('a stopped account is told so, not shown an error', async () => {
  sessions.set('student', { accessToken: fakeJwt({ tid: 't' }), expiresAt: Date.now() + 600_000 });
  mockApi({ 'GET /api/sis/student/me': () => new Response(null, { status: 403 }) });
  renderAt('/student', page);
  await waitFor(() => expect(screen.getByText('البوابة غير متاحة لك الآن')).toBeInTheDocument());
});
