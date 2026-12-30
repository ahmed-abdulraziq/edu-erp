import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { createHash } from 'node:crypto';
import { sessions } from '../auth/session';
import { applyLocale } from '../i18n';
import { ApplyPage } from '../pages/public/apply/ApplyPage';
import { keepApplicant } from '../pages/public/apply/session';
import { solve } from '../pages/public/proof';
import { AdmissionPage } from '../pages/staff/admissions/AdmissionPage';
import { AdmissionSetupPage } from '../pages/staff/admissions/AdmissionSetupPage';
import { RegisterPage } from '../pages/staff/admissions/RegisterPage';
import { StaffShell } from '../pages/staff/StaffShell';
import { fakeJwt, json, mockApi } from './api';
import { renderAt, Route } from './render';

const t = (ar: string | null, en = ar) => ({ ar, en });
const challenge = (number: number) => ({ token: 'proof-1', salt: 'salt', target: createHash('sha256').update(`salt${number}`).digest('hex'), max: 5000 });
const data = (over: object = {}) => ({
  academic_year_id: 'y1', grade_id: 'g1', legal_name: t('ليان تركي سعد المطيري'), birth_date: '2020-03-14', gender: 'female', nationality: 'SA', id_type: 'national_id', id_number: '1000000008', address: null, previous_school: null,
  guardian_name: t('تركي سعد المطيري'), relationship: 'father', email: null, second_name: null, second_relationship: null, second_phone: null, payer: 'applicant', note: null, locale: 'ar', version: null, ...over,
});
const documents = [{ id: 'doc1', name: t('هوية الطالب'), from_order: 0, to_order: 12, is_required: true }];
const fees = {
  lines: [{ item: t('الرسوم الدراسية'), amount: 18000, tax: 0 }, { item: t('الكتب'), amount: 900, tax: 135 }], total: 19035,
  plans: [{ id: 'p1', name: t('فصلية'), is_default: true, installments: [{ due_on: '2020-09-15', total: 8235 }, { due_on: '2099-01-15', total: 10800 }] }],
};
const mine = (over: object = {}) => ({
  id: 'a1', number: 'ADM-2026-000001', status: 'submitted', version: 3, editable: false, academic_year_id: 'y1', academic_year: '2026-2027', grade_id: 'g1', grade: t('الأول الابتدائي'), data: data(), phone: '+966500000001',
  files: [], documents, meeting: null, steps: [{ kind: 'submitted', at: '2026-12-24T09:00:00Z', message: null }], confirm_by: null, confirmed: false, fees: null, ...over,
});
const page = {
  school: t('مدارس المثال'), logo: null, intro: t(null), retention_days: 90, documents,
  rounds: [{ academic_year_id: 'y1', academic_year: '2026-2027', starts_on: '2026-08-23', closes_on: '2027-01-31', grades: [
    { grade_id: 'g1', grade: t('الأول الابتدائي'), grade_order: 1, gender: 'boys', full: false, needs_meeting: false },
    { grade_id: 'g1', grade: t('الأول الابتدائي'), grade_order: 1, gender: 'girls', full: true, needs_meeting: false },
  ] }],
};

beforeEach(() => {
  applyLocale('ar');
  sessionStorage.clear();
});

describe('public application', () => {
  const route = <Route path="/apply/:slug" element={<ApplyPage />} />;
  const base = '/api/sis/apply/mithal';

  it('finds the number the server asks for, and gives up when there is none', async () => {
    await expect(solve(challenge(1234))).resolves.toEqual({ token: 'proof-1', number: 1234 });
    await expect(solve({ ...challenge(1), target: 'none', max: 600 })).rejects.toMatchObject({ code: 'proof_invalid' });
  });

  it('signs in by a code to the phone after a proof, and keeps the session in this tab only', async () => {
    const user = userEvent.setup();
    const calls = mockApi({
      [`GET ${base}`]: () => json(page),
      [`POST ${base}/challenge`]: () => json(challenge(700)),
      [`POST ${base}/code`]: () => json({ status: 'sent' }),
      [`POST ${base}/session`]: () => json({ token: 'applicant-token', expires_at: '2026-12-24T12:00:00Z' }),
      [`GET ${base}/applications`]: () => json([]),
    });
    renderAt('/apply/mithal', route);
    const grades = await screen.findByTestId('open-grades');
    expect(within(grades).getByText('متاح')).toBeInTheDocument();
    expect(within(grades).getByText(/قائمة انتظار|انتظار/)).toBeInTheDocument();
    await user.type(screen.getByLabelText('رقم الجوال'), '٠٥٠٠٠٠٠٠٠١');
    await user.click(screen.getByRole('button', { name: 'أرسل الرمز' }));
    await user.click(await screen.findByLabelText('الرقم 1'));
    await user.keyboard('123456');
    await screen.findByRole('button', { name: 'ابدأ طلبًا جديدًا' });
    expect(JSON.parse(calls.find((c) => c.key.endsWith('/code'))!.body)).toEqual({ phone: '+966500000001', locale: 'ar', proof: { token: 'proof-1', number: 700 } });
    expect(calls.at(-1)!.headers.get('X-Applicant-Token')).toBe('applicant-token');
    expect(JSON.stringify({ ...localStorage })).not.toContain('applicant-token');
  });

  it('refuses an impossible identity number before the server sees it, then saves and asks for the documents', async () => {
    const user = userEvent.setup();
    keepApplicant('mithal', { token: 'k', phone: '+966500000001' });
    const draft = mine({ status: 'draft', number: null, editable: true, version: 1, steps: [] });
    const calls = mockApi({
      [`GET ${base}`]: () => json(page),
      [`GET ${base}/applications`]: () => json([]),
      [`POST ${base}/applications`]: () => json(draft, 201),
    });
    renderAt('/apply/mithal', route);
    await user.click(await screen.findByRole('button', { name: 'ابدأ طلبًا جديدًا' }));
    await user.click(screen.getByRole('radio', { name: 'أنثى' }));
    expect(screen.getByRole('combobox', { name: 'الصف المطلوب' })).toBeEnabled();
    await user.click(screen.getByRole('combobox', { name: 'الصف المطلوب' }));
    await user.click(await screen.findByText('الأول الابتدائي · قائمة انتظار', { selector: '[role=option] span' }));
    await user.type(screen.getByLabelText('الاسم الرباعي بالعربية'), 'ليان تركي سعد المطيري');
    await user.type(screen.getByLabelText('تاريخ الميلاد'), '2020-03-14');
    await user.type(screen.getByLabelText('هوية وطنية'), '1234567890');
    await user.click(screen.getByRole('button', { name: 'التالي' }));
    expect(await screen.findByText('راجع الرقم؛ لا يطابق نوع الهوية.')).toBeInTheDocument();
    await user.clear(screen.getByLabelText('هوية وطنية'));
    await user.type(screen.getByLabelText('هوية وطنية'), '1000000008');
    await user.click(screen.getByRole('button', { name: 'التالي' }));
    await user.type(await screen.findByLabelText('اسمك الكامل'), 'تركي سعد المطيري');
    await user.click(screen.getByRole('combobox', { name: 'صلتك بالطالب' }));
    await user.click(await screen.findByText('الأب', { selector: '[role=option] span' }));
    await user.click(screen.getByRole('button', { name: 'حفظ ومتابعة' }));
    expect(await screen.findByTestId('document')).toHaveTextContent('هوية الطالب');
    expect(screen.getByRole('button', { name: 'مراجعة وإرسال' })).toBeDisabled();
    expect(JSON.parse(calls.find((c) => c.key === `POST ${base}/applications`)!.body)).toMatchObject({ grade_id: 'g1', gender: 'female', id_number: '1000000008', relationship: 'father', payer: 'applicant', second_phone: null });
  }, 20_000);

  it('shows the year fees to an accepted applicant and confirms the seat', async () => {
    const user = userEvent.setup();
    keepApplicant('mithal', { token: 'k', phone: '+966500000001' });
    const accepted = mine({ status: 'accepted', fees, confirm_by: '2027-01-07', steps: [{ kind: 'accepted', at: '2026-12-24T10:00:00Z', message: null }] });
    const calls = mockApi({
      [`GET ${base}`]: () => json(page),
      [`GET ${base}/applications`]: () => json([accepted]),
      [`POST ${base}/applications/a1/confirm`]: () => json({ ...accepted, confirmed: true, version: 4 }),
    });
    renderAt('/apply/mithal', route);
    const box = await screen.findByTestId('application-fees');
    expect(box).toHaveTextContent('19,035');
    expect(box).toHaveTextContent('يستحق عند التسجيل'); // موعد القسط الأول مضى
    await user.click(screen.getByRole('button', { name: 'أؤكد المقعد' }));
    expect(await screen.findByText(/أكّدت المقعد/)).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'أؤكد المقعد' })).not.toBeInTheDocument();
    expect(JSON.parse(calls.find((c) => c.key.endsWith('/confirm'))!.body)).toEqual({ version: 3 });
  });

  it('returns to the sign-in when the session has ended', async () => {
    keepApplicant('mithal', { token: 'old', phone: '+966500000001' });
    mockApi({ [`GET ${base}`]: () => json(page), [`GET ${base}/applications`]: () => json({ code: 'applicant_session' }, 401) });
    renderAt('/apply/mithal', route);
    expect(await screen.findByLabelText('رقم الجوال')).toBeInTheDocument();
    expect(sessionStorage.length).toBe(0);
  });
});

describe('staff admissions', () => {
  const me = (permissions: string[], features = ['sis.students', 'sis.admissions']) => ({
    person_id: 'p', display_name: t('سعاد'), locale: 'ar', is_operator: false,
    profile: { profile_id: 'pr', tenant_id: 't', kind: 'staff', school_name: t('مدرسة المثال') }, permissions, features,
  });
  const all = ['sis.student.read', 'sis.admissions.read', 'sis.admissions.process', 'sis.admissions.decide', 'sis.admissions.manage'];
  const pool = { grade_id: 'g1', grade: t('الأول الابتدائي'), grade_order: 1, gender: 'girls', seats: 50, taken: 48, free: 2, pending: 1, waiting: 0, needs_meeting: false };
  const detail = (over: object = {}) => ({
    id: 'a1', number: 'ADM-2026-000001', status: 'submitted', version: 3, academic_year_id: 'y1', academic_year: '2026-2027', year_status: 'open', year_starts_on: '2026-08-23', grade_id: 'g1', grade: t('الأول الابتدائي'),
    data: data(), phone: '+966500000001', submitted_at: '2026-12-24T09:00:00Z', waiting_position: null, confirm_by: null, confirmed_at: null, decline_reason: null, student_id: null, deletes_on: null,
    pool, missing_documents: [], files: [], meetings: [], steps: [], known_guardian: null, same_child: [], ...over,
  });
  const shell = (
    <Route path="/" element={<StaffShell />}>
      <Route path="admissions/setup" element={<AdmissionSetupPage />} />
      <Route path="admissions/:id" element={<AdmissionPage />} />
      <Route path="admissions/:id/register" element={<RegisterPage />} />
    </Route>
  );
  beforeEach(() => sessions.set('staff', { accessToken: fakeJwt({ tid: 't' }), expiresAt: Date.now() + 600_000 }));

  it('accepts with the version read, and offers no step the status does not allow', async () => {
    const user = userEvent.setup();
    const calls = mockApi({
      'GET /api/core/auth/me': () => json(me(all)),
      'GET /api/sis/admissions/a1': () => json(detail()),
      'POST /api/sis/admissions/a1/accept': () => json(detail({ status: 'accepted', version: 4, confirm_by: '2027-01-07' })),
    });
    renderAt('/admissions/a1', shell);
    await user.click(await screen.findByRole('button', { name: 'قبول' }));
    await user.click(within(await screen.findByRole('dialog')).getByRole('button', { name: 'قبول' }));
    expect(await screen.findByRole('link', { name: 'تسجيله طالبًا' })).toHaveAttribute('href', '/admissions/a1/register');
    expect(screen.queryByRole('button', { name: 'إلى الانتظار' })).not.toBeInTheDocument();
    expect(JSON.parse(calls.find((c) => c.key.endsWith('/accept'))!.body)).toMatchObject({ version: 3 });
  });

  it('does not accept into a full grade, or before the meeting a grade asks for', async () => {
    let body = detail({ pool: { ...pool, taken: 50, free: 0 } });
    mockApi({ 'GET /api/core/auth/me': () => json(me(all)), 'GET /api/sis/admissions/a1': () => json(body) });
    const first = renderAt('/admissions/a1', shell);
    expect(await screen.findByRole('button', { name: 'قبول' })).toBeDisabled();
    first.unmount();
    body = detail({ pool: { ...pool, needs_meeting: true } });
    renderAt('/admissions/a1', shell);
    expect(await screen.findByRole('button', { name: 'قبول' })).toBeDisabled();
  });

  it('shows no decision to who only reads', async () => {
    mockApi({ 'GET /api/core/auth/me': () => json(me(['sis.admissions.read'])), 'GET /api/sis/admissions/a1': () => json(detail()) });
    renderAt('/admissions/a1', shell);
    await screen.findByRole('heading', { name: 'ليان تركي سعد المطيري' });
    for (const name of ['قبول', 'اعتذار', 'طلب استكمال', 'إلى الانتظار']) expect(screen.queryByRole('button', { name })).not.toBeInTheDocument();
  });

  it('registers into the emptiest section that has room, with its first invoice', async () => {
    const user = userEvent.setup();
    const calls = mockApi({
      'GET /api/core/auth/me': () => json(me(all)),
      'GET /api/sis/admissions/a1': () => json(detail({ status: 'accepted', version: 5 })),
      'GET /api/sis/admissions/a1/registration': () => json({ problem: null, may_issue: true, fees, sections: [{ id: 's1', code: 'G1-1', capacity: 25, count: 25 }, { id: 's2', code: 'G1-2', capacity: 25, count: 20 }, { id: 's3', code: 'G1-3', capacity: 25, count: 12 }] }),
      'POST /api/sis/admissions/a1/register': () => json({ student_id: 'st1', student_number: '2026-0002', invoices: [{ id: 'i1', number: 'FEE-2026-000001', total: 7515, due_on: '2026-12-24' }], invoice_problem: null }),
    });
    renderAt('/admissions/a1/register', shell);
    expect(await screen.findByRole('radio', { name: 'G1-3' })).toBeChecked();
    expect(screen.getByRole('radio', { name: 'G1-1' })).toBeDisabled();
    await user.click(screen.getByRole('button', { name: 'تسجيل الطالب' }));
    expect(await screen.findByTestId('registered')).toHaveTextContent(/2026-0002.*FEE-2026-000001/);
    expect(JSON.parse(calls.find((c) => c.key.endsWith('/register'))!.body)).toEqual({ version: 5, section_id: 's3', plan_id: 'p1', issue_invoice: true });
  });

  it('explains that a planned year has to open first', async () => {
    mockApi({
      'GET /api/core/auth/me': () => json(me(all)),
      'GET /api/sis/admissions/a1': () => json(detail({ status: 'accepted' })),
      'GET /api/sis/admissions/a1/registration': () => json({ problem: 'year_not_open', may_issue: false, fees: null, sections: [] }),
    });
    renderAt('/admissions/a1/register', shell);
    await screen.findByRole('alert');
    expect(screen.queryByRole('button', { name: 'تسجيل الطالب' })).not.toBeInTheDocument();
  });

  it('fills the seats from the sections, and refuses mixed seats beside separate ones', async () => {
    const user = userEvent.setup();
    const seats = { grade_id: 'g1', grade: t('الأول الابتدائي'), grade_order: 1, boys: null, girls: null, mixed: null, needs_meeting: false, suggested_boys: 25, suggested_girls: 50, suggested_mixed: null };
    const setup = { campuses: [], by_campus: false, slug: 'mithal', page_base: 'http://x/apply/', intro: t(null), retention_days: 90, confirm_days: 14, years: [{ id: 'y1', code: '2026-2027', status: 'open' }], academic_year_id: 'y1', opens_on: '2026-12-01', closes_on: '2027-01-31', grades: [seats], documents: [] };
    const calls = mockApi({
      'GET /api/core/auth/me': () => json(me(all)),
      'GET /api/sis/admission-setup': () => json(setup),
      'PUT /api/sis/admission-setup': async (r) => json({ ...setup, ...((await r.json()) as object), years: setup.years, page_base: setup.page_base }),
    });
    renderAt('/admissions/setup', shell);
    await user.click(await screen.findByRole('button', { name: 'استعمال المقترح' }));
    expect(screen.getByLabelText('مقاعد بنات · الأول الابتدائي')).toHaveValue('50');
    const save = screen.getByRole('button', { name: 'حفظ' });
    await user.type(screen.getByLabelText('مقاعد مختلط · الأول الابتدائي'), '10');
    expect(save).toBeDisabled();
    await user.clear(screen.getByLabelText('مقاعد مختلط · الأول الابتدائي'));
    await user.click(save);
    await waitFor(() => expect(calls.some((c) => c.key.startsWith('PUT'))).toBe(true));
    expect(JSON.parse(calls.find((c) => c.key.startsWith('PUT'))!.body).grades[0]).toMatchObject({ boys: 25, girls: 50, mixed: null });
  });
});
