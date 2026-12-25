import { screen, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { sessions } from '../auth/session';
import { applyLocale } from '../i18n';
import { DeletionPage } from '../pages/ops/billing/DeletionPage';
import { SchoolPage } from '../pages/ops/billing/SchoolPage';
import { StaffShell } from '../pages/staff/StaffShell';
import { SubscriptionPage } from '../pages/staff/subscription/SubscriptionPage';
import { fakeJwt, json, mockApi } from './api';
import { renderAt, Route } from './render';

const t = (ar: string, en = ar) => ({ ar, en });
const owner = ['core.billing.read', 'core.billing.manage'];
const me = (subscription_state: string, permissions: string[]) => ({
  person_id: 'p', display_name: t('المديرة'), locale: 'ar', is_operator: false, subscription_state,
  profile: { profile_id: 'pr', tenant_id: 't', kind: 'staff', school_name: t('مدرسة المثال') }, permissions, features: ['sis.students'],
});
const bill = (over: object = {}) => ({
  id: 'b1', number: 'SUB-2026-000001', reason: 'installment', issued_on: '2026-08-20', due_on: '2026-08-23', period_start: '2026-08-23', period_end: '2027-08-23',
  net: 12000, tax: 1800, total: 13800, paid: 0, credited: 0, outstanding: 13800, refundable: 0, status: 'open', clearance: 'cleared', clearance_problem: null, lines: [], credit_notes: [], payments: [],
  sadad: { number: '900012345678', biller_code: '903', biller_name: 'مُيسّر', expires_on: '2027-01-20' }, ...over,
});
const view = (state: string, over: object = {}, reason = 'unpaid') => ({
  id: 's', stage: { state, reason, since: '2026-09-22', until: '2026-10-22', hold_until: null, hold_reason: null, overdue: 13800, data_kept_until: null },
  plan: 'sis-essentials', plan_name: t('الأساسية'), students: 400, period_start: '2026-08-23', period_end: '2027-08-23', installments: 1, contracted: true, counted_on: null,
  discount_percent: 0, discount_reason: null, student_usage: { used: 380, included: 400, measured_on: '2026-10-01' }, messages: { used: 12, included: 4000, measured_on: null },
  next: { renews: true, on: '2027-08-23', plan: 'sis-essentials', plan_name: t('الأساسية'), students: 400, net: 12000, discount_percent: 0, invoiced: false },
  card: null, online_payment: true, invoices: [bill()], ...over,
});

const shell = (
  <Route path="/" element={<StaffShell />}>
    <Route index element={<p>الرئيسية هنا</p>} />
    <Route path="subscription" element={<SubscriptionPage />} />
  </Route>
);

beforeEach(() => {
  applyLocale('ar');
  sessions.set('staff', { accessToken: fakeJwt({ tid: 't' }), expiresAt: Date.now() + 600_000 });
  sessions.set('ops', { accessToken: fakeJwt({}), expiresAt: Date.now() + 600_000 });
});

describe('the subscription, as a school sees it', () => {
  it('tells the owner what is late and offers card or SADAD', async () => {
    const user = userEvent.setup();
    mockApi({ 'GET /api/core/auth/me': () => json(me('grace', owner)), 'GET /api/core/subscription': () => json(view('grace')), 'GET /api/sis/data/exports': () => json([]) });
    renderAt('/subscription', shell);
    expect(await screen.findByText(/كل شيء يعمل كالمعتاد/)).toBeInTheDocument();
    expect(within(screen.getByTestId('bills')).getByText('متأخرة')).toBeInTheDocument();
    await user.click(screen.getByRole('button', { name: /ادفع .*13,800/ }));
    const dialog = await screen.findByRole('dialog');
    expect(within(dialog).getByText('9000 1234 5678')).toBeInTheDocument();
    expect(within(dialog).getByRole('button', { name: 'ادفع بالبطاقة' })).toBeEnabled();
  });

  it('shows the reason for a late payment to owners only', async () => {
    mockApi({ 'GET /api/core/auth/me': () => json(me('grace', ['sis.student.read'])) });
    renderAt('/', shell);
    expect(await screen.findByText('الرئيسية هنا')).toBeInTheDocument();
    expect(screen.queryByTestId('stage-banner')).toBeNull();
    expect(screen.queryByText('الاشتراك')).toBeNull();
  });

  it('tells every member of staff that nothing is saved in read-only, without the reason', async () => {
    mockApi({ 'GET /api/core/auth/me': () => json(me('read_only', ['sis.student.read'])) });
    renderAt('/', shell);
    const banner = await screen.findByTestId('stage-banner');
    expect(banner).toHaveTextContent('للعرض فقط');
    expect(banner).not.toHaveTextContent('يُدفع');
  });

  it('opens nothing but payment and export when suspended', async () => {
    mockApi({
      'GET /api/core/auth/me': () => json(me('suspended', owner)), 'GET /api/core/subscription': () => json(view('suspended')),
      'GET /api/sis/data/exports': () => json([{ id: 'e', status: 'done', requested_at: '2026-12-20T06:00:00Z', finished_at: '2026-12-20T06:01:00Z', expires_at: '2026-12-27T06:01:00Z', rows: 10, files: 2, parts: [{ part: 1, name: 'x.zip', size: 2_097_152 }] }]),
    });
    renderAt('/', shell);
    expect(await screen.findByRole('heading', { name: /اشتراك مدرسة المثال موقوف/ })).toBeInTheDocument();
    expect(await screen.findByRole('button', { name: 'تنزيل' })).toBeInTheDocument();
    expect(screen.getByRole('button', { name: 'ادفع بالبطاقة' })).toBeInTheDocument();
    expect(screen.queryByText('الرئيسية هنا')).toBeNull();
  });

  it('gives a teacher of a suspended school no reason', async () => {
    mockApi({ 'GET /api/core/auth/me': () => json(me('suspended', ['sis.student.read'])) });
    renderAt('/', shell);
    expect(await screen.findByText('النظام غير متاح الآن')).toBeInTheDocument();
    expect(document.body).not.toHaveTextContent(/الدفع|موقوف|اشتراك/);
  });
});

describe('the subscription, as our team sees it', () => {
  const school = (over: object = {}) => ({
    school: t('مدرسة المثال'), short_code: 'mithal', contract: null, history: [], billing: null,
    subscription: view('trial', { contracted: false, invoices: [], next: null, student_usage: { used: 600, included: 100, measured_on: null } }, 'manual_trial'), ...over,
  });

  it('prices the contract while it is written, and signs only with billing details', async () => {
    const quote = { list: 26300, discount_percent: 0, discount: 0, discount_reason: null, setup: 0, net: 26300, tax: 3945, total: 30245, invoices: [{ kind: 'installment', due_on: '2026-12-25', net: 26300, tax: 3945, total: 30245 }] };
    const calls = mockApi({ 'GET /api/core/ops/schools/t1/subscription': () => json(school()), 'POST /api/core/ops/schools/t1/contract/quote': () => json(quote) });
    renderAt('/ops/schools/t1', <Route path="/ops/schools/:tenantId" element={<SchoolPage />} />);
    expect(await screen.findByTestId('quote')).toHaveTextContent('30,245');
    expect(JSON.parse(calls.find((c) => c.key.endsWith('/quote'))!.body)).toMatchObject({ students: 600, discount_kind: null, installments: 1 });
    expect(screen.getByRole('button', { name: /توقيع العقد/ })).toBeDisabled();
    expect(screen.getByLabelText('الاسم المسجل')).toBeInTheDocument();
  });

  it('records a transfer against an invoice', async () => {
    const user = userEvent.setup();
    const open = school({ subscription: view('grace') });
    const calls = mockApi({ 'GET /api/core/ops/schools/t1/subscription': () => json(open), 'POST /api/core/ops/schools/t1/invoices/b1/transfer': () => json(school({ subscription: view('active', { invoices: [bill({ paid: 13800, outstanding: 0, status: 'paid' })] }) })) });
    renderAt('/ops/schools/t1', <Route path="/ops/schools/:tenantId" element={<SchoolPage />} />);
    await user.click(await screen.findByRole('button', { name: 'سجّل تحويلًا' }));
    const dialog = await screen.findByRole('dialog');
    await user.type(within(dialog).getByLabelText('مرجع التحويل'), 'TRX-9');
    await user.click(within(dialog).getByRole('button', { name: 'سجّل التحويل' }));
    expect(await within(screen.getByTestId('bills')).findByText('مدفوعة')).toBeInTheDocument();
    expect(JSON.parse(calls.find((c) => c.key.endsWith('/transfer'))!.body)).toMatchObject({ amount: 13800, reference: 'TRX-9', note: null });
  });
});

describe('deleting a school', () => {
  const page = <Route path="/ops/schools/:tenantId/deletion" element={<DeletionPage />} />;
  const request = (mine: boolean) => ({
    status: 'requested', mine, requested: { by: t('سالم'), at: '2026-12-24T06:00:00Z' }, approved: null, retention_ended_on: '2026-12-20', students: 0, people: 0, files: 0, rows: 0,
    archived_documents: null, archive_until: null, certificate_number: null, completed_at: null,
  });
  const base = { school: t('مدرسة المثال'), short_code: 'mithal', blocked: null, retention_ends_on: '2026-12-20', request: null };
  const show = (over: object) => {
    mockApi({ 'GET /api/core/ops/schools/t1/deletion': () => json({ ...base, ...over }) });
    renderAt('/ops/schools/t1/deletion', page);
  };

  it('keeps the red button shut until the school code is typed', async () => {
    const user = userEvent.setup();
    show({});
    const button = await screen.findByRole('button', { name: 'اطلب حذف البيانات' });
    expect(button).toBeDisabled();
    await user.type(screen.getByLabelText(/اكتب رمز المدرسة/), 'mitha');
    expect(button).toBeDisabled();
    await user.type(screen.getByLabelText(/اكتب رمز المدرسة/), 'l');
    expect(button).toBeEnabled();
  });

  it('gives whoever asked no way to approve', async () => {
    show({ request: request(true) });
    expect(await screen.findByText('تنتظر زميلًا آخر')).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: /نهائيًا/ })).toBeNull();
    expect(screen.getByRole('button', { name: 'اسحب الطلب' })).toBeInTheDocument();
  });

  it('says why nothing can be deleted yet', async () => {
    show({ blocked: 'retention', retention_ends_on: '2027-05-01' });
    expect(await screen.findByText(/لا حذف قبل/)).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'اطلب حذف البيانات' })).toBeNull();
  });
});
