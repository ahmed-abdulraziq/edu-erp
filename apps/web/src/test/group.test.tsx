import { screen, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { sessions } from '../auth/session';
import { applyLocale } from '../i18n';
import { GroupPage } from '../pages/ops/groups/GroupPage';
import { SchoolGroupPage } from '../pages/staff/group/SchoolGroupPage';
import { HomePage } from '../pages/staff/HomePage';
import { IncomingMovePage } from '../pages/staff/moves/IncomingMovePage';
import { RolesPage } from '../pages/staff/roles/RolesPage';
import { StaffMemberPage } from '../pages/staff/StaffMemberPage';
import { StaffPage } from '../pages/staff/StaffPage';
import { StaffShell } from '../pages/staff/StaffShell';
import { StudentsPage } from '../pages/staff/StudentsPage';
import { SubscriptionPage } from '../pages/staff/subscription/SubscriptionPage';
import { fakeJwt, json, mockApi } from './api';
import { renderAt, Route } from './render';

const t = (ar: string, en = ar) => ({ ar, en });
const [RIYADH, JEDDAH, DAMMAM] = ['11111111-0000-7000-8000-000000000001', '11111111-0000-7000-8000-000000000002', '11111111-0000-7000-8000-000000000003'];
const me = (kind: string, permissions: string[], over: object = {}) => ({
  person_id: 'p', display_name: t('المديرة'), locale: 'ar', is_operator: false, subscription_state: 'active', campus_permissions: [], campuses: [],
  profile: { profile_id: 'me', tenant_id: 't', kind, school_name: t(kind === 'group_staff' ? 'مجموعة المعرفة' : 'المعرفة الرياض') }, permissions, features: ['sis.students', 'sis.attendance', 'sis.fees'], ...over,
});
const groupAdmin = me('group_staff', ['core.group.read', 'sis.group.read', 'sis.group.details', 'core.group.templates', 'core.users.read', 'core.billing.read']);
const principal = ['sis.student.read', 'sis.student.write', 'core.org.manage', 'core.users.read', 'core.users.invite', 'core.roles.assign', 'core.roles.manage'];
const school = (tenant_id: string, name: string, over: object = {}) => ({ tenant_id, name: t(name), link_type: 'owned', since: '2026-09-01', detailed: true, family_index: true, features: ['sis.students', 'sis.attendance', 'sis.fees'], ...over });

const shell = (
  <Route path="/" element={<StaffShell />}>
    <Route index element={<HomePage />} />
    <Route path="students" element={<StudentsPage />} />
    <Route path="staff" element={<StaffPage />} />
    <Route path="staff/:profileId" element={<StaffMemberPage />} />
    <Route path="roles" element={<RolesPage />} />
    <Route path="group" element={<SchoolGroupPage />} />
    <Route path="student-moves" element={<p>قائمة النقل</p>} />
    <Route path="student-moves/:moveId" element={<IncomingMovePage />} />
    <Route path="subscription" element={<SubscriptionPage />} />
  </Route>
);

beforeEach(() => {
  applyLocale('ar');
  window.history.pushState({}, '', '/');
  sessions.set('staff', { accessToken: fakeJwt({ tid: 't' }), expiresAt: Date.now() + 600_000 });
  sessions.set('ops', { accessToken: fakeJwt({}), expiresAt: Date.now() + 600_000 });
});
afterEach(() => window.history.pushState({}, '', '/'));

describe('the group, from its own staff', () => {
  const students = (enrolled: number) => ({ sections: 10, capacity: 700, enrolled, male: 0, female: enrolled, saudi: enrolled, other: 0, unplaced: 0, withdrawn: 0, transferred: 0, left_this_month: 2 });
  const fees = { billed: 1000, collected: 640, not_due: 0, overdue: 360, overdue_guardians: 4 };
  const figures = (enrolled: number) => ({ students: students(enrolled), attendance: null, fees, admission: null });
  const day = (school_id: string, name: string, state: string, enrolled?: number) => ({ school_id, name: t(name), state, day: '2026-12-30', taken_at: new Date().toISOString(), figures: enrolled ? figures(enrolled) : null });

  it('shows totals, names the school left out of them, and offers no school screen', async () => {
    mockApi({
      'GET /api/core/auth/me': () => json(groupAdmin),
      'GET /api/sis/group/dashboard': () =>
        json({
          day: '2026-12-30', as_of: new Date().toISOString(), schools: [day(RIYADH, 'المعرفة الرياض', 'sending', 600), day(JEDDAH, 'المعرفة جدة', 'sending', 900), day(DAMMAM, 'المعرفة الدمام', 'trial')],
          totals: figures(1500), stages: [], installments: [{ seq: 1, first_due_on: '2026-09-15', last_due_on: '2026-09-15', billed: 1000, collected: 640, not_due: 0, overdue: 360, schools: [] }],
        }),
    });
    renderAt('/', shell);
    expect(await screen.findByTestId('group-students')).toHaveTextContent('1,500');
    expect(screen.getByTestId('group-collected')).toHaveTextContent('64%');
    expect(screen.getByText('لا تدخل في المجموع لأنها في التجربة: المعرفة الدمام')).toBeInTheDocument();
    const nav = within(screen.getByRole('navigation', { name: 'القائمة الرئيسية' }));
    expect(nav.getByRole('link', { name: 'المدارس' })).toBeInTheDocument();
    expect(nav.queryByRole('link', { name: 'الطلاب' })).not.toBeInTheDocument();
  });

  it('opens a school that agreed, for reading only, and says so in every request', async () => {
    window.history.pushState({}, '', `/in/${RIYADH}/students`);
    const calls = mockApi({
      'GET /api/core/auth/me': () => json(groupAdmin),
      'GET /api/core/group': () => json({ name: t('مجموعة المعرفة'), schools: [school(RIYADH, 'المعرفة الرياض')] }),
      'GET /api/sis/academic/structure': () => json({ year: null, enrolled: 0, capacity: 0, unplaced: 0, stages: [] }),
      'GET /api/sis/students': () => json({ items: [], total: 0, page: 1, page_size: 25, counts: { enrolled: 0, withdrawn: 0, transferred_out: 0, unplaced: 0, no_financial_guardian: 0 } }),
    });
    renderAt('/students', shell);
    expect(await screen.findByTestId('view-banner')).toHaveTextContent('تطّلع على المعرفة الرياض للقراءة فقط');
    await screen.findByRole('heading', { name: 'الطلاب' });
    expect(calls.filter((c) => c.key.includes('/api/sis/')).every((c) => c.headers.get('X-School') === RIYADH)).toBe(true);
    expect(calls.some((c) => c.key.endsWith('/student-moves'))).toBe(false);
    expect(screen.queryByRole('link', { name: /إضافة|استيراد/ })).not.toBeInTheDocument();
    expect(screen.queryByRole('button', { name: /إضافة|استيراد/ })).not.toBeInTheDocument();
    expect(within(screen.getByRole('navigation', { name: 'القائمة الرئيسية' })).queryByRole('link', { name: 'الموظفون' })).not.toBeInTheDocument();
  });

  it('does not open a school that has not agreed', async () => {
    window.history.pushState({}, '', `/in/${JEDDAH}/students`);
    mockApi({
      'GET /api/core/auth/me': () => json(groupAdmin),
      'GET /api/core/group': () => json({ name: t('مجموعة المعرفة'), schools: [school(JEDDAH, 'المعرفة جدة', { detailed: false })] }),
    });
    renderAt('/students', shell);
    expect(await screen.findByText('المدرسة لا تشارك تفاصيلها مع المجموعة الآن.')).toBeInTheDocument();
  });
});

describe('the group, from the school', () => {
  it('lets the school decide what the group sees, and shows who looked', async () => {
    const user = userEvent.setup();
    const group = { name: t('مجموعة المعرفة'), link_type: 'owned', since: '2026-09-01', details: false, family_index: false, version: 3, details_approved_at: null };
    const calls = mockApi({
      'GET /api/core/auth/me': () => json(me('customer_admin', principal)),
      'GET /api/core/school-group': () => json({ group }),
      'PUT /api/core/school-group/sharing': async (r) => json({ group: { ...group, ...((await r.json()) as object), version: 4, details_approved_at: '2026-12-30T08:00:00Z' } }),
      'GET /api/core/school-group/access': () =>
        json([
          { at: '2026-12-30T08:10:00Z', employee: t('سلطان العمري'), group: t('مجموعة المعرفة'), area: 'students', resource_id: 'st1', outcome: 'allowed' },
          { at: '2026-12-30T08:09:00Z', employee: t('سلطان العمري'), group: t('مجموعة المعرفة'), area: 'fees', resource_id: null, outcome: 'denied' },
        ]),
      'GET /api/core/roles': () => json([]),
    });
    renderAt('/group', shell);
    await user.click(await screen.findByRole('switch', { name: 'تفاصيل المدرسة' }));
    expect(await screen.findByText(/وافقت المدرسة في/)).toBeInTheDocument();
    expect(JSON.parse(calls.find((c) => c.key.startsWith('PUT'))!.body)).toEqual({ details: true, family_index: false, version: 3 });
    expect(await screen.findByRole('link', { name: 'ملف طالب' })).toHaveAttribute('href', '/students/st1');
    expect(screen.getByRole('row', { name: /الرسوم والفواتير/ })).toHaveTextContent('رُفض');
  });

  it('accepts a student from another school of the group', async () => {
    const user = userEvent.setup();
    const move = { id: 'm1', student: t('ليان'), from: { id: RIYADH, name: t('المعرفة الرياض') }, status: 'waiting', version: 2, requested_at: '2026-12-29T08:00:00Z', guardian: t('منى'), note: null, grade_code: 'g2', grade: t('الثاني الابتدائي'), first_day: null, new_student_id: null };
    const student = { legal_name: t('ليان'), birth_date: '2018-04-01', gender: 'female', nationality: 'SA', id_type: 'national_id', id_masked: '1•••••0012', guardians: [{ name: t('منى'), relationship: 'mother' }] };
    const section = (id: string, code: string, enrolled: number) => ({ id, code, capacity: 25, gender: 'girls', campus_unit_id: null, enrolled, homeroom: null });
    const calls = mockApi({
      'GET /api/core/auth/me': () => json(me('customer_admin', principal)),
      'GET /api/core/school-group': () => json({ group: null }),
      'GET /api/sis/academic/campuses': () => json([]),
      'GET /api/sis/student-moves/m1': () => json({ move, student }),
      'GET /api/sis/academic/structure': () =>
        json({
          year: { id: 'y', code: '2026-2027', starts_on: '2026-08-23', ends_on: '2027-06-24', status: 'open', terms: [] }, enrolled: 0, capacity: 0, unplaced: 0,
          stages: [{ id: 's', code: 'p', name: t('الابتدائية'), grades: [{ id: 'gr1', code: 'g1', order: 1, name: t('الأول الابتدائي'), enrolled: 0, capacity: 25, sections: [] }, { id: 'gr2', code: 'g2', order: 2, name: t('الثاني الابتدائي'), enrolled: 0, capacity: 50, sections: [section('a', 'G2-1', 25), section('b', 'G2-2', 20)] }] }],
        }),
      'POST /api/sis/student-moves/m1/accept': () => json({ student_id: 'new', student_number: '2026-0901' }),
    });
    renderAt('/student-moves/m1', shell);
    expect(await screen.findByText(/طلب النقل ولي أمره منى/)).toBeInTheDocument();
    await user.click(screen.getByRole('button', { name: 'اقبل النقل' }));
    const sent = JSON.parse(calls.find((c) => c.key.endsWith('/accept'))!.body) as Record<string, unknown>;
    expect(sent).toMatchObject({ version: 2, grade_id: 'gr2' }); // الصف المقابل لصفه مختار وحده
  });
});

describe('roles and campuses', () => {
  const permission = (code: string, name: string, over: object = {}) => ({ code, name: t(name), section: 'fees', campus_scoped: true, requires: [], grantable: true, ...over });
  const permissions = [permission('sis.fees.read', 'عرض الرسوم'), permission('sis.fees.collect', 'تسجيل الدفعات', { requires: ['sis.fees.read'] }), permission('sis.fees.manage', 'إعداد الرسوم', { campus_scoped: false }), permission('sis.results.approve', 'اعتماد الدرجات', { section: 'results', grantable: false })];
  const role = (id: string, code: string, name: string, over: object = {}) => ({ id, code, name: t(name), origin: 'school', detached: false, kinds: ['staff'], permissions: ['sis.fees.read'], campus_permissions: ['sis.fees.read'], members: 0, version: 1, assignable: true, ...over });
  const roles = [role('r1', 'accountant', 'المحاسب', { origin: 'system', permissions: ['sis.fees.read', 'sis.fees.collect'] }), role('r2', 'custom.1', 'متابعة الفرع', { permissions: ['sis.fees.read', 'core.billing.read'] })];
  const campuses = [{ id: 'girls', code: 'girls', name: t('فرع البنات') }, { id: 'boys', code: 'boys', name: t('فرع البنين') }];

  it('builds a role from a copy, keeps what each permission needs, and never offers one the person lacks', async () => {
    const user = userEvent.setup();
    const calls = mockApi({
      'GET /api/core/auth/me': () => json(me('customer_admin', principal)),
      'GET /api/core/school-group': () => json({ group: null }),
      'GET /api/core/roles': () => json(roles),
      'GET /api/core/permissions': () => json(permissions),
      'POST /api/core/roles': async (r) => json({ ...role('r3', 'custom.2', ''), ...((await r.json()) as object) }, 201),
    });
    renderAt('/roles', shell);
    expect(await screen.findByRole('checkbox', { name: 'عرض الرسوم' })).toBeDisabled(); // الدور الأساسي يُقرأ
    expect(screen.queryByRole('button', { name: 'حفظ' })).not.toBeInTheDocument();
    await user.click(screen.getByRole('button', { name: 'انسخه إلى دور جديد' }));
    expect(screen.getByRole('checkbox', { name: 'اعتماد الدرجات' })).toBeDisabled();
    await user.click(screen.getByRole('checkbox', { name: 'عرض الرسوم' })); // سحبه يسحب ما يحتاج إليه
    expect(screen.getByRole('checkbox', { name: 'تسجيل الدفعات' })).not.toBeChecked();
    await user.click(screen.getByRole('checkbox', { name: 'تسجيل الدفعات' }));
    expect(screen.getByRole('checkbox', { name: 'عرض الرسوم' })).toBeChecked();
    const name = screen.getByRole('textbox', { name: /^اسم الدور/ });
    await user.clear(name);
    await user.type(name, 'تحصيل الفرع');
    await user.click(screen.getByRole('button', { name: 'حفظ' }));
    const sent = JSON.parse(calls.find((c) => c.key === 'POST /api/core/roles')!.body) as { name: object; permissions: string[] };
    expect(sent.name).toMatchObject({ ar: 'تحصيل الفرع' });
    expect(sent.permissions.toSorted()).toEqual(['sis.fees.collect', 'sis.fees.read']);
  });

  const member = (over: object) => ({ profile_id: 'x', person_id: 'px', display_name: t('سامية الحربي'), kind: 'staff', status: 'active', email: 's@x.sa', roles: [{ role_id: 'r2', code: 'custom.1', name: t('متابعة الفرع'), campus_id: 'girls', since: '2026-10-01' }], since: '2026-10-01', self: false, ...over });
  const staffRoutes = (over: object) => ({
    'GET /api/core/auth/me': () => json(me('customer_admin', principal)),
    'GET /api/core/school-group': () => json({ group: null }),
    'GET /api/core/staff': () => json([member(over)]),
    'GET /api/core/roles': () => json(roles),
    'GET /api/core/campuses': () => json(campuses),
    'GET /api/core/permissions': () => json(permissions),
  });

  it('says where each role applies', async () => {
    mockApi(staffRoutes({}));
    renderAt('/staff/x', shell);
    expect(await screen.findByRole('row', { name: /متابعة الفرع/ })).toHaveTextContent('فرع البنات');
    expect(screen.getByText('المقصور على فرع لا يرى الفرع الآخر في أي شاشة ولا تقرير.')).toBeInTheDocument();
    expect(screen.getByText('الرسوم')).toBeInTheDocument();
    expect(screen.queryByText('الاشتراك')).not.toBeInTheDocument(); // في دوره، لكنه للمدرسة كلها فلا يصله في فرع
    expect(screen.getByRole('button', { name: 'إضافة دور' })).toBeInTheDocument();
  });

  it('does not let anyone change their own roles', async () => {
    mockApi(staffRoutes({ self: true }));
    renderAt('/staff/x', shell);
    expect(await screen.findByRole('row', { name: /متابعة الفرع/ })).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'إضافة دور' })).not.toBeInTheDocument();
    expect(screen.queryByRole('button', { name: /إنهاء العمل/ })).not.toBeInTheDocument();
  });

  it('invites someone to one campus', async () => {
    const user = userEvent.setup();
    const calls = mockApi({ ...staffRoutes({}), 'POST /api/core/staff/invitations': () => json({ person_id: 'n', profile_id: 'n', expires_at: '2027-01-06T00:00:00Z' }, 201) });
    renderAt('/staff', shell);
    await user.click(await screen.findByRole('button', { name: 'دعوة موظف' }));
    const dialog = within(await screen.findByRole('dialog'));
    await user.type(dialog.getByRole('textbox', { name: /^الاسم الرباعي بالعربية/ }), 'نورة');
    await user.type(dialog.getByRole('textbox', { name: /^البريد/ }), 'n@x.sa');
    await user.click(dialog.getByLabelText(/^الدور/));
    await user.click(await screen.findByText('متابعة الفرع', { selector: '[role=option] span' }));
    await user.click(dialog.getByLabelText(/^المكان/));
    await user.click(await screen.findByText('فرع البنات', { selector: '[role=option] span' }));
    await user.click(dialog.getByRole('button', { name: 'دعوة موظف' }));
    expect(await screen.findByText('أُرسلت الدعوة إلى n@x.sa')).toBeInTheDocument();
    expect(JSON.parse(calls.find((c) => c.key.endsWith('/staff/invitations'))!.body)).toMatchObject({ role: 'custom.1', kind: 'staff', campus_id: 'girls' });
  });
});

describe('the subscription inside a group', () => {
  const view = (state: string, over: object) => ({
    id: 's', covered_by: null, left_group: false, stage: { state, reason: 'ended', since: '2026-12-30', until: '2027-01-29', hold_until: null, hold_reason: null, overdue: 0, data_kept_until: null },
    plan: 'sis-complete', plan_name: t('المتكاملة'), students: 600, period_start: '2026-12-30', period_end: '2027-12-30', installments: 1, contracted: true, counted_on: null, discount_percent: 0, discount_reason: null,
    student_usage: { used: 590, included: 600, measured_on: '2026-12-30' }, messages: { used: 0, included: 6000, measured_on: null }, next: null, card: null, online_payment: true, schools: [], invoices: [], ...over,
  });
  const owner = ['core.billing.read', 'core.billing.manage'];
  const routes = (state: string, over: object) => ({ 'GET /api/core/auth/me': () => json(me('customer_admin', owner, { subscription_state: state })), 'GET /api/core/subscription': () => json(view(state, over)), 'GET /api/sis/data/exports': () => json([]) });

  it('shows a covered school who pays, and no amount', async () => {
    mockApi(routes('active', { covered_by: { tenant_id: 'g', name: t('مجموعة المعرفة') } }));
    renderAt('/subscription', shell);
    expect(await screen.findByText(/اشتراك المدرسة ضمن عقد مجموعة المعرفة/)).toBeInTheDocument();
    expect(screen.queryByText(/ر\.س/)).not.toBeInTheDocument();
  });

  it('does not ask a covered school to pay when its group stopped', async () => {
    mockApi(routes('read_only', { covered_by: { tenant_id: 'g', name: t('مجموعة المعرفة') } }));
    renderAt('/student-moves', shell);
    expect(await screen.findByText(/تواصلوا مع إدارة المجموعة/)).toBeInTheDocument();
    expect(screen.queryByText(/انتهت التجربة/)).not.toBeInTheDocument();
  });

  it('gives a school that left its group a date, not a trial', async () => {
    mockApi(routes('grace', { left_group: true, contracted: false }));
    renderAt('/student-moves', shell);
    expect(await screen.findByText('خرجت المدرسة من مجموعتها.')).toBeInTheDocument();
    expect(screen.getByRole('link', { name: 'اشترك' })).toHaveAttribute('href', '/subscription');
  });
});

describe('the group in our panel', () => {
  const linked = (tenant_id: string, name: string) => ({ link_id: `l-${tenant_id}`, tenant_id, short_code: 'dam', name: t(name), link_type: 'owned', valid_from: '2026-09-01', valid_to: null, detailed: false, family_index: false, document_ref: 'G-1', end_document_ref: null });
  const group = { tenant_id: 'g', short_code: 'ofuq', name: t('مجموعة المعرفة'), status: 'active', created_at: '2026-09-01T00:00:00Z', admins: [], schools: [linked(RIYADH, 'المعرفة الرياض'), linked(DAMMAM, 'المعرفة الدمام')] };
  const contract = { billing: null, subscription: null, contract: null, history: [], schools: [{ tenant_id: RIYADH, short_code: 'riy', name: t('المعرفة الرياض'), status: 'active', enrolled: 600, expected: null, own_contract_until: null }, { tenant_id: DAMMAM, short_code: 'dam', name: t('المعرفة الدمام'), status: 'active', enrolled: 500, expected: null, own_contract_until: '2027-06-30' }] };

  it('prices only the schools without their own contract, and asks for the code before one leaves', async () => {
    const user = userEvent.setup();
    const calls = mockApi({
      'GET /api/core/ops/schools': () => json([]),
      'GET /api/core/ops/groups/g': () => json(group),
      'GET /api/core/ops/groups/g/contract': () => json(contract),
      'POST /api/core/ops/groups/g/contract/quote': () => json({ quote: { list: 26300, discount_percent: 0, discount: 0, discount_reason: null, setup: 0, net: 26300, tax: 3945, total: 30245, invoices: [] }, schools: [{ tenant_id: RIYADH, students: 600, share: 26300, alone: 26300 }], alone_total: 26300 }),
      [`POST /api/core/ops/groups/g/schools/${DAMMAM}/end`]: () => json(group),
    });
    renderAt('/ops/groups/g', <Route path="/ops/groups/:groupId" element={<GroupPage />} />);
    expect(await screen.findByRole('checkbox', { name: /^المعرفة الدمام/ })).toBeDisabled();
    await within(screen.getByTestId('group-quote')).findAllByText(/26,300/);
    expect((JSON.parse(calls.find((c) => c.key.endsWith('/quote'))!.body) as { schools: object[] }).schools).toEqual([{ tenant_id: RIYADH, students: 600, assisted_setup: false }]);
    await user.click(within(within(screen.getByTestId('group-schools')).getByRole('row', { name: /^المعرفة الدمام/ })).getByRole('button', { name: 'أخرجها من المجموعة' }));
    const dialog = within(await screen.findByRole('dialog'));
    expect(dialog.getByTestId('leave-effects')).toHaveTextContent('كل بياناتها تبقى معها.');
    expect(dialog.getByRole('button', { name: 'أخرجها من المجموعة' })).toBeDisabled();
    await user.type(dialog.getByRole('textbox', { name: /^رقم المستند/ }), 'END-1');
    await user.type(dialog.getByRole('textbox', { name: /^اكتب رمز المدرسة/ }), 'dam');
    await user.click(dialog.getByRole('button', { name: 'أخرجها من المجموعة' }));
    expect(JSON.parse(calls.find((c) => c.key.endsWith('/end'))!.body)).toEqual({ document_ref: 'END-1', short_code: 'dam' });
  });
});
