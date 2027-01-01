import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { sessions } from '../auth/session';
import { applyLocale } from '../i18n';
import { PayPage } from '../pages/public/PayPage';
import { VerifyPage } from '../pages/public/VerifyPage';
import { HomePage } from '../pages/staff/HomePage';
import { StaffShell } from '../pages/staff/StaffShell';
import { SubscriptionPage } from '../pages/staff/subscription/SubscriptionPage';
import { fakeJwt, json, mockApi } from './api';
import { renderAt, Route } from './render';

const t = (ar: string, en = ar) => ({ ar, en });
const day = (from: number) => new Intl.DateTimeFormat('en-CA', { timeZone: 'Asia/Riyadh' }).format(new Date(Date.now() + from * 86_400_000));
const owner = ['core.billing.read', 'core.billing.manage', 'sis.academic.manage'];
const me = (subscription_state: string, permissions = owner) =>
  json({ person_id: 'p', display_name: t('هند'), locale: 'ar', is_operator: false, subscription_state, profile: { profile_id: 'pr', tenant_id: 't', kind: 'staff', school_name: t('مدارس الأفق') }, permissions, features: [] });
const view = (over: object = {}) =>
  json({
    id: 's', stage: { state: 'trial', reason: null, since: day(-6), until: day(24), hold_until: null, hold_reason: null, overdue: 0, data_kept_until: null }, plan: 'sis-complete', plan_name: t('الخطة المتكاملة'), students: 420,
    period_start: day(-6), period_end: day(24), installments: 1, contracted: false, counted_on: null, discount_percent: 0, discount_reason: null, student_usage: { used: 86, included: 100, measured_on: day(0) },
    messages: { used: 0, included: 100, measured_on: null }, next: null, card: null, online_payment: true, invoices: [], ...over,
  });
const guide = (over: object = {}) =>
  json({
    trial: true, year: '2026-2027', students: 86, student_limit: 100, subscribed_at: null, is_closed: false, documents: { invoices: 14, payments: 9, documents: 2, messages: 3 },
    steps: [
      { code: 'structure', done: true, count: 3, total: 12 }, { code: 'students', done: true, count: 86, total: 100 }, { code: 'fees', done: true, count: 12, total: 3 }, { code: 'einvoice', done: false }, { code: 'invoice', done: false },
      { code: 'payment', done: false }, { code: 'staff', done: false, count: 1 },
    ],
    ...over,
  });
const quote = (net: number, installments = 1) => ({
  list: net, discount_percent: 0, discount: 0, discount_reason: null, setup: 0, net, tax: net * 0.15, total: net * 1.15,
  invoices: Array.from({ length: installments }, (_, i) => ({ kind: 'installment', due_on: day(i * 180), net: net / installments, tax: (net * 0.15) / installments, total: (net * 1.15) / installments })),
});
const offers = (request: Request) => {
  const n = Number(new URL(request.url).searchParams.get('installments'));
  return json([{ plan: 'sis-essentials', name: t('الأساسية'), quote: quote(12600, n) }, { plan: 'sis-complete', name: t('المتكاملة'), quote: quote(18900, n) }]);
};
const page = (over: object = {}) => ({ obstacle: null, terms_version: 'v1', enrolled: 86, expected: 420, details: null, registration: '4030000001', school_name: 'مدارس الأفق', order: null, ...over });
const placed = { id: 'o', number: 'ORD-000001', plan: 'sis-complete', plan_name: t('المتكاملة'), students: 420, term_years: 1, installments: 1, amount: 21735, placed_on: day(0), valid_until: day(28), sadad: { number: '900012345678', biller_code: '903', biller_name: 'مُيسّر', expires_on: day(28) } };

const shell = (
  <Route path="/" element={<StaffShell />}>
    <Route index element={<HomePage />} />
    <Route path="subscription" element={<SubscriptionPage />} />
  </Route>
);

beforeEach(() => {
  applyLocale('ar');
  sessions.set('staff', { accessToken: fakeJwt({ tid: 't' }), expiresAt: Date.now() + 600_000 });
});

describe('a school on trial', () => {
  it('sees the days left, what is done, what is next and its own price', async () => {
    mockApi({ 'GET /api/core/auth/me': () => me('trial'), 'GET /api/core/subscription': () => view(), 'GET /api/sis/start-guide': () => guide(), 'GET /api/core/subscription/order': () => json(page()), 'GET /api/core/subscription/offers': offers });
    renderAt('/', shell);
    expect(await screen.findByText(/باقٍ 24 يومًا/)).toBeInTheDocument();
    const card = await screen.findByTestId('start-guide');
    expect(within(card).getByText(/اكتمل 3 من 7/)).toBeInTheDocument();
    expect(within(screen.getByTestId('step-students')).getByRole('link', { name: 'استورد المزيد' })).toHaveAttribute('href', '/students/import');
    expect(within(screen.getByTestId('step-einvoice')).getByRole('link', { name: 'أدخل البيانات' })).toHaveAttribute('href', '/fees?tab=einvoice');
    expect(within(screen.getByTestId('step-fees')).queryByRole('link')).toBeNull();
    expect(await screen.findByTestId('trial-price')).toHaveTextContent('18,900');
  });

  it('tells staff it is a trial without the reason or the price', async () => {
    const calls = mockApi({ 'GET /api/core/auth/me': () => me('trial', []) });
    renderAt('/', shell);
    expect(await screen.findByText('مدرسة في تجربة.')).toBeInTheDocument();
    expect(screen.queryByRole('link', { name: 'اشترك' })).toBeNull();
    expect(calls.map((c) => c.key)).not.toContain('GET /api/core/subscription');
    expect(calls.map((c) => c.key)).not.toContain('GET /api/sis/start-guide');
  });

  it('chooses a plan, sees what stays and what goes, and gets a SADAD number', async () => {
    const user = userEvent.setup();
    const calls = mockApi({
      'GET /api/core/auth/me': () => me('trial'), 'GET /api/core/subscription': () => view(), 'GET /api/sis/start-guide': () => guide(), 'GET /api/core/subscription/order': () => json(page()), 'GET /api/core/subscription/offers': offers,
      'PUT /api/core/subscription/details': () => json(page()), 'POST /api/core/subscription/order': () => json(page({ order: placed }), 201),
    });
    renderAt('/subscription', shell);
    expect(await screen.findByTestId('due')).toHaveTextContent('21,735');
    expect(await screen.findByTestId('what-happens')).toHaveTextContent('الفواتير: \u206614\u2069، الدفعات: \u20669\u2069');
    await user.click(screen.getByText('دفعتان'));
    expect(await screen.findByText(/الدفعة الثانية/)).toBeInTheDocument();
    const sadad = screen.getByRole('button', { name: 'ادفع برقم سداد' });
    expect(sadad).toBeDisabled(); // العنوان ناقص
    for (const [label, value] of [['الشارع', 'طريق الملك'], ['رقم المبنى', '1234'], ['الحي', 'العليا'], ['المدينة', 'الرياض'], ['الرمز البريدي', '12345']] as const) await user.type(screen.getByLabelText(label), value);
    await waitFor(() => expect(sadad).toBeEnabled());
    await user.click(sadad);
    expect(await screen.findByText('9000 1234 5678')).toBeInTheDocument();
    expect(JSON.parse(calls.find((c) => c.key === 'POST /api/core/subscription/order')!.body)).toEqual({ plan: 'sis-complete', students: 420, term_years: 1, installments: 2, terms_version: 'v1' });
    expect(JSON.parse(calls.find((c) => c.key === 'PUT /api/core/subscription/details')!.body)).toMatchObject({ commercial_registration: '4030000001', vat_number: null, postal_zone: '12345' });
  });

  it('subscribes after its trial has ended, and is told to call when it cannot do it alone', async () => {
    mockApi({
      'GET /api/core/auth/me': () => me('read_only'), 'GET /api/sis/start-guide': () => guide(), 'GET /api/core/subscription/order': () => json(page({ obstacle: 'not_available' })),
      'GET /api/core/subscription': () => view({ stage: { state: 'read_only', reason: 'ended', since: day(-1), until: day(59), hold_until: null, hold_reason: null, overdue: 0, data_kept_until: null } }),
    });
    const { unmount } = renderAt('/', shell);
    expect(await screen.findByText('انتهت التجربة.')).toBeInTheDocument();
    expect(screen.getByRole('link', { name: 'اشترك' })).toHaveAttribute('href', '/subscription');
    unmount();
    renderAt('/subscription', shell);
    expect(await screen.findByText(/يوقَّع مع فريقنا/)).toBeInTheDocument();
  });

  it('moves to real work after paying', async () => {
    const steps = [{ code: 'einvoice', done: false }, { code: 'gateway', done: false }, { code: 'students', done: false, count: 86, total: 420 }, { code: 'invoice', done: false }];
    const calls = mockApi({
      'GET /api/core/auth/me': () => me('active'), 'GET /api/core/subscription': () => view({ contracted: true, stage: { state: 'active', reason: null, since: day(0), until: null, hold_until: null, hold_reason: null, overdue: 0, data_kept_until: null }, period_start: day(0), period_end: '2027-12-25' }),
      'GET /api/sis/start-guide': () => guide({ trial: false, student_limit: 420, steps, subscribed_at: new Date().toISOString() }), 'POST /api/sis/start-guide/close': () => new Response(null, { status: 204 }), 'GET /api/sis/data/exports': () => json([]),
    });
    renderAt('/subscription?payment=paid', shell);
    expect(await screen.findByTestId('just-subscribed')).toHaveTextContent('24 ديسمبر 2027');
    expect(screen.queryByText('وصلت الدفعة. شكرًا لكم.')).toBeNull(); // رسالة واحدة لا اثنتان
    expect(within(screen.getByTestId('step-gateway')).getByRole('link', { name: 'اربط الحساب' })).toHaveAttribute('href', '/fees?tab=gateway');
    await userEvent.click(screen.getByRole('button', { name: 'أخفِ القائمة' }));
    await waitFor(() => expect(calls.map((c) => c.key)).toContain('POST /api/sis/start-guide/close'));
  });
});

describe('what a trial school shows others', () => {
  const invoice = { school: t('مدارس الأفق'), number: 'FEE-2026-000001', installment_seq: 1, is_opening_balance: false, is_final: false, due_on: '2026-09-15', due_on_hijri: t('هـ'), students: [t('سارة')], currency: 'SAR', total: 5375, credited: 0, paid: 0, outstanding: 5375, can_pay_online: false, waiting: false, payments: [], can_pay_sadad: false, sadad: null, trial: true };

  it('marks the pay page and pays without money', async () => {
    mockApi({ 'GET /api/sis/pay/x': () => json(invoice), 'POST /api/sis/pay/x/trial': () => json({ ...invoice, paid: 5375, outstanding: 0 }) });
    renderAt('/pay/x', <Route path="/pay/:token" element={<PayPage />} />);
    expect(await screen.findByTestId('trial-mark')).toHaveTextContent('فاتورة تجريبية');
    await userEvent.click(screen.getByRole('button', { name: 'ادفع دفعة تجريبية' }));
    expect(await screen.findByText(/^\u2066?0/)).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'ادفع دفعة تجريبية' })).toBeNull();
  });

  it('never calls a trial document genuine', async () => {
    mockApi({ 'GET /api/sis/verify/CODE': () => json({ status: 'trial', kind: 'enrollment', number: 'ENR-1', student: t('سارة'), school: t('مدارس الأفق'), grade: null, academic_year: null, issued_at: '2026-12-25T08:00:00Z', result_kind: null }) });
    renderAt('/verify/CODE', <Route path="/verify/:code" element={<VerifyPage />} />);
    expect(await screen.findByText('وثيقة تجريبية')).toBeInTheDocument();
    expect(screen.queryByText('وثيقة صحيحة وسارية')).toBeNull();
  });
});
