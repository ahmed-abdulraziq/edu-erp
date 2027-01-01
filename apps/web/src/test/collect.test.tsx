import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { vi } from 'vitest';
import { sessions } from '../auth/session';
import { applyLocale } from '../i18n';
import { PayPage } from '../pages/public/PayPage';
import { allocate } from '../pages/staff/allocation';
import { CollectPage } from '../pages/staff/CollectPage';
import { LeavePage } from '../pages/staff/LeavePage';
import { parseMoney } from '../pages/staff/money';
import { StaffShell } from '../pages/staff/StaffShell';
import { fakeJwt, json, mockApi } from './api';
import { renderAt, Route } from './render';

const t = (ar: string, en = ar) => ({ ar, en });
const shell = (permissions: string[]) => ({
  'GET /api/core/auth/me': () => json({
    person_id: 'p', display_name: t('فهد'), locale: 'ar', is_operator: false, profile: { profile_id: 'pr', tenant_id: 't', kind: 'staff', school_name: t('مدرسة النخبة') },
    permissions, features: ['sis.fees', 'sis.students'],
  }),
});
const at = (path: string, route: string, element: React.ReactElement) => renderAt(path, <Route path="/" element={<StaffShell />}><Route path={route} element={element} /></Route>);

beforeEach(() => {
  applyLocale('ar');
  sessions.set('staff', { accessToken: fakeJwt({ tid: 't' }), expiresAt: Date.now() + 600_000 });
});

describe('allocation', () => {
  const open = [{ id: 'a', number: 'A', outstanding: 100 }, { id: 'b', number: 'B', outstanding: 50.5 }];
  it('settles the oldest first, or the chosen one, and keeps the rest as credit', () => {
    expect(allocate(open, 120, null)).toEqual({ parts: [{ number: 'A', amount: 100, left: 0 }, { number: 'B', amount: 20, left: 30.5 }], credit: 0 });
    expect(allocate(open, 200, 'b')).toEqual({ parts: [{ number: 'B', amount: 50.5, left: 0 }, { number: 'A', amount: 100, left: 0 }], credit: 49.5 });
    expect(allocate([], 10, null)).toEqual({ parts: [], credit: 10 });
  });
  it('reads amounts as cashiers type them', () => {
    expect([parseMoney('8,040'), parseMoney('٨٠٤٠٫٥'), parseMoney('1.234'), parseMoney('-5'), parseMoney('')]).toEqual([8040, 8040.5, null, null, null]);
  });
});

const till = (over: object = {}) => ({
  id: 'x', number: 1, cashier_id: 'pr', cashier: t('فهد'), opened_at: '2026-12-23T04:10:00Z', opening_float: 200,
  methods: [{ method: 'cash', receipts: 0, amount: 0 }, { method: 'mada', receipts: 0, amount: 0 }, { method: 'bank_transfer', receipts: 0, amount: 0 }],
  total: 0, receipts: 0, first_receipt: null, last_receipt: null, refunds: 0, refunded_cash: 0, expected_cash: 200, closed_at: null, counted_cash: null, difference: null, close_note: null, ...over,
});
const payment = {
  id: 'pay', receipt_number: 'RC-2027-000874', received_at: '2026-12-23T06:12:00Z', guardian_id: 'g', guardian: t('عبدالله القحطاني'), amount: 9000, currency: 'SAR', method: 'mada', till: 1, recorded_by: t('فهد'), reference: null,
  allocations: [], refunded: 0, unallocated: 960,
};
const account = (over: object = {}) => ({
  guardian_id: 'g', guardian: t('عبدالله القحطاني'), students: [{ student_id: 's', name: t('سارة'), number: '26-1', status: 'enrolled' }], currency: 'SAR', outstanding: 8040, overdue: 0, credit: 0,
  invoices: [{ id: 'i1', number: 'FEE-2027-000418', installment_seq: 1, is_opening_balance: false, due_on: '2099-09-15', students: 1, total: 20040, credited: 0, paid: 12000, outstanding: 8040 }],
  next: { seq: 2, percent: 30, due_on: '2100-01-17', issues_on: '2100-01-03' }, payments: [], ...over,
});

describe('collection', () => {
  it('opens the till, records a payment from the search, and closes with an explained difference', async () => {
    const user = userEvent.setup();
    let open: object | null = null;
    let paid = false;
    const calls = mockApi({
      ...shell(['sis.fees.read', 'sis.fees.collect']),
      'GET /api/sis/fees/till': () => json({ open }),
      'POST /api/sis/fees/till': () => json((open = till()), 201),
      'GET /api/sis/fees/accounts': () => json([{ guardian_id: 'g', guardian: t('عبدالله القحطاني'), students: [t('سارة')], outstanding: 8040, credit: 0 }]),
      'GET /api/sis/fees/accounts/g': () => json(paid ? account({ outstanding: 0, credit: 960, invoices: [], payments: [payment] }) : account()),
      'POST /api/sis/fees/payments': () => {
        paid = true;
        open = till({ total: 9000, receipts: 1, first_receipt: payment.receipt_number, last_receipt: payment.receipt_number });
        return json(payment, 201);
      },
      'POST /api/sis/fees/till/close': () => json(till()),
    });
    at('/collect', 'collect', <CollectPage />);
    await user.type(await screen.findByLabelText('بحث عن ولي أمر أو طالب'), 'القحطاني');
    await user.click(await screen.findByRole('option', { name: /عبدالله القحطاني/ }));
    const save = await screen.findByRole('button', { name: 'تسجيل الدفعة وإصدار الإيصال' });
    expect(save).toBeDisabled(); // الخزينة مغلقة
    await user.click(screen.getByRole('button', { name: 'فتح الخزينة' }));
    await waitFor(() => expect(screen.getByRole('button', { name: 'تسجيل الدفعة وإصدار الإيصال' })).toBeEnabled());

    const amount = screen.getByLabelText('المبلغ (ر.س)');
    expect(amount).toHaveValue('8040');
    await user.clear(amount);
    await user.type(amount, '9000');
    expect(within(screen.getByTestId('allocation')).getByText(/فيسددها كاملة/)).toBeInTheDocument();
    expect(within(screen.getByTestId('allocation')).getByText(/960.* رصيدًا دائنًا/)).toBeInTheDocument();
    await user.click(screen.getByRole('button', { name: 'تحويل بنكي' }));
    expect(screen.getByRole('button', { name: 'تسجيل الدفعة وإصدار الإيصال' })).toBeDisabled(); // بلا رقم تحويل
    await user.click(screen.getByRole('button', { name: 'شبكة مدى' }));
    await user.click(screen.getByRole('button', { name: 'تسجيل الدفعة وإصدار الإيصال' }));

    expect(await screen.findByTestId('receipt-number')).toHaveTextContent('RC-2027-000874');
    const body = JSON.parse(calls.find((c) => c.key === 'POST /api/sis/fees/payments')!.body) as { request_id: string };
    expect(body).toMatchObject({ guardian_id: 'g', amount: 9000, method: 'mada', invoice_id: null, reference: null });
    expect(body.request_id).toMatch(/^[0-9a-f-]{36}$/);

    await user.click(await screen.findByRole('button', { name: 'إقفال اليومية ومطابقة النقد' }));
    const dialog = await screen.findByRole('dialog');
    await user.type(within(dialog).getByLabelText('النقد المعدود (ر.س)'), '150');
    expect(within(dialog).getByText(/نقص/)).toBeInTheDocument();
    const close = within(dialog).getByRole('button', { name: 'إقفال الخزينة' });
    expect(close).toBeDisabled();
    await user.type(within(dialog).getByLabelText('سبب الفرق'), 'فكة لم تُرد');
    await user.click(close);
    await waitFor(() => expect(calls.some((c) => c.key === 'POST /api/sis/fees/till/close')).toBe(true));
    expect(JSON.parse(calls.find((c) => c.key === 'POST /api/sis/fees/till/close')!.body)).toEqual({ counted_cash: 150, note: 'فكة لم تُرد' });
  });

  it('shows the differences the reconciliation found, with no way to correct them by hand', async () => {
    mockApi({
      ...shell(['sis.fees.read']),
      'GET /api/sis/fees/tills': () => json([]),
      'GET /api/sis/fees/reconciliation': () => json({ last: {
        id: 'r', local_day: '2026-12-23', trigger: 'daily', started_at: '2026-12-22T23:00:00Z', finished_at: '2026-12-22T23:00:02Z', guardians: 1, documents: 2, gateway_payments: 1, outstanding: 0, credit: 0, difference_count: 1,
        differences: [{ kind: 'guardian_balance', subject: 'عبدالله', expected: 100, actual: 90, detail: null, guardian_id: null, guardian: null }],
      }, days: [] }),
    });
    at('/collect?tab=tills', 'collect', <CollectPage />);
    expect(await screen.findByTestId('recon-state')).toHaveTextContent('فروق: 1');
    expect(screen.getByText('رصيد ولي أمر لا يطابق مستنداته')).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'طابق الآن' })).not.toBeInTheDocument();
    expect(screen.queryByRole('tab', { name: 'تسجيل دفعة' })).not.toBeInTheDocument();
  });
});

describe('leaving with fees', () => {
  it('previews the prorated credit note before confirming, and lets finance make an exception', async () => {
    const user = userEvent.setup();
    const profile = {
      id: 's1', student_number: '26-1', legal_name: t('عمر'), birth_date: '2016-03-14', gender: 'male', nationality: 'SA', id_type: 'national_id', id_number: '1', address: null, status: 'enrolled', version: 1, guardians: [], siblings: [], history: [],
      enrollment: { id: 'e', year_code: '2026-2027', enrolled_on: '2026-08-23', ended_on: null, grade: { id: 'g', code: 'G5', order: 5, name: t('الخامس') }, section_id: null, section_code: null, campus_unit_id: null },
    };
    const preview = (policy: string) => ({
      policy, school_policy: 'cancel_unissued', months: 1, total_months: 10, counted_until: '2026-09-22', canceled: [{ seq: 2, percent: 30, due_on: '2027-01-17' }], final_invoice: null, enrolled_siblings: 0,
      items: [{ item: t('الدراسية'), yearly: 16000, billed: 6400, due: 1600, credit: policy === 'prorate_credit' ? 4800 : 0, invoice: 0 }],
      credits: policy === 'prorate_credit' ? [{ invoice_id: 'i', invoice_number: 'FEE-2026-000007', subtotal: 4800, tax: 0, total: 4800 }] : [],
      account: { guardian_id: 'g', guardian: t('خالد'), paid: 6400, outstanding_before: 0, outstanding_after: 0, credit_before: 0, credit_after: policy === 'prorate_credit' ? 4800 : 0 },
    });
    const calls = mockApi({
      ...shell(['sis.student.read', 'sis.student.write', 'sis.fees.read', 'sis.fees.issue']),
      'GET /api/sis/students/s1': () => json(profile),
      'GET /api/sis/students/s1/leaving-fees': (r) => json(preview(new URL(r.url).searchParams.get('policy') ?? 'cancel_unissued')),
      'POST /api/sis/students/s1/withdrawal': () => json({ ...profile, status: 'withdrawn' }),
    });
    at('/students/s1/leave?kind=withdraw', 'students/:studentId/leave', <LeavePage />);
    expect(await screen.findByRole('button', { name: 'تأكيد الانسحاب' })).toBeDisabled();
    await user.click(await screen.findByRole('radio', { name: /التناسب بالشهر/ }));
    const confirm = await screen.findByRole('button', { name: 'تأكيد الانسحاب وإصدار الإشعار' });
    expect(screen.getByText(/× 1\/10/)).toBeInTheDocument();
    await user.click(screen.getByRole('combobox', { name: 'السبب' }));
    await user.click(await screen.findByText('انتقال السكن', { selector: '[role=option] *' }));
    await user.click(confirm);
    expect(await screen.findByText(/وصدر الإشعار الدائن.*لا إخوة مسجّلين/)).toBeInTheDocument();
    expect(screen.getByText('صدر')).toBeInTheDocument();
    expect(JSON.parse(calls.find((c) => c.key.startsWith('POST'))!.body)).toMatchObject({ fee_policy: 'prorate_credit', reason_code: 'relocation' });
  });

  it('shows the final invoice when more months were attended than invoiced, and stops when it cannot be issued', async () => {
    const user = userEvent.setup();
    const profile = {
      id: 's1', student_number: '26-1', legal_name: t('عمر'), birth_date: '2016-03-14', gender: 'male', nationality: 'SA', id_type: 'national_id', id_number: '1', address: null, status: 'enrolled', version: 1, guardians: [], siblings: [], history: [],
      enrollment: { id: 'e', year_code: '2026-2027', enrolled_on: '2026-08-23', ended_on: null, grade: { id: 'g', code: 'G5', order: 5, name: t('الخامس') }, section_id: null, section_code: null, campus_unit_id: null },
    };
    const preview = (problem: string | null) => ({
      policy: 'prorate_credit', school_policy: 'prorate_credit', months: 6, total_months: 10, counted_until: '2027-02-10', canceled: [{ seq: 2, percent: 30, due_on: '2027-03-17' }], enrolled_siblings: 0,
      items: [{ item: t('الدراسية'), yearly: 16000, billed: 6400, due: 9600, credit: 0, invoice: 3200 }],
      credits: [], final_invoice: { due_on: '2027-02-10', subtotal: 3200, tax: 0, total: 3200, problem }, account: null,
    });
    let problem: string | null = 'no_payer';
    mockApi({
      ...shell(['sis.student.read', 'sis.student.write', 'sis.fees.read', 'sis.fees.issue']),
      'GET /api/sis/students/s1': () => json(profile),
      'GET /api/sis/students/s1/leaving-fees': () => json(preview(problem)),
      'POST /api/sis/students/s1/withdrawal': () => json({ ...profile, status: 'withdrawn' }),
    });
    const first = at('/students/s1/leave?kind=withdraw', 'students/:studentId/leave', <LeavePage />);
    expect(await screen.findByText(/لا مسؤول مالي للطالب/)).toBeInTheDocument();
    await user.click(screen.getByRole('combobox', { name: 'السبب' }));
    await user.click(await screen.findByText('انتقال السكن', { selector: '[role=option] *' }));
    expect(screen.getByRole('button', { name: 'تأكيد الانسحاب وإصدار المستندات' })).toBeDisabled();
    first.unmount();

    problem = null;
    at('/students/s1/leave?kind=withdraw', 'students/:studentId/leave', <LeavePage />);
    await user.click(await screen.findByRole('combobox', { name: 'السبب' }));
    await user.click(await screen.findByText('انتقال السكن', { selector: '[role=option] *' }));
    await user.click(await screen.findByRole('button', { name: 'تأكيد الانسحاب وإصدار المستندات' }));
    expect(await screen.findByText(/وصدرت الفاتورة الختامية/)).toBeInTheDocument();
  });
});

describe('pay page', () => {
  const page = (over: object = {}) => ({
    school: t('مدرسة النخبة'), number: 'FEE-2027-000418', installment_seq: 1, is_opening_balance: false, due_on: '2027-09-15', due_on_hijri: t('14 ربيع الآخر 1449هـ'), students: [t('سارة'), t('ريم')], currency: 'SAR',
    total: 20040, credited: 0, paid: 12000, outstanding: 8040, can_pay_online: true, waiting: false, payments: [{ receipt_number: 'RC-2027-000800', received_at: '2027-09-03T06:00:00Z', amount: 12000, method: 'mada' }], ...over,
  });
  const show = (path: string) => renderAt(path, <Route path="/pay/:token" element={<PayPage />} />);
  beforeEach(() => sessions.clear('staff'));

  it('sends the guardian to the gateway without signing in', async () => {
    const user = userEvent.setup();
    const assign = vi.fn();
    vi.stubGlobal('location', { ...window.location, origin: window.location.origin, assign });
    const calls = mockApi({ 'GET /api/sis/pay/tok': () => json(page()), 'POST /api/sis/pay/tok/checkout': () => json({ url: 'https://gateway.test/i/1' }) });
    show('/pay/tok');
    await user.click(await screen.findByRole('button', { name: /ادفع .*8,040/ }));
    await waitFor(() => expect(assign).toHaveBeenCalledWith('https://gateway.test/i/1'));
    expect(calls.every((c) => !c.headers.has('Authorization'))).toBe(true);
    vi.unstubAllGlobals();
  });

  it('asks again after coming back until the payment is recorded', async () => {
    let asked = 0;
    mockApi({ 'POST /api/sis/pay/tok/refresh': () => json(++asked < 2 ? page({ waiting: true }) : page({ outstanding: 0, paid: 20040 })) });
    show('/pay/tok?back=1');
    expect(await screen.findByText(/نتأكد من الدفع/)).toBeInTheDocument();
    expect(await screen.findByText(/سُددت الفاتورة/, {}, { timeout: 4500 })).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: /ادفع/ })).not.toBeInTheDocument();
  });

  it('explains a wrong link', async () => {
    mockApi({ 'GET /api/sis/pay/bad': () => json({ code: 'link_unknown' }, 404) });
    show('/pay/bad');
    expect(await screen.findByText(/الرابط غير صحيح/)).toBeInTheDocument();
  });
});
