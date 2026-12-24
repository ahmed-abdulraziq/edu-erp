import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { sessions } from '../auth/session';
import { applyLocale } from '../i18n';
import { PayPage } from '../pages/public/PayPage';
import { CollectPage } from '../pages/staff/CollectPage';
import { FeeSetupPage } from '../pages/staff/FeeSetupPage';
import { RefundPage } from '../pages/staff/RefundPage';
import { RejectedDocumentPage } from '../pages/staff/RejectedDocumentPage';
import { StaffShell } from '../pages/staff/StaffShell';
import { formatDate } from '../pages/staff/ui';
import { fakeJwt, json, mockApi } from './api';
import { renderAt, Route } from './render';

const t = (ar: string, en = ar) => ({ ar, en });
const all = ['sis.fees.read', 'sis.fees.collect', 'sis.fees.issue', 'sis.fees.manage'];
const shell = (permissions = all) => ({
  'GET /api/core/auth/me': () => json({
    person_id: 'p', display_name: t('المحاسب'), locale: 'ar', is_operator: false, profile: { profile_id: 'pr', tenant_id: 't', kind: 'staff', school_name: t('مدرسة النخبة') },
    permissions, features: ['sis.fees', 'sis.students'],
  }),
  'GET /api/sis/academic/years': () => json([{ id: 'y1', code: '2026-2027', status: 'open', starts_on: '2026-08-23', ends_on: '2027-06-10', terms: [] }]),
});
const at = (path: string, route: string, element: React.ReactElement) => renderAt(path, <Route path="/" element={<StaffShell />}><Route path={route} element={element} /></Route>);
const bodies = (calls: { key: string; body: string }[], key: string) => calls.filter((c) => c.key === key).map((c) => JSON.parse(c.body) as Record<string, unknown>);

beforeEach(() => {
  applyLocale('ar');
  sessions.set('staff', { accessToken: fakeJwt({ tid: 't' }), expiresAt: Date.now() + 600_000 });
});

describe('SADAD on the pay page', () => {
  const page = (over: object = {}) => ({
    school: t('مدرسة النخبة'), number: 'FEE-2027-000812', installment_seq: 2, is_opening_balance: false, is_final: false, due_on: '2028-01-10', due_on_hijri: t('13 شعبان 1449هـ'), students: [t('ليان')], currency: 'SAR',
    total: 6900, credited: 0, paid: 0, outstanding: 6900, can_pay_online: true, can_pay_sadad: true, sadad: null, waiting: false, payments: [], ...over,
  });
  const bill = { number: '472858584297', biller_code: '901', biller_name: 'رسوم', amount: 6900, currency: 'SAR', expires_on: '2028-01-09', expires_on_hijri: t('12 شعبان 1449هـ') };

  it('issues a number, shows how to use it, and notices the payment when the guardian comes back from the bank app', async () => {
    const user = userEvent.setup();
    let paid = false;
    mockApi({ 'GET /api/sis/pay/tok': () => json(paid ? page({ outstanding: 0, paid: 6900, can_pay_sadad: false }) : page()), 'POST /api/sis/pay/tok/sadad': () => json(bill) });
    renderAt('/pay/tok', <Route path="/pay/:token" element={<PayPage />} />);
    expect(await screen.findByRole('button', { name: /ادفع .*6,900/ })).toBeInTheDocument(); // البطاقة أولًا
    await user.click(screen.getByRole('radio', { name: 'سداد' }));
    await user.click(screen.getByRole('button', { name: 'إصدار رقم سداد' }));
    expect(await screen.findByTestId('sadad-number')).toHaveTextContent('4728 5858 4297');
    expect(screen.getByText(/اختر المفوتر رسوم · 901/)).toBeInTheDocument();
    await user.click(screen.getByRole('button', { name: 'نسخ الرقم' }));
    expect(await screen.findByRole('button', { name: 'نُسخ الرقم' })).toBeInTheDocument();
    expect(await navigator.clipboard.readText()).toBe('472858584297'); // متصلًا كما يطلبه البنك
    paid = true;
    document.dispatchEvent(new Event('visibilitychange'));
    expect(await screen.findByText(/سُددت الفاتورة/)).toBeInTheDocument();
    expect(screen.queryByTestId('sadad-number')).not.toBeInTheDocument();
  });

  it('does not offer SADAD where the school has not enabled it', async () => {
    mockApi({ 'GET /api/sis/pay/tok': () => json(page({ can_pay_sadad: false })) });
    renderAt('/pay/tok', <Route path="/pay/:token" element={<PayPage />} />);
    expect(await screen.findByRole('button', { name: /ادفع/ })).toBeInTheDocument();
    expect(screen.queryByRole('radio')).not.toBeInTheDocument();
  });
});

describe('refunding', () => {
  const card = { payment_id: 'p1', receipt_number: 'RC-2027-001204', received_at: '2026-12-12T09:00:00Z', method: 'mada', till: null, amount: 6900, available: 1150, ways: ['gateway', 'bank_transfer'] };
  const cash = { payment_id: 'p2', receipt_number: 'RC-2027-000377', received_at: '2026-09-03T09:00:00Z', method: 'cash', till: 1, amount: 4000, available: 350, ways: ['cash', 'bank_transfer'] };
  const refundable = (over: object = {}) => ({ guardian_id: 'g', guardian: t('منى العمري'), currency: 'SAR', credit: 1500, till_cash: 300, payments: [card, cash], ...over });
  const item = (over: object = {}) => ({
    id: 'r', number: 'RF-2027-000007', requested_at: '2026-12-24T09:00:00Z', finished_at: '2026-12-24T09:00:01Z', guardian_id: 'g', guardian: t('منى العمري'), payment_id: 'p1', receipt_number: card.receipt_number, payment_method: 'mada',
    amount: 500, currency: 'SAR', way: 'gateway', status: 'succeeded', reason: 'انسحاب', reference: null, till: null, requested_by: null, error: null, ...over,
  });

  it('refunds part of a card payment once however often it is retried, then shows what is left', async () => {
    const user = userEvent.setup();
    let tries = 0;
    const calls = mockApi({
      ...shell(),
      'GET /api/sis/fees/accounts/g/refundable': () => json(tries > 1 ? refundable({ credit: 1000, payments: [{ ...card, available: 650, ways: ['bank_transfer'] }, cash] }) : refundable()),
      'POST /api/sis/fees/payments/p1/refunds': () => (++tries === 1 ? json({ code: 'gateway_unavailable' }, 409) : json(item(), 201)),
    });
    at('/collect/refund/g', 'collect/refund/:guardianId', <RefundPage />);
    const amount = await screen.findByLabelText('المبلغ (ر.س)');
    expect(amount).toHaveValue('1150');
    expect(screen.queryByRole('radio', { name: 'نقدًا من الخزينة' })).not.toBeInTheDocument(); // بطاقة لا تُرد نقدًا
    await user.clear(amount);
    await user.type(amount, '1500');
    await user.type(screen.getByLabelText('السبب'), 'انسحاب');
    expect(screen.getByRole('button', { name: /^رد .?1,500/ })).toBeDisabled(); // أكثر من المتاح للسند
    await user.clear(amount);
    await user.type(amount, '500');
    await user.click(screen.getByRole('button', { name: /^رد .?500/ }));
    expect(await screen.findByText(/بوابة الدفع لا تجيب/)).toBeInTheDocument();
    await user.click(screen.getByRole('button', { name: /^رد .?500/ }));
    expect(await screen.findByTestId('refund-result')).toHaveTextContent('RF-2027-000007');
    const sent = bodies(calls, 'POST /api/sis/fees/payments/p1/refunds');
    expect(sent).toHaveLength(2);
    expect(sent[0]).toMatchObject({ amount: 500, way: 'gateway', reason: 'انسحاب', reference: null });
    expect(sent[1]!.request_id).toBe(sent[0]!.request_id);
    await waitFor(() => expect(screen.getByLabelText('المبلغ (ر.س)')).toHaveValue('650'));
    expect(screen.queryByRole('radio', { name: 'إلى البطاقة نفسها' })).not.toBeInTheDocument();
  });

  it('pays cash out only up to what the till holds, and a transfer needs its number', async () => {
    const user = userEvent.setup();
    mockApi({ ...shell(), 'GET /api/sis/fees/accounts/g/refundable': () => json(refundable()) });
    at('/collect/refund/g?payment=p2', 'collect/refund/:guardianId', <RefundPage />);
    await user.type(await screen.findByLabelText('السبب'), 'زيادة');
    expect(screen.getByText(/في خزينتك الآن .?300/)).toBeInTheDocument();
    expect(screen.getByRole('button', { name: /^رد .?350/ })).toBeDisabled();
    await user.click(screen.getByRole('radio', { name: 'تحويل بنكي' }));
    expect(screen.getByRole('button', { name: /^رد .?350/ })).toBeDisabled();
    await user.type(screen.getByLabelText('رقم التحويل'), 'TR-1');
    expect(screen.getByRole('button', { name: /^رد .?350/ })).toBeEnabled();
  });

  it('warns not to repeat a refund the gateway has not confirmed', async () => {
    const user = userEvent.setup();
    mockApi({ ...shell(), 'GET /api/sis/fees/accounts/g/refundable': () => json(refundable()), 'POST /api/sis/fees/payments/p1/refunds': () => json(item({ status: 'pending', finished_at: null }), 201) });
    at('/collect/refund/g', 'collect/refund/:guardianId', <RefundPage />);
    await user.type(await screen.findByLabelText('السبب'), 'انسحاب');
    await user.click(screen.getByRole('button', { name: /^رد .?1,150/ }));
    expect(await screen.findByTestId('refund-result')).toHaveTextContent('فلا تكرره');
    expect(screen.queryByRole('button', { name: 'سند الصرف' })).not.toBeInTheDocument();
  });
});

describe('a document ZATCA rejected', () => {
  const rejection = (over: object = {}) => ({
    id: 'd', kind: 'invoice', number: 'FEE-2027-000812', invoice_id: 'd', invoice_number: 'FEE-2027-000812', guardian_id: 'g', guardian: t('منى العمري'), issued_at: '2026-12-24T06:00:00Z', total: 13800, currency: 'SAR', rejected_at: '2026-12-24T06:12:00Z',
    errors: ['BR-KSA-49: buyer id must be 10 digits'], problem: null,
    fields: [
      { field: 'citizen_id', student_id: 's', student: t('ليان'), sent: '11023', now: '1102345678', changed: true },
      { field: 'vat_number', student_id: null, student: null, sent: '310122393500003', now: '310122393500003', changed: false },
    ],
    attempts: [{ counter: 4118, uuid: 'u', status: 'rejected', signed_at: '2026-12-24T06:10:00Z', submitted_at: '2026-12-24T06:12:00Z', error: 'BR-KSA-49' }], ...over,
  });

  it('shows what changed since it was sent, and sends it again', async () => {
    const user = userEvent.setup();
    const calls = mockApi({ ...shell(), 'GET /api/sis/fees/documents/d/rejection': () => json(rejection()), 'POST /api/sis/fees/documents/d/resubmit': () => json({ status: 'pending' }) });
    at('/invoices/rejected/d', 'invoices/rejected/:documentId', <RejectedDocumentPage />);
    const row = (await screen.findByText('هوية ليان')).closest('tr')!;
    expect(within(row).getByText('11023')).toBeInTheDocument();
    expect(within(row).getByText('تغيّر')).toBeInTheDocument();
    expect(screen.getByRole('link', { name: 'ملف ليان' })).toHaveAttribute('href', '/students/s');
    await user.click(screen.getByRole('button', { name: 'إعادة الإرسال إلى الهيئة' }));
    expect(await screen.findByText(/أُعيد إرسالها/)).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'إعادة الإرسال إلى الهيئة' })).not.toBeInTheDocument();
    expect(calls.filter((c) => c.key.startsWith('POST'))).toHaveLength(1);
  });

  it('says what stops it, and what sending an unchanged document means', async () => {
    let r = rejection({ problem: 'citizen_id_missing' });
    mockApi({ ...shell(), 'GET /api/sis/fees/documents/d/rejection': () => json(r) });
    const { unmount } = at('/invoices/rejected/d', 'invoices/rejected/:documentId', <RejectedDocumentPage />);
    expect(await screen.findByText(/يحتاج هوية وطنية/)).toBeInTheDocument();
    expect(screen.getByRole('button', { name: 'إعادة الإرسال إلى الهيئة' })).toBeDisabled();
    unmount();
    r = rejection({ fields: [rejection().fields[1]] });
    at('/invoices/rejected/d', 'invoices/rejected/:documentId', <RejectedDocumentPage />);
    expect(await screen.findByText(/قد تُرفض ثانية/)).toBeInTheDocument();
  });
});

describe('the gateway statement', () => {
  const day = (over: object = {}) => ({ day: '2026-12-23', their_payments: 48, their_amount: 312450, our_payments: 47, our_amount: 305550, sadad_payments: 9, their_refunds: 2, their_refunded: 1500, our_refunds: 2, our_refunded: 1500, checked_at: '2026-12-24T02:04:00Z', matches: false, ...over });
  const run = (differences: object[]) => ({ id: 'r', local_day: '2026-12-24', trigger: 'daily', started_at: '2026-12-23T23:04:00Z', finished_at: '2026-12-23T23:04:02Z', guardians: 1, documents: 2, gateway_payments: 48, outstanding: 0, credit: 0, difference_count: differences.length, differences });

  it('records a payment only the gateway has for the guardian chosen, and the difference goes', async () => {
    const user = userEvent.setup();
    const calls = mockApi({
      ...shell(['sis.fees.read', 'sis.fees.manage']),
      'GET /api/sis/fees/tills': () => json([]),
      'GET /api/sis/fees/reconciliation': () => json({ last: run([{ kind: 'gateway_payment_unrecorded', subject: 'pay_1', expected: 6900, actual: 0, detail: 'mada', guardian_id: null, guardian: null }]), days: [day()] }),
      'GET /api/sis/fees/accounts': () => json([{ guardian_id: 'g', guardian: t('منى العمري'), students: [t('ليان')], outstanding: 6900, credit: 0 }]),
      'GET /api/sis/fees/accounts/g': () => json({ guardian_id: 'g', guardian: t('منى العمري'), students: [], currency: 'SAR', outstanding: 6900, overdue: 0, credit: 0, invoices: [], next: null, payments: [] }),
      'POST /api/sis/fees/reconciliation/gateway-payments/pay_1/record': () => json({ last: run([]), days: [day({ our_payments: 48, our_amount: 312450, matches: true })] }),
    });
    at('/collect?tab=tills', 'collect', <CollectPage />);
    expect(await screen.findByTestId('recon-their')).toHaveTextContent('312,450');
    expect(screen.getByTestId('recon-our')).toHaveTextContent('305,550');
    expect(screen.getByText('مختلف')).toBeInTheDocument();
    await user.click(screen.getByRole('button', { name: 'سجّلها pay_1' }));
    const dialog = await screen.findByRole('dialog');
    const record = within(dialog).getByRole('button', { name: 'سجّلها' });
    expect(record).toBeDisabled(); // لا يُخمَّن صاحبها
    await user.type(within(dialog).getByLabelText('بحث عن ولي أمر أو طالب'), 'منى');
    await user.click(await within(dialog).findByRole('option', { name: /منى العمري/ }));
    expect(await within(dialog).findByText('تُسجَّل لـ منى العمري')).toBeInTheDocument();
    await user.click(record);
    await waitFor(() => expect(screen.getByTestId('recon-state')).toHaveTextContent('بلا فروق'));
    expect(screen.queryByText('مختلف')).not.toBeInTheDocument();
    expect(bodies(calls, 'POST /api/sis/fees/reconciliation/gateway-payments/pay_1/record')).toEqual([{ guardian_id: 'g', invoice_id: null }]);
  });
});

describe('raising fees during the year', () => {
  it('asks for a confirmation the first time only', async () => {
    const user = userEvent.setup();
    const setup = {
      year_id: 'y1', year_code: '2026-2027', year_status: 'open', version: 3, status: 'approved', issued_invoices: 0, currency: 'SAR',
      options: { discount_cap_percent: 30, invoice_lead_days: 14, auto_issue: true, withdrawal_policy: 'cancel_unissued', reminder_days_before: 3, reminder_on_due_day: true, reminder_days_after: 7 },
      items: [{ code: 'tuition', name: t('الدراسية'), discountable: true, tax_category: 'education', billing: 'installments' }],
      grades: [{ grade_id: 'g1', stage_name: t('الابتدائية'), grade_name: t('الأول'), amounts: [{ item_code: 'tuition', amount: 12000 }] }],
      discount_types: [], plans: [{ id: 'p1', code: 'single', name: t('دفعة واحدة'), is_default: true, installments: [{ seq: 1, due_on: '2026-09-15', percent: 100, issued: false }] }],
    };
    const calls = mockApi({
      ...shell(), 'GET /api/sis/fees/years/y1/setup': () => json(setup),
      'PUT /api/sis/fees/years/y1/setup': async (r) => (((await r.clone().json()) as { confirm_raise: boolean }).confirm_raise ? json({ ...setup, version: 4 }) : json({ code: 'fees_raised_midyear' }, 409)),
    });
    at('/fees', 'fees', <FeeSetupPage />);
    const amount = await screen.findByLabelText('الأول · الابتدائية · الدراسية');
    await user.clear(amount);
    await user.type(amount, '13000');
    await user.click(screen.getByRole('button', { name: 'حفظ التعديلات' }));
    const dialog = await screen.findByRole('dialog');
    expect(within(dialog).getByText(/7\/11\/1446/)).toBeInTheDocument();
    await user.click(within(dialog).getByRole('button', { name: 'أؤكد الرفع' }));
    expect(await screen.findByText(/حُفظ واعتُمد/)).toBeInTheDocument();
    expect(bodies(calls, 'PUT /api/sis/fees/years/y1/setup').map((b) => b.confirm_raise)).toEqual([false, true]);
  });
});

test('a moment after midnight in Saudi Arabia is the new day, and a plain date is itself', () => {
  expect(formatDate('2026-12-24T21:30:00Z', 'en')).toBe('25 December 2026');
  expect(formatDate('2026-12-24T20:59:00Z', 'en')).toBe('24 December 2026');
  expect(formatDate('2026-12-24', 'en')).toBe('24 December 2026');
});
