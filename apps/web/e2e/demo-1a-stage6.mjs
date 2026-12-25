// عرض الشريحة 1أ، المرحلة 6، على المنظومة المحلية وفي متصفح حقيقي: يوم ولي أمر في التطبيق، ويوم مدير المدرسة.
//   1. مدرسة من 3,000 طالب، فيها أب لابنين، وجهازه مسجل للإشعارات الفورية.
//   2. يوم ولي الأمر: إشعار الفاتورة ثم الغياب يصلان جهازه، فيقرؤهما في التطبيق، ويدفع من داخله، ويفتح إيصاله.
//   3. يوم المدير: الرئيسية بأرقامها الحية، وتذكير المعلمين الذين لم يسجّلوا، ثم التقارير الخمسة.
//   4. كل رقم في التقارير يُعاد حسابه من الصفوف الخام في هذا الملف، لا باستعلام التقرير، ومعه ملفات Excel والأزمنة.
// اللقطات في artifacts/1a-stage6/.
//
//   cd apps/web && node e2e/demo-1a-stage6.mjs        (والنواة تعمل بإعدادَي push-stand-in.mjs)
import { execFileSync } from 'node:child_process';
import { randomUUID } from 'node:crypto';
import { chromium } from 'playwright';
import { pushStandIn } from './push-stand-in.mjs';
import { acceptAndSignIn, apiSignIn, appBack as back, appInEnglish, check, COLUMN, CORE, COUNT, failed, goLive, guardianApp, HEADERS, json, needsSchoolDay, OPERATOR, post, press, schoolFile, shot, SIS, switchLanguage, tokenOf, useShots, wait, WEB } from './support.mjs';
import { readSheet, writeSheet } from './xlsx.mjs';

const SHOTS = useShots('1a-stage6');
const SECTION = COLUMN.grade + 1;
const GUARDIAN_NAME = COLUMN.phone - 2;
const NATIONALITY = COLUMN.id + 1;
const DUE = '2026-09-15';
const FEES = [[12000, 400, 600, 350], [15000, 500, 800, 400], [18000, 650, 900, 450], [21000, 800, 1000, 450]];
const riyadh = (at) => new Intl.DateTimeFormat('en-CA', { timeZone: 'Asia/Riyadh' }).format(at);
const today = riyadh(new Date());
const daysAgo = (n) => new Date(Date.parse(today) - n * 86_400_000).toISOString().slice(0, 10);
const money = (n) => (Number.isInteger(n) ? n.toLocaleString('en') : n.toLocaleString('en', { minimumFractionDigits: 2, maximumFractionDigits: 2 }));
const psql = (sql) => execFileSync('docker', ['exec', 'edu-erp-postgres-1', 'psql', '-U', 'postgres', '-d', 'edu_sis', '-Atc', sql], { maxBuffer: 1 << 28 }).toString().trim();
const table = (sql) => JSON.parse(psql(`SELECT coalesce(json_agg(x), '[]') FROM (${sql}) x`));
const percentile = (times, p) => [...times].sort((a, b) => a - b)[Math.ceil(times.length * p) - 1];
const sum = (list, of) => list.reduce((s, x) => s + of(x), 0);
const cents = (n) => Math.round(Number(n) * 100);

let onFailure;
const watch = (page) => (onFailure = () => shot(page, 'failed', false));
let seed = 11;
const random = () => (seed = (seed * 48271) % 2147483647) / 2147483647;
async function parallel(list, width, work) {
  const queue = [...list.entries()];
  await Promise.all(Array.from({ length: width }, async () => {
    for (let next; (next = queue.shift()); ) await work(next[1], next[0]);
  }));
}

/** أب لابنين سعوديين: ريم في شعبة المعلمة، وفيصل في صف أصغر. */
function shape(rows, fifth, second) {
  const families = [...Map.groupBy(rows, (r) => r[COLUMN.phone]).values()];
  const [a, b] = families.find((f) => f.length === 2 && f.every((r) => r[NATIONALITY].startsWith('سعودي')));
  const father = 'عبدالله سعد القحطاني';
  for (const [row, name, latin, gender, grade, section] of [[a, 'ريم', 'Reem Alqahtani', 'أنثى', fifth, 1], [b, 'فيصل', 'Faisal Alqahtani', 'ذكر', second, 2]]) {
    row[COLUMN.name] = `${name} ${father}`;
    row[COLUMN.name + 1] = latin;
    row[COLUMN.gender] = gender;
    row[COLUMN.grade] = grade.name.ar;
    row[SECTION] = `${grade.code}-${section}`;
    row[GUARDIAN_NAME] = father;
  }
  return { reem: a[COLUMN.name], phone: a[COLUMN.phone] };
}

async function main() {
  needsSchoolDay();
  const push = await pushStandIn();
  const browser = await chromium.launch({ executablePath: process.env.CHROMIUM_PATH || undefined });
  const desktop = { viewport: { width: 1440, height: 900 }, deviceScaleFactor: 2, locale: 'ar-SA', timezoneId: 'Asia/Riyadh', acceptDownloads: true };
  const phone = { viewport: { width: 390, height: 844 }, deviceScaleFactor: 3, isMobile: true, hasTouch: true, locale: 'ar-SA', timezoneId: 'Asia/Riyadh' };
  const suffix = randomUUID().slice(0, 8);

  // ------------------------------------------------------------- 1. المدرسة
  console.log(`1) مدرسة من ${COUNT} طالب، وأب لابنين`);
  const op = await apiSignIn(OPERATOR.login, OPERATOR.password, 'ops-console');
  const school = await post(`${CORE}/ops/schools`, {
    name: { ar: `مدارس النخبة الأهلية ${suffix}`, en: `Al-Nukhba Schools ${suffix}` }, short_code: `nukhba-${suffix}`,
    campuses: [{ code: 'girls', name: { ar: 'فرع البنات', en: 'Girls campus' } }, { code: 'boys', name: { ar: 'فرع البنين', en: 'Boys campus' } }],
  }, op);
  const campus = Object.fromEntries(school.campuses.map((c) => [c.code, c.id]));
  await post(`${CORE}/ops/schools/${school.tenant_id}/trial`, { plan: 'sis-complete', committed_quantity: COUNT }, op);
  await goLive(school.tenant_id, op, COUNT);
  const adminEmail = `head.${suffix}@pilot.test`;
  await post(`${CORE}/ops/schools/${school.tenant_id}/admins`, { email: adminEmail, display_name: { ar: 'منى الشهري', en: 'Mona Alshehri' } }, op);
  const admin = await (await browser.newContext(desktop)).newPage();
  watch(admin);
  await acceptAndSignIn(admin, adminEmail, 'demo-admin-password');
  const as = (page) => async (method, path, body) => {
    const response = await fetch(`${SIS}${path}`, { method, headers: { Authorization: `Bearer ${await tokenOf(page)}`, ...(body ? { 'Content-Type': 'application/json' } : {}) }, body: body && JSON.stringify(body) });
    if (!response.ok) throw new Error(`${method} ${path}: ${response.status} ${await response.text()}`);
    return response.json();
  };
  const api = as(admin);
  const structure = await api('POST', '/academic/structure/template', { stages: null });
  const grades = structure.stages.flatMap((s) => s.grades);
  const year = await api('POST', '/academic/years', { code: '2026-2027', starts_on: '2026-08-23', ends_on: '2027-06-24', terms: [
    { code: 'T1', starts_on: '2026-08-23', ends_on: '2027-01-07' }, { code: 'T2', starts_on: '2027-01-17', ends_on: '2027-06-24' },
  ] });
  await api('POST', `/academic/years/${year.id}/status`, { status: 'open' });
  await parallel(grades, 13, async (g) => {
    for (let n = 1; n <= 8; n++) await api('POST', '/academic/sections', { grade_id: g.id, code: `${g.code}-${n}`, capacity: 40, gender: n % 2 ? 'girls' : 'boys', campus_unit_id: n % 2 ? campus.girls : campus.boys });
  });
  const rows = schoolFile(grades);
  const family = shape(rows, grades.find((g) => g.code === 'G5'), grades.find((g) => g.code === 'G2'));
  await admin.goto(`${WEB}/students/import`);
  await admin.locator('input[type=file]').first().setInputFiles({ name: 'طلاب.xlsx', mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', buffer: writeSheet([HEADERS, ...rows]) });
  await admin.getByRole('button', { name: /استيراد الطلاب/ }).click({ timeout: 60000 });
  await admin.getByText('استُورد الطلاب').first().waitFor({ timeout: 180000 });
  const setup = await api('GET', `/fees/years/${year.id}/setup`);
  const codes = setup.items.map((i) => i.code);
  await api('PUT', `/fees/years/${year.id}/setup`, {
    ...setup, approve: true,
    grades: structure.stages.flatMap((s, i) => s.grades.map((g) => ({ grade_id: g.id, amounts: codes.slice(0, 4).map((item_code, j) => ({ item_code, amount: FEES[i][j] })) }))),
  });
  await api('PUT', '/einvoice/seller', { registration_name: 'شركة النخبة للتعليم الأهلي', vat_number: '399999999900003', commercial_registration: '1010010000', street: 'طريق الملك فهد', building_number: '2322', district: 'الملقا', city: 'الرياض', postal_zone: '13521' });
  await admin.goto(`${WEB}/fees`);
  await admin.getByRole('tab', { name: 'الدفع الإلكتروني' }).click();
  await admin.getByRole('textbox', { name: 'المفتاح السري' }).fill(`sk_test_${randomUUID().replaceAll('-', '')}`);
  await admin.getByRole('button', { name: 'ربط الحساب' }).click();
  await admin.getByText('متصل', { exact: true }).first().waitFor();

  const teacherEmail = `amal.${suffix}@pilot.test`;
  await post(`${CORE}/staff/invitations`, { email: teacherEmail, display_name: { ar: 'أمل الغامدي', en: 'Amal Alghamdi' }, role: 'teacher', kind: 'teacher' }, await tokenOf(admin));
  const teacher = await (await browser.newContext(phone)).newPage();
  watch(teacher);
  await acceptAndSignIn(teacher, teacherEmail, 'demo-teacher-password');
  const [amal] = await wait(async () => {
    const teachers = await api('GET', '/academic/teachers');
    return teachers.length > 0 && teachers;
  }, 30);
  const sections = (await api('GET', '/attendance/sections')).sections;
  const find = (code) => sections.find((s) => s.code === code);
  for (const code of ['G5-1', 'G6-1']) await api('PUT', `/academic/sections/${find(code).section_id}/assignments`, { assignments: [{ teacher_profile_id: amal.profile_id ?? amal.id, is_homeroom: true }] });
  check('المدرسة جاهزة: طلابها ورسومها وبوابة دفعها ومعلمتها', true, `${money(sections.length)} شعبة`);

  // ------------------------------------------------------------- 2. يوم ولي الأمر
  console.log('2) يوم ولي الأمر في التطبيق');
  let guardianToken;
  const app = await guardianApp(browser, phone, family.phone, (page) => {
    watch(page);
    page.on('request', (r) => (guardianToken = r.headers().authorization ?? guardianToken));
  });
  await app.getByText('لم يُسجَّل بعد').or(app.getByLabel(/لم يُسجَّل بعد/)).first().waitFor();
  // التطبيق في متصفح العرض بلا Firebase: الجهاز يُسجَّل بالطلب نفسه الذي يرسله تطبيق أندرويد
  const device = `demo-${suffix}`;
  const registered = await fetch(`${CORE}/me/devices`, { method: 'PUT', headers: { Authorization: guardianToken, 'Content-Type': 'application/json' }, body: JSON.stringify({ token: device, platform: 'android', app_version: '0.5.0' }) });
  check('جهاز ولي الأمر مسجل للإشعارات الفورية', registered.status === 204);
  const pushed = (template) => push.sent.find((m) => m.fid === device && m.data.template === template);
  const resume = () => app.evaluate(() => {
    for (const state of ['hidden', 'visible']) {
      Object.defineProperty(document, 'visibilityState', { value: state, configurable: true });
      document.dispatchEvent(new Event('visibilitychange'));
    }
    window.dispatchEvent(new Event('focus'));
  });

  const issuing = await api('GET', `/fees/years/${year.id}/issuing/preview?due_on=${DUE}`);
  await api('POST', `/fees/years/${year.id}/issuing`, { due_on: DUE, invoices: issuing.invoices, total: issuing.total });
  const invoicePush = await wait(async () => pushed('fees.invoice_issued'), 90, 0.2);
  check('إشعار الفاتورة وصل الجهاز', !!invoicePush, `«${invoicePush?.notification.title}: ${invoicePush?.notification.body}»`);
  await wait(async () => psql(`SELECT count(*) FROM fees.guardian_message WHERE tenant_id = '${school.tenant_id}' AND status = 'waiting'`) === '0', 120, 0.5);

  watch(teacher);
  await teacher.goto(`${WEB}/attendance/${find('G5-1').section_id}`);
  const reemRow = teacher.getByRole('group', { name: family.reem, exact: true });
  await reemRow.getByRole('button', { name: 'غائبة' }).click();
  const pressed = Date.now();
  await teacher.getByRole('button', { name: 'حفظ الحضور' }).click();
  const absencePush = await wait(async () => pushed('attendance.absent'), 20, 0.05);
  check('إشعار الغياب وصل الجهاز', !!absencePush, `${((absencePush?.at - pressed) / 1000).toFixed(1)} ث من ضغط الحفظ: «${absencePush?.notification.title}: ${absencePush?.notification.body}»`);
  const raw = JSON.stringify(push.sent.filter((m) => m.fid === device));
  check('ولا اسم ولا مبلغ ولا رقم فاتورة في ما يمر بـ Firebase', !/ريم|فيصل|القحطاني|FEE-|\d,\d{3}/.test(raw));

  watch(app);
  const seen = (text) => app.getByText(text).or(app.getByLabel(text)).first();
  await resume();
  await seen(/غائبة/).waitFor({ timeout: 15000 });
  await seen(/آخر الإشعارات/).waitFor();
  await shot(app, '01-guardian-home-ar', false);
  await app.mouse.move(195, 600);
  await app.mouse.wheel(0, 600);
  await shot(app, '02-guardian-home-latest-ar', false);
  await press(app.getByRole('tab', { name: /الإشعارات/ }));
  await app.getByRole('button', { name: /فاتورة/ }).first().waitFor();
  await shot(app, '03-guardian-notifications-ar', false);
  const unread = async () => (await json(`${CORE}/me/notifications/unread`, { headers: { Authorization: guardianToken } })).unread;
  check('فتح الإشعارات يقرؤها', (await wait(async () => (await unread()) === 0, 10, 0.2)) === true);
  await press(app.getByRole('button', { name: /فاتورة/ }).first());
  const pay = app.getByRole('button', { name: /^ادفع/ });
  await pay.waitFor();
  await shot(app, '04-guardian-invoice-ar', false);
  await app.mouse.wheel(0, 300);
  await app.waitForTimeout(400);
  const [gateway] = await Promise.all([app.context().waitForEvent('page'), press(pay)]);
  await gateway.getByText('بوابة تجريبية للتطوير').waitFor();
  await gateway.locator('button[value=paid], button:not(.no)').first().click();
  await gateway.waitForTimeout(500);
  const paidPush = await wait(async () => pushed('fees.receipt') ?? push.sent.find((m) => m.fid === device && /receipt/.test(m.data.template)), 60, 0.2);
  check('دفع من داخل التطبيق، وإشعار الإيصال وصل الجهاز', !!paidPush);
  await gateway.close();
  await resume();
  await seen(/تم الدفع/).waitFor({ timeout: 30000 });
  await app.mouse.wheel(0, -600);
  await shot(app, '05-guardian-paid-ar', false);
  await back(app);
  await press(app.getByRole('tab', { name: /الفواتير/ }));
  await press(app.getByRole('button', { name: 'الإيصالات' }));
  const receipt = app.getByRole('button', { name: /RC-/ }).first();
  await receipt.waitFor();
  await shot(app, '06-guardian-receipts-ar', false);
  const [link] = await Promise.all([app.waitForResponse((r) => /\/my\/payments\/.*\/link$/.test(r.url())), press(receipt)]);
  const pdf = await fetch(`${SIS}/${(await link.json()).path}`);
  check('الإيصال يُفتح ملف PDF بلا دخول', pdf.ok && Buffer.from(await pdf.arrayBuffer()).subarray(0, 5).toString() === '%PDF-');
  await app.bringToFront();
  await back(app);
  await press(app.getByRole('tab', { name: /الرئيسية/ }));
  await appInEnglish(app);
  await shot(app, '07-guardian-home-en', false);
  await press(app.getByRole('tab', { name: /Notifications/ }));
  await app.waitForTimeout(800);
  await shot(app, '08-guardian-notifications-en', false);

  // ------------------------------------------------------------- 3. يوم المدير
  console.log('3) يوم مدير المدرسة');
  watch(admin);
  await admin.reload();
  const mark = (students) => students.map((x) => {
    const r = random();
    const status = r < 0.05 ? 'absent' : r < 0.075 ? 'late' : r < 0.085 ? 'excused' : 'present';
    return { student_id: x.student_id, status, minutes_late: status === 'late' ? 5 + Math.floor(random() * 25) : null };
  });
  const saved = []; // ما سجّلته المدرسة، كما أُرسل
  const record = async (section, date) => {
    const path = `/attendance/sections/${section.section_id}/days/${date}`;
    const open = await api('GET', path);
    const marks = mark(open.students);
    await api('PUT', path, { version: open.version, marks });
    saved.push(...marks.map((m) => ({ ...m, grade: section.code.split('-')[0] })));
  };
  const late = ['G6-1', 'G12-7', 'G12-8']; // الأولى لها رائدة، والأخريان بلا رائد
  const past = [12, 13, 14, 15, 16, 17, 18].map(daysAgo).filter((d) => ![5, 6].includes(new Date(d).getUTCDay()));
  await parallel(past.flatMap((d) => sections.map((s) => [s, d])), 12, ([s, d]) => record(s, d));
  await parallel(sections.filter((s) => !late.includes(s.code) && s.code !== 'G5-1'), 12, (s) => record(s, today));
  const reemDay = await api('GET', `/attendance/sections/${find('G5-1').section_id}/days/${today}`);
  saved.push(...reemDay.students.map((s) => ({ student_id: s.student_id, status: s.status, grade: 'G5' })));

  // دفعات عند الخزينة، ومنسحب بإشعار دائن
  await api('POST', '/fees/till', { opening_float: 500 });
  const open = table(`SELECT id, guardian_profile_id AS guardian, total FROM fees.invoice WHERE tenant_id = '${school.tenant_id}' ORDER BY id`);
  const payments = [];
  await parallel(open.filter((_, n) => n % 3 !== 0), 12, async (i, n) => {
    const amount = n % 5 === 0 ? Math.round(i.total * 33.33) / 100 : i.total;
    const method = ['mada', 'cash', 'bank_transfer', 'mada'][n % 4];
    try {
      await api('POST', '/fees/payments', { request_id: randomUUID(), guardian_id: i.guardian, amount, method, invoice_id: i.id, reference: method === 'cash' ? null : `T${n}` });
      payments.push({ method, amount });
    } catch (e) {
      if (!String(e).includes(': 4')) throw e; // فاتورة ولي الأمر الذي دفع من التطبيق
    }
  });
  // مرّ الزمن: خُمسا الفواتير مضى موعدها، بأعمار مختلفة. الموعد لا يُعدَّل من النظام، فيُقدَّم في القاعدة
  psql(`SET session_replication_role = replica; UPDATE fees.invoice i SET due_on = '${today}'::date - (5 + mod(abs(hashtext(i.id::text)), 110)) WHERE tenant_id = '${school.tenant_id}' AND mod(abs(hashtext(i.guardian_profile_id::text)), 5) < 2`);
  const leaver = (await api('GET', '/students?page_size=50')).items.find((s) => !s.legal_name.ar.includes('القحطاني'));
  await api('POST', `/students/${leaver.id}/withdrawal`, { effective_date: today, reason_code: 'relocation', fee_policy: 'prorate_credit', note: null });
  console.log(`  ${money(saved.length)} خانة حضور في ${past.length + 1} أيام، و${money(payments.length)} دفعة عند الخزينة، ومنسحب واحد`);

  await admin.goto(WEB);
  const lateCard = admin.getByRole('region', { name: 'شعب لم تسجّل الحضور' });
  await lateCard.getByRole('button', { name: 'تذكير المعلمين' }).waitFor();
  await admin.getByTestId('stat-attendance').filter({ hasText: '%' }).waitFor();
  await shot(admin, '09-home-ar');
  await lateCard.getByRole('button', { name: 'تذكير المعلمين' }).click();
  const result = (await lateCard.getByRole('status').textContent()).trim();
  check('تذكير بضغطة: المعلمة ذُكّرت، والشعبتان بلا رائد ظهرتا للمدير', /الشعب: 1/.test(result) && /أحد: 2/.test(result));
  await shot(admin, '10-home-reminded-ar');
  watch(teacher);
  await teacher.goto(WEB);
  await teacher.getByRole('button', { name: /غير المقروءة: 1/ }).click();
  await teacher.getByRole('button', { name: /G6-1/ }).waitFor();
  await shot(teacher, '11-teacher-bell-ar', false);
  await teacher.getByRole('button', { name: /G6-1/ }).filter({ visible: true }).last().click();
  await teacher.waitForURL(`**/attendance/${find('G6-1').section_id}`);
  check('والتذكير يفتح كشف الشعبة للمعلمة', true);

  watch(admin);
  const see = async (path, name, testId) => {
    await admin.goto(`${WEB}/reports/${path}`);
    await admin.getByTestId(testId).waitFor();
    await shot(admin, name, !/arrears|cash/.test(path)); // قائمتاهما طويلتان
  };
  const guardianId = open.find((i) => i.id === table(`SELECT invoice_id AS id FROM fees.allocation a JOIN fees.payment p ON p.id = a.payment_id WHERE p.tenant_id = '${school.tenant_id}' AND p.checkout_id IS NOT NULL`)[0].id).guardian;
  await see('collection', '12-report-collection-ar', 'report-billed');
  await see('collection?view=arrears', '13-report-arrears-ar', 'report-overdue');
  await see('students', '14-report-students-ar', 'report-enrolled');
  await see('attendance', '15-report-attendance-ar', 'report-attendance');
  await see(`statement?guardian=${guardianId}`, '16-report-statement-ar', 'report-balance');
  await see('cash', '17-report-cash-ar', 'report-cash');
  await switchLanguage(admin);
  await admin.goto(WEB);
  await admin.getByTestId('stat-attendance').filter({ hasText: '%' }).waitFor();
  await shot(admin, '18-home-en');
  for (const [path, name, id] of [['collection', '19-report-collection-en', 'report-billed'], ['students', '20-report-students-en', 'report-enrolled'], ['attendance', '21-report-attendance-en', 'report-attendance'], [`statement?guardian=${guardianId}`, '22-report-statement-en', 'report-balance'], ['cash', '23-report-cash-en', 'report-cash']]) await see(path, name, id);
  await switchLanguage(admin);

  // ------------------------------------------------------------- 4. الأرقام بحساب مستقل
  console.log('4) أرقام التقارير بحساب مستقل من الصفوف الخام');
  const gradeOf = Object.fromEntries(grades.map((g) => [g.id, g.code]));
  const same = (label, report, mine, keys, detail) => {
    const wrong = report.rows.flatMap((r) => keys.filter((k) => cents(r[k]) !== (mine.get(gradeOf[r.grade_id])?.[k] ?? 0)).map((k) => `${gradeOf[r.grade_id]}.${k}: ${r[k]} ≠ ${(mine.get(gradeOf[r.grade_id])?.[k] ?? 0) / 100}`));
    const totals = keys.filter((k) => cents(report.totals[k]) !== sum([...mine.values()], (m) => m[k]));
    check(label, report.rows.length === mine.size && wrong.length === 0 && totals.length === 0, wrong[0] ?? totals[0] ?? detail);
  };
  const group = (list, key, keys) => {
    const groups = new Map();
    for (const x of list) {
      const g = groups.get(x[key]) ?? groups.set(x[key], Object.fromEntries(keys.map((k) => [k, 0]))).get(x[key]);
      for (const k of keys) g[k] += x[k] ?? 0;
    }
    return groups;
  };

  // الطلاب: من ملف الاستيراد نفسه، بعد المنسحب
  const students = await api('GET', '/reports/students');
  const codeOf = Object.fromEntries(grades.map((g) => [g.name.ar, g.code]));
  const left = rows.find((r) => r[COLUMN.name] === leaver.legal_name.ar && r[COLUMN.grade] === leaver.grade.name.ar && r[NATIONALITY].startsWith('سعودي') === (leaver.nationality === 'SA'));
  const headcount = group(rows.map((r) => {
    const here = r === left ? 0 : 100;
    return { grade: codeOf[r[COLUMN.grade]], enrolled: here, male: r[COLUMN.gender] === 'ذكر' ? here : 0, female: r[COLUMN.gender] === 'أنثى' ? here : 0, saudi: r[NATIONALITY].startsWith('سعودي') ? here : 0, other: r[NATIONALITY].startsWith('سعودي') ? 0 : here, withdrawn: 100 - here };
  }), 'grade', ['enrolled', 'male', 'female', 'saudi', 'other', 'withdrawn']);
  same('أعداد الطلاب تطابق ملف الاستيراد، صفًا صفًا', students, headcount, ['enrolled', 'male', 'female', 'saudi', 'other', 'withdrawn'], `${money(students.totals.enrolled)} مسجلًا في ${grades.length} صفًا`);

  // الحضور: من العلامات التي أرسلتها الشعب
  const attendance = await api('GET', '/reports/attendance');
  const marks = group(saved.map((m) => ({ grade: m.grade, entries: 100, [m.status]: 100 })), 'grade', ['entries', 'present', 'absent', 'late', 'excused']);
  same('الحضور يطابق ما سجّلته الشعب، صفًا صفًا', attendance, marks, ['entries', 'present', 'absent', 'late', 'excused'], `${money(attendance.totals.entries)} خانة، والغياب ${((attendance.totals.absent / attendance.totals.entries) * 100).toFixed(1)}%`);
  // تعريف التقرير: من غاب بلا عذر ثلاثة أيام فأكثر
  const absences = [...Map.groupBy(saved.filter((m) => m.status === 'absent'), (m) => m.student_id)].filter(([, days]) => days.length >= 3).map(([id, days]) => `${id}:${days.length}`).sort();
  const listed = attendance.most_absent.map((s) => `${s.student_id}:${s.absent}`).sort();
  check('ومن غاب ثلاثة أيام فأكثر، طالبًا طالبًا', absences.length > 0 && attendance.absent_students === absences.length && listed.join() === absences.join(), `${absences.length} طالبًا`);

  // التحصيل: من بنود الفواتير والإشعارات والتوزيعات الخام، بالهللة
  const where = `tenant_id = '${school.tenant_id}'`;
  const invoices = table(`SELECT id, guardian_profile_id AS guardian, due_on, is_final FROM fees.invoice WHERE ${where}`);
  const lines = table(`SELECT id, invoice_id, student_id, amount, discount, tax_amount FROM fees.invoice_line WHERE ${where}`);
  const credits = new Map();
  for (const c of table(`SELECT invoice_line_id, amount, tax_amount FROM fees.credit_note_line WHERE ${where}`)) credits.set(c.invoice_line_id, (credits.get(c.invoice_line_id) ?? 0) + cents(c.amount) + cents(c.tax_amount));
  const paid = new Map();
  for (const a of table(`SELECT invoice_id, amount FROM fees.allocation WHERE ${where}`)) paid.set(a.invoice_id, (paid.get(a.invoice_id) ?? 0) + cents(a.amount));
  const placed = Object.fromEntries(table(`SELECT e.student_id, p.grade_id FROM student.enrollment e JOIN student.placement p ON p.enrollment_id = e.id AND p.tenant_id = e.tenant_id WHERE e.${where} ORDER BY p.valid_from`).map((p) => [p.student_id, gradeOf[p.grade_id]]));
  const parts = [];
  const owed = new Map();
  for (const invoice of invoices) {
    const net = new Map();
    for (const l of lines.filter((x) => x.invoice_id === invoice.id)) net.set(l.student_id, (net.get(l.student_id) ?? 0) + cents(l.amount) - cents(l.discount) + cents(l.tax_amount) - (credits.get(l.id) ?? 0));
    const whole = sum([...net.values()], (n) => n);
    const got = paid.get(invoice.id) ?? 0;
    let upto = 0;
    let given = 0;
    for (const [student, share] of [...net].sort(([a], [b]) => (a < b ? -1 : 1))) {
      upto += share;
      const mine = whole === 0 ? 0 : Math.round((got * upto) / whole) - given;
      given += mine;
      if (!invoice.is_final) parts.push({ grade: placed[student], billed: share, collected: mine, remaining: share - mine });
    }
    if (whole > got && invoice.due_on < today) owed.set(invoice.guardian, (owed.get(invoice.guardian) ?? 0) + whole - got);
  }
  const collection = await api('GET', '/reports/collection');
  same('التحصيل يطابق الفواتير والدفعات، صفًا صفًا وبالهللة', collection, group(parts, 'grade', ['billed', 'collected', 'remaining']), ['billed', 'collected', 'remaining'],
    `مفوتر ${money(collection.totals.billed)}، ومحصل ${money(collection.totals.collected)} (${((collection.totals.collected / collection.totals.billed) * 100).toFixed(0)}%)`);
  const arrears = await api('GET', '/reports/arrears?page_size=100');
  check('المتأخرات: كل ولي أمر وما عليه', arrears.guardians === owed.size && cents(arrears.overdue) === sum([...owed.values()], (n) => n) && arrears.rows.every((r) => cents(r.overdue) === owed.get(r.guardian_id)), `${money(arrears.overdue)} ر.س على ${money(arrears.guardians)}`);
  const summary = await api('GET', '/fees/summary');
  check('ورقم الرئيسية هو رقم التقرير', cents(summary.overdue) === cents(arrears.overdue) && summary.overdue_guardians === arrears.guardians);

  // الخزينة: من الدفعات التي سجّلها هذا الملف، ودفعة التطبيق
  const cash = await api('GET', `/reports/cash?date=${today}`);
  const online = cash.online_total;
  check('الخزينة اليومية تطابق ما دُفع اليوم، طريقةً طريقة', cash.receipts === payments.length + 1 && ['mada', 'cash', 'bank_transfer'].every((m) => cents(cash.payments.filter((p) => !p.online && p.method === m).reduce((s, p) => s + p.amount, 0)) === sum(payments.filter((p) => p.method === m), (p) => cents(p.amount))) && cents(cash.total) === sum(payments, (p) => cents(p.amount)) + cents(online), `${money(cash.receipts)} إيصالًا بـ ${money(cash.total)} ر.س`);
  const statement = await api('GET', `/reports/statement/${guardianId}`);
  check('كشف حساب من دفع من التطبيق: رصيده صفر، وكل سطر برصيده', cents(statement.closing_balance) === 0 && statement.entries.reduce((b, e) => (b + cents(e.charge) - cents(e.paid) === cents(e.balance) ? cents(e.balance) : NaN), 0) === 0, `${statement.entries.length} حركات`);

  const excel = async (path) => {
    const response = await fetch(`${SIS}${path}`, { headers: { Authorization: `Bearer ${await tokenOf(admin)}` } });
    return readSheet(Buffer.from(await response.arrayBuffer()));
  };
  const sheets = await Promise.all(['/reports/collection/excel?locale=ar', '/reports/arrears/excel?locale=ar', '/reports/students/excel?locale=ar', '/reports/attendance/excel?locale=ar', `/reports/cash/excel?locale=ar&date=${today}`, `/reports/statement/${guardianId}/excel?locale=ar`].map(excel));
  const has = (sheet, ...values) => sheet.some((row) => values.every((v) => row.some((c) => c !== '' && Number(c) === v)));
  check('ستة ملفات Excel، وإجمالياتها أرقام تُجمع لا نصوص', has(sheets[0], collection.totals.billed, collection.totals.collected) && has(sheets[1], arrears.rows[0].overdue) && has(sheets[2], students.totals.enrolled, students.totals.saudi) && has(sheets[3], attendance.totals.entries, attendance.totals.absent) && has(sheets[4], cash.payments[0].amount) && has(sheets[5], statement.charged), `المتأخرون كلهم في ملفهم: ${money(sheets[1].length)} صفًا`);

  for (const [label, path] of [['أرقام الطلاب في الرئيسية', '/students/summary'], ['حضور اليوم', '/attendance/sections'], ['ملخص الرسوم', '/fees/summary'], ['تقرير التحصيل', '/reports/collection'], ['المتأخرات', '/reports/arrears'], ['أعداد الطلاب', '/reports/students'], ['تقرير الحضور', '/reports/attendance'], ['كشف حساب', `/reports/statement/${guardianId}`], ['الخزينة اليومية', `/reports/cash?date=${today}`]]) {
    const times = [];
    for (let i = 0; i < 20; i++) {
      const s = performance.now();
      await api('GET', path);
      times.push(performance.now() - s);
    }
    check(`${label}: p95 تحت 300 م.ث`, percentile(times, 0.95) < 300, `${percentile(times, 0.95).toFixed(0)} م.ث`);
  }

  await browser.close();
  push.close();
  console.log(`\nاللقطات في ${SHOTS}\ntenant ${school.tenant_id}`);
  console.log(failed.length ? `\nفشل: ${failed.join('، ')}` : '\nالعرض اكتمل.');
  process.exit(failed.length ? 1 : 0);
}

main().catch(async (e) => {
  console.error(e);
  await onFailure?.().catch(() => {});
  process.exit(1);
});
