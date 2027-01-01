import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { sessions } from '../auth/session';
import { applyLocale } from '../i18n';
import { FeeSetupPage } from '../pages/staff/FeeSetupPage';
import { InvoicePage } from '../pages/staff/InvoicePage';
import { InvoicesPage } from '../pages/staff/InvoicesPage';
import { StaffShell } from '../pages/staff/StaffShell';
import { StudentFeesTab } from '../pages/staff/StudentFeesTab';
import { fakeJwt, json, mockApi } from './api';
import { renderAt, Route } from './render';

const t = (ar: string, en = ar) => ({ ar, en });
const me = (permissions: string[]) => ({
  person_id: 'p', display_name: t('المحاسب'), locale: 'ar', is_operator: false,
  profile: { profile_id: 'pr', tenant_id: 't', kind: 'staff', school_name: t('مدرسة النخبة') }, permissions, features: ['sis.fees'],
});
const all = ['sis.fees.read', 'sis.fees.manage', 'sis.fees.issue'];
const shell = (permissions = all) => ({
  'GET /api/core/auth/me': () => json(me(permissions)),
  'GET /api/sis/academic/years': () => json([{ id: 'y1', code: '2026-2027', status: 'open', starts_on: '2026-08-23', ends_on: '2027-06-10', terms: [] }]),
});
const at = (path: string, route: string, element: React.ReactElement) => renderAt(path, <Route path="/" element={<StaffShell />}><Route path={route} element={element} /></Route>);

beforeEach(() => {
  applyLocale('ar');
  sessions.set('staff', { accessToken: fakeJwt({ tid: 't' }), expiresAt: Date.now() + 600_000 });
});

const amounts = (tuition: number) => [{ item_code: 'tuition', amount: tuition }, { item_code: 'books', amount: 500 }];
const setup = (over: object = {}) => ({
  year_id: 'y1', year_code: '2026-2027', year_status: 'open', version: 3, status: 'approved', issued_invoices: 2, currency: 'SAR',
  options: { discount_cap_percent: 30, invoice_lead_days: 14, auto_issue: true, withdrawal_policy: 'cancel_unissued', reminder_days_before: 3, reminder_on_due_day: true, reminder_days_after: 7 },
  items: [
    { code: 'tuition', name: t('الدراسية'), discountable: true, tax_category: 'education', billing: 'installments' },
    { code: 'books', name: t('الكتب'), discountable: false, tax_category: 'standard', billing: 'first_installment' },
  ],
  grades: [
    { grade_id: 'g1', stage_name: t('الابتدائية'), grade_name: t('الأول'), amounts: amounts(12000) },
    { grade_id: 'g2', stage_name: t('الابتدائية'), grade_name: t('الثاني'), amounts: [] },
    { grade_id: 'g7', stage_name: t('المتوسطة'), grade_name: t('الأول المتوسط'), amounts: [] },
  ],
  discount_types: [
    { code: 'sibling_2', name: t('الإخوة: الثاني'), kind: 'sibling', calc: 'percent', value: 10, stackable: true, min_sibling_rank: 2, max_sibling_rank: 2, applies_to: ['tuition'] },
    { code: 'scholarship', name: t('منحة'), kind: 'scholarship', calc: 'percent', value: null, stackable: false, min_sibling_rank: null, max_sibling_rank: null, applies_to: null },
  ],
  plans: [
    { id: 'p1', code: 'termly', name: t('فصلية'), is_default: true, installments: [{ seq: 1, due_on: '2026-09-15', percent: 40, issued: true }, { seq: 2, due_on: '2027-01-17', percent: 60, issued: false }] },
    { id: 'p2', code: 'single', name: t('دفعة واحدة'), is_default: false, installments: [{ seq: 1, due_on: '2026-09-15', percent: 100, issued: false }] },
  ],
  ...over,
});

describe('fee setup', () => {
  it('copies a grade to its stage, edits a plan and saves the whole setup with its version', async () => {
    const user = userEvent.setup();
    const calls = mockApi({
      ...shell(),
      'GET /api/sis/fees/years/y1/setup': () => json(setup()),
      'PUT /api/sis/fees/years/y1/setup': async (r) => json(setup({ ...((await r.clone().json()) as object), version: 4 })),
    });
    at('/fees', 'fees', <FeeSetupPage />);
    expect(await screen.findByText('معتمد · صدرت عليه فواتير')).toBeInTheDocument();
    const save = screen.getByRole('button', { name: 'حفظ التعديلات' });
    expect(save).toBeDisabled();

    await user.click(screen.getByRole('button', { name: 'نسخ مبالغ الأول إلى المرحلة كلها' }));
    expect(screen.getByLabelText('الثاني · الابتدائية · الدراسية')).toHaveValue('12,000');
    expect(screen.getByLabelText('الأول المتوسط · المتوسطة · الدراسية')).toHaveValue('');

    // قسط صدر لا يُحرَّر، ومجموع لا يكمل 100 لا يُقبل
    await user.click(screen.getByRole('button', { name: 'تعديل: فصلية' }));
    const dialog = await screen.findByRole('dialog');
    expect(within(dialog).getByLabelText('استحقاق القسط 1')).toBeDisabled();
    const second = within(dialog).getAllByLabelText('النسبة')[1]!;
    await user.clear(second);
    await user.type(second, '30');
    expect(within(dialog).getByRole('button', { name: 'تم' })).toBeDisabled();
    expect(within(dialog).getByText('المجموع 70% من 100%')).toBeInTheDocument();
    await user.click(within(dialog).getByRole('button', { name: 'إضافة قسط' }));
    expect(within(dialog).getByText('المجموع 100% من 100%')).toBeInTheDocument();
    await user.type(within(dialog).getByLabelText('استحقاق القسط 3'), '2027-03-15');
    await user.click(within(dialog).getByRole('button', { name: 'تم' }));

    await user.click(save);
    expect(await screen.findByText('حُفظ واعتُمد. يسري على الفواتير التي تصدر من الآن.')).toBeInTheDocument();
    const body = JSON.parse(calls.find((c) => c.key.startsWith('PUT'))!.body) as ReturnType<typeof setup> & { approve: boolean };
    expect(body).toMatchObject({ version: 3, approve: true });
    expect(body.grades[1]).toMatchObject({ grade_id: 'g2', amounts: amounts(12000) });
    expect(body.plans[0]!.installments.map((x) => x.percent)).toEqual([40, 30, 30]);
  });

  it('shows the setup without editing to someone who only collects', async () => {
    mockApi({ ...shell(['sis.fees.read']), 'GET /api/sis/fees/years/y1/setup': () => json(setup()) });
    at('/fees', 'fees', <FeeSetupPage />);
    expect(await screen.findByText('حسب القرار')).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: /حفظ|تعديل|إضافة/ })).not.toBeInTheDocument();
  });
});

const preview = (over: object = {}) => ({
  due_on: '2027-01-17', fees_approved: true, e_invoice_problem: null, invoices: 2, students: 3, subtotal: 20000, discount: 1320, tax: 225.5, total: 18905.5, already_billed: 0, blocked_count: 1,
  blocked: [{ student_id: 's9', student_number: '26-9', name: t('نورة'), grade_name: t('الأول'), reason: 'no_payer' }],
  samples: [{ guardian_id: 'g', guardian: t('عبدالله القحطاني'), students: [{ student_id: 's1', name: t('سارة'), grade: t('الأول'), sibling_rank: 1, discounts: [], subtotal: 1, discount: 0, tax: 0, total: 1 }], subtotal: 1, discount: 0, tax: 0, total: 13005 }], ...over,
});
const overview = {
  year_id: 'y1', year_code: '2026-2027', year_status: 'open', auto_issue: true, lead_days: 14, fees_approved: true, e_invoice_problem: null, next_due_on: '2027-01-17',
  batches: [
    { due_on: '2026-09-15', issue_on: '2026-09-01', installment_seq: 1, plans: [t('فصلية')], students: 3, billed: 3 },
    { due_on: '2027-01-17', issue_on: '2027-01-03', installment_seq: 2, plans: [t('فصلية')], students: 3, billed: 0 },
  ],
  runs: [{ id: 'r1', kind: 'opening_balance', installment_seq: null, due_on: null, trigger: 'manual', issued_at: '2026-08-28T08:00:00Z', invoice_count: 41, total: 214300, reported: 0, rejected: 0 }],
};

describe('issuing invoices', () => {
  const routes = {
    ...shell(),
    'GET /api/sis/fees/years/y1/issuing': () => json(overview),
    'GET /api/sis/fees/credit-notes': () => json([]),
  };

  it('issues exactly what the preview showed, after a confirmation', async () => {
    const user = userEvent.setup();
    const calls = mockApi({
      ...routes,
      'GET /api/sis/fees/years/y1/issuing/preview': () => json(preview()),
      'POST /api/sis/fees/years/y1/issuing': () => json({ run_id: 'r2', invoices: 2, students: 3, total: 18905.5, first_number: 'FEE-2026-000003', last_number: 'FEE-2026-000004', blocked: 1 }),
    });
    at('/invoices', 'invoices', <InvoicesPage />);
    expect(await screen.findByText(/الإصدار القادم: القسط 2 · آليًا 3 يناير 2027/)).toBeInTheDocument();
    expect(within(await screen.findByRole('group', { name: 'الإجمالي المستحق' })).getByText(/18,905\.50/)).toBeInTheDocument();
    expect(screen.getByText('لا يُبلَّغ')).toBeInTheDocument();
    await user.click(screen.getByRole('button', { name: 'عرضهم' }));
    expect(await screen.findByText('لا ولي أمر مسؤول ماليًا')).toBeInTheDocument();
    await user.keyboard('{Escape}');

    await user.click(await screen.findByRole('button', { name: /إصدار الفواتير الآن/ }));
    expect(calls.some((c) => c.key.startsWith('POST'))).toBe(false);
    await user.click(await screen.findByRole('button', { name: 'نعم، أصدِرها' }));
    expect(await screen.findByText(/صدرت الفواتير: .*FEE-2026-000003/)).toBeInTheDocument();
    expect(JSON.parse(calls.find((c) => c.key.startsWith('POST'))!.body)).toEqual({ due_on: '2027-01-17', invoices: 2, total: 18905.5 });
  });

  it('does not issue while Fatoora is not ready, and shows a refused stale preview', async () => {
    const user = userEvent.setup();
    let problem: string | null = 'seller_missing';
    mockApi({
      ...routes,
      'GET /api/sis/fees/years/y1/issuing/preview': () => json(preview({ e_invoice_problem: problem })),
      'POST /api/sis/fees/years/y1/issuing': () => json({ code: 'preview_outdated' }, 409),
    });
    const view = at('/invoices', 'invoices', <InvoicesPage />);
    expect(await screen.findByText('بيانات البائع ناقصة')).toBeInTheDocument();
    expect(screen.getByRole('button', { name: /إصدار الفواتير الآن/ })).toBeDisabled();
    view.unmount();

    problem = null;
    at('/invoices', 'invoices', <InvoicesPage />);
    await user.click(await screen.findByRole('button', { name: /إصدار الفواتير الآن/ }));
    await user.click(await screen.findByRole('button', { name: 'نعم، أصدِرها' }));
    expect(await screen.findByText(/تغيّرت البيانات منذ المعاينة/)).toBeInTheDocument();
  });
});

const line = (id: string, item: string, net: number, rate: number, over: object = {}) => ({
  id, student_id: 's1', item: t(item), amount: net, discount: 0, discounts: [], tax_code: rate ? 'VAT_STANDARD' : 'VAT_EDU_CITIZEN', tax_rate: rate, tax_amount: (net * rate) / 100, total: net + (net * rate) / 100, credited_amount: 0, credited_tax: 0, ...over,
});
const invoice = {
  id: 'i1', number: 'FEE-2026-000001', year_code: '2026-2027', installment_seq: 1, is_opening_balance: false, issued_at: '2026-09-01T03:00:00Z', due_on: '2026-09-15', currency: 'SAR', guardian_id: 'g', guardian: t('عبدالله القحطاني'),
  students: [{ student_id: 's1', name: t('سارة'), number: '26-1', grade: t('الخامس') }],
  lines: [line('l1', 'الدراسية', 4800, 0), line('l2', 'الكتب', 500, 15, { credited_amount: 333.34, credited_tax: 50 })],
  subtotal: 5300, discount: 0, tax: 75, total: 5375, credited: 383.34, paid: 0, outstanding: 4991.66,
  reporting: { status: 'rejected', counter: 1, uuid: 'u', submitted_at: '2026-09-01T03:01:00Z', error: 'BR-KSA-49' }, credit_notes: [], payments: [],
};

describe('credit note', () => {
  it('credits up to what is left, and offers to invoice again only when the student is fully credited', async () => {
    const user = userEvent.setup();
    const calls = mockApi({
      ...shell(),
      'GET /api/sis/fees/invoices/i1': () => json(invoice),
      'POST /api/sis/fees/invoices/i1/credit-notes': () => json({ id: 'c', number: 'CN-2026-000002', invoice_id: 'i1', invoice_number: invoice.number, guardian: invoice.guardian, issued_at: '2026-09-02T00:00:00Z', reason_code: 'correction', note: null, subtotal: 4966.66, tax: 25, total: 4991.66, reporting: null }, 201),
    });
    at('/invoices/i1', 'invoices/:invoiceId', <InvoicePage />);
    expect(await screen.findByText('BR-KSA-49')).toBeInTheDocument();
    await user.click(screen.getByRole('button', { name: 'إصدار إشعار دائن' }));
    const dialog = await screen.findByRole('dialog');
    const books = within(dialog).getByLabelText('المبلغ المعاد · الكتب · سارة');
    const confirm = within(dialog).getByRole('button', { name: 'إصدار الإشعار' });
    const release = within(dialog).getByRole('checkbox', { name: 'إعادة فوترة القسط' });
    await user.click(within(dialog).getByRole('combobox', { name: 'السبب' }));
    await user.click(await screen.findByText('تصحيح خطأ', { selector: '[role=option] *' }));
    await user.type(books, '200');
    expect(confirm).toBeDisabled(); // بقي 166.66
    await user.clear(books);
    await user.type(books, '100');
    expect(confirm).toBeEnabled();
    expect(release).toBeDisabled();
    expect(within(within(dialog).getByRole('group', { name: 'إجمالي الإشعار' })).getByText(/115/)).toBeInTheDocument();

    await user.click(within(dialog).getByRole('button', { name: 'كل المتبقي' }));
    expect(within(within(dialog).getByRole('group', { name: 'الضريبة' })).getByText(/25/)).toBeInTheDocument(); // بقية ضريبة السطر
    await user.click(release);
    await user.click(confirm);
    expect(await screen.findByText(/صدر الإشعار الدائن/)).toBeInTheDocument();
    const body = JSON.parse(calls.find((c) => c.key.startsWith('POST'))!.body) as { request_id: string };
    expect(body).toMatchObject({ reason_code: 'correction', note: null, release: true, lines: [{ invoice_line_id: 'l1', amount: 4800 }, { invoice_line_id: 'l2', amount: 166.66 }] });
    expect(body.request_id).toMatch(/^[0-9a-f-]{36}$/);
  });
});

describe('student fees', () => {
  it('asks for the decided value of a scholarship only, and keeps an issued plan', async () => {
    const user = userEvent.setup();
    const fees = {
      student_id: 's1', year_id: 'y1', year_code: '2026-2027', grade: t('الخامس'), payer: t('عبدالله'), is_saudi: true, sibling_rank: 2, sibling_discount: t('الإخوة: الثاني'), plan_id: null, plan_locked: true,
      plans: [{ id: 'p1', name: t('فصلية'), is_default: true }], discounts: [], year_total: 11400,
      grantable: [{ code: 'merit', name: t('التفوق'), calc: 'percent', value: 5, needs_value: false }, { code: 'scholarship', name: t('منحة'), calc: 'percent', value: null, needs_value: true }],
      installments: [{ seq: 1, due_on: '2026-09-15', percent: 40, invoice_id: 'i1', invoice_number: 'FEE-2026-000001', total: 4320, lines: [{ item: t('الدراسية'), amount: 4800, discount: 480, discounts: [t('الإخوة: الثاني')], tax_rate: 0, tax: 0, net: 4320 }] }],
    };
    const calls = mockApi({
      ...shell(),
      'GET /api/sis/students/s1/fees': () => json(fees),
      'POST /api/sis/students/s1/fees/discounts': () => json({ ...fees, discounts: [{ id: 'd', type_code: 'scholarship', name: t('منحة'), calc: 'percent', value: 25, approved_at: '2026-10-01T00:00:00Z' }] }),
    });
    at('/s', 's', <StudentFeesTab studentId="s1" />);
    expect(await screen.findByRole('link', { name: 'FEE-2026-000001' })).toHaveAttribute('href', '/invoices/i1');
    expect(screen.getByRole('combobox', { name: 'خطة التقسيط' })).toBeDisabled();
    await user.click(screen.getByRole('button', { name: 'منح خصم' }));
    const dialog = await screen.findByRole('dialog');
    await user.click(within(dialog).getByRole('combobox', { name: 'النوع' }));
    await user.click(await screen.findByText('منحة', { selector: '[role=option] *' }));
    const grant = within(dialog).getByRole('button', { name: 'منح الخصم' });
    expect(grant).toBeDisabled();
    await user.type(within(dialog).getByLabelText('القيمة في القرار'), '25');
    await user.click(grant);
    await waitFor(() => expect(screen.getByRole('button', { name: 'إلغاء الخصم: منحة' })).toBeInTheDocument());
    expect(JSON.parse(calls.find((c) => c.key.startsWith('POST'))!.body)).toEqual({ type_code: 'scholarship', value: 25 });
  });
});
