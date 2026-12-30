// عرض الشريحة 1ب، المرحلة 8، على المنظومة المحلية وفي متصفح حقيقي: مجموعة بثلاث مدارس، ثم مدرسة تغادرها بكل بياناتها.
//   1. من لوحتنا: المجموعة ومدارسها الثلاث، وعقد واحد على مجموع طلابها بحصة كل مدرسة، كمثال نموذج التسعير.
//   2. ثلاث مدارس تعمل: 600 و900 و500 طالب بفروع ورسوم وتحصيل وحضور.
//   3. لوحة المجموعة وتقاريرها: كل رقم يساوي مجموع تقارير المدارس عندها.
//   4. المدرسة تقرر ما تراه المجموعة: مغلق، ثم تفتحه، ثم ترى من اطّلع وعلى ماذا.
//   5. أب بابنين في مدرستين: ترتيب واحد وخصم واحد، وحساب واحد يراهما.
//   6. دور مخصص، وموظفة لفرع واحد لا ترى الآخر، وقالب من المجموعة، وموقِّع ومقاعد لكل فرع.
//   7. طالب ينتقل بين مدرستين.
//   8. مدرسة تغادر: بياناتها معها، والمجموعة لا يصلها شيء بعدها، ولها 30 يومًا لتوقّع اشتراكها.
// اللقطات في artifacts/1b-stage8/.
//
//   cd apps/web && node e2e/demo-1b-stage8.mjs
import { randomUUID } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { chromium } from 'playwright';
import { FEES, GUARDIAN_NAME, psql } from './school-fees.mjs';
import { acceptAndSignIn, check, codeOf, COLUMN, CORE, failed, field, guardianApp, HEADERS, json, leave, left, nationalId, OPERATOR, post, press, schoolFile, shot, signIn, SIS, switchLanguage, tokenOf, useShots, wait, WEB } from './support.mjs';
import { readSheet, writeSheet } from './xlsx.mjs';

useShots('1b-stage8');
const DUE = '2026-09-15';
const SCHOOLS = [
  { key: 'riyadh', ar: 'الأفق الرياض', en: 'Al-Ofuq Riyadh', students: 600, head: 'هند العتيبي', headEn: 'Hind Alotaibi' },
  { key: 'jeddah', ar: 'الأفق جدة', en: 'Al-Ofuq Jeddah', students: 900, head: 'ماجد الغامدي', headEn: 'Majed Alghamdi' },
  { key: 'dammam', ar: 'الأفق الدمام', en: 'Al-Ofuq Dammam', students: 500, head: 'نورة الدوسري', headEn: 'Noura Aldosari' },
];
const money = (n) => n.toLocaleString('en', { minimumFractionDigits: Number.isInteger(n) ? 0 : 2, maximumFractionDigits: 2 });
const sum = (list, of) => Math.round(list.reduce((n, x) => n + of(x), 0) * 100) / 100;
const today = new Date(Date.now() + 3 * 3600e3).toISOString().slice(0, 10);

/** قائمة منسدلة: الخيارات تُرسم على مستوى الصفحة ولو كان الحقل في نافذة. */
async function choose(scope, label, option) {
  await scope.getByLabel(field(label)).first().click();
  await (typeof scope.page === 'function' ? scope.page() : scope).getByRole('option', { name: option }).first().click();
}

let onFailure;
const watch = (page) => (onFailure = () => shot(page, 'failed', false));
const core = (sql) => psql(sql, 'edu_core');

async function main() {
  const browser = await chromium.launch({ executablePath: process.env.CHROMIUM_PATH || undefined });
  const desktop = { viewport: { width: 1440, height: 900 }, deviceScaleFactor: 2, locale: 'ar-SA', timezoneId: 'Asia/Riyadh', acceptDownloads: true };
  const phone = { viewport: { width: 390, height: 844 }, deviceScaleFactor: 3, isMobile: true, hasTouch: true, locale: 'ar-SA', timezoneId: 'Asia/Riyadh' };
  // FROM=5 يكمل من القسم الخامس على مدارس آخر تشغيل، بلا إعادة تحضيرها
  const from = Number(process.env.FROM ?? 1);
  const saved = from > 2 ? left('1b-stage8') : {};
  const suffix = saved.suffix ?? randomUUID().slice(0, 6);
  const open = async (email) => {
    const page = await (await browser.newContext(desktop)).newPage();
    page.setDefaultTimeout(20_000);
    watch(page);
    if (email) await (left(email) ? signIn : acceptAndSignIn)(page, email, 'demo-staff-password');
    return page;
  };
  const caller = (base, page) => async (method, path, body, headers = {}) => {
    const form = body instanceof FormData;
    const response = await fetch(`${base}${path}`, { method, headers: { Authorization: `Bearer ${await tokenOf(page)}`, ...(body && !form ? { 'Content-Type': 'application/json' } : {}), ...headers }, body: form ? body : body && JSON.stringify(body) });
    if (!response.ok) throw Object.assign(new Error(`${method} ${path}: ${response.status} ${await response.clone().text()}`), { status: response.status, code: (await response.json().catch(() => ({}))).code });
    return response.status === 204 ? undefined : response.json();
  };
  const codeFrom = (call) => call.then(() => 'ok', (e) => e.code ?? String(e.status));

  // ------------------------------------------------------------- 1. لوحتنا: المجموعة وعقدها
  console.log('1) مجموعة وثلاث مدارس وعقد واحد، من لوحتنا');
  const ops = await open();
  await ops.goto(`${WEB}/ops/login`);
  await ops.getByLabel(/البريد أو رقم الجوال/).fill(OPERATOR.login);
  await ops.getByLabel(/^كلمة المرور/).fill(OPERATOR.password);
  await ops.getByRole('button', { name: 'دخول' }).click();
  if (!left(OPERATOR.login)) await codeOf(OPERATOR.login, (await ops.getByTestId('totp-secret').textContent()).trim());
  await ops.getByLabel('الرقم 1').click();
  await ops.keyboard.type(await codeOf(OPERATOR.login, left(OPERATOR.login)));
  await ops.getByTestId('operator-name').waitFor();
  const op = await ops.evaluate(() => JSON.parse(sessionStorage.getItem('edu.session.ops')).accessToken);
  let { group, father, elder, younger } = saved;
  const dialog = () => ops.getByRole('dialog');
  const [riyadh, jeddah, dammam] = SCHOOLS;
  if (from > 2) SCHOOLS.forEach((s, i) => Object.assign(s, saved.schools[i]));
  else {
    for (const s of SCHOOLS) {
      s.code = `${s.key}-${suffix}`;
      const made = await post(`${CORE}/ops/schools`, { name: { ar: s.ar, en: s.en }, short_code: s.code, campuses: [{ code: 'girls', name: { ar: 'فرع البنات', en: 'Girls campus' } }, { code: 'boys', name: { ar: 'فرع البنين', en: 'Boys campus' } }] }, op);
      s.tenant = made.tenant_id;
      s.campus = Object.fromEntries(made.campuses.map((c) => [c.code, c.id]));
      await post(`${CORE}/ops/schools/${s.tenant}/trial`, { plan: 'sis-complete', committed_quantity: s.students }, op);
      s.email = `${s.key}.${suffix}@alofuq.test`;
      await post(`${CORE}/ops/schools/${s.tenant}/admins`, { email: s.email, display_name: { ar: s.head, en: s.headEn } }, op);
    }

    await ops.getByRole('link', { name: 'المجموعات' }).click();
    await ops.getByRole('button', { name: 'مجموعة جديدة' }).click();
    await dialog().getByLabel(/^الاسم بالعربية/).fill('مجموعة الأفق التعليمية');
    await dialog().getByLabel(/^الاسم بالإنجليزية/).fill('Al-Ofuq Education Group');
    await dialog().getByLabel(/^الرمز المختصر/).fill(`ofuq-${suffix}`);
    await dialog().getByRole('button', { name: 'أنشئ المجموعة' }).click();
    await ops.waitForURL(/\/ops\/groups\/[0-9a-f-]+$/);
    group = { tenant: new URL(ops.url()).pathname.split('/').pop(), email: `group.${suffix}@alofuq.test` };
    for (const s of SCHOOLS) {
      await choose(ops, 'المدرسة', new RegExp(s.code));
      await ops.getByLabel('رقم المستند الموقَّع').fill(`GRP-${suffix}-${s.key}`);
      await ops.getByRole('button', { name: 'اربط المدرسة' }).click();
      await ops.getByTestId('group-schools').getByText(s.ar).waitFor();
    }
    await ops.getByRole('button', { name: 'ادعُ مديرًا' }).click();
    await dialog().getByLabel(/^الاسم/).first().fill('سلطان العمري');
    await dialog().getByLabel(/البريد/).fill(group.email);
    await dialog().getByRole('button', { name: 'أرسل الدعوة' }).click();
    await ops.getByText(group.email).waitFor();
    await json(`${CORE}/ops/groups/${group.tenant}/billing-details`, { method: 'PUT', headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${op}` }, body: JSON.stringify({ name: 'شركة الأفق للتعليم القابضة', vat_number: '399999999900003', commercial_registration: '1010010000', street: 'طريق الملك فهد', building_number: '2322', district: 'المروج', city: 'الرياض', postal_zone: '23333' }) });
    await ops.reload();
    for (const s of SCHOOLS) await ops.getByLabel(`العدد الملتزم في ${s.ar}`).fill(String(s.students));
    const quote = ops.getByTestId('group-quote');
    await choose(ops, 'الخطة', /الأساسية/);
    await quote.getByText(/22,500/).first().waitFor();
    const cells = async () => (await quote.locator('tbody tr').all()).reduce(async (rows, r) => [...(await rows), (await r.locator('td').allTextContents()).slice(3).map((x) => x.replace(/[^\d,]/g, ''))], Promise.resolve([]));
    check('مثال نموذج التسعير بأرقامه: 600 و900 و500 طالب', JSON.stringify(await cells()) === JSON.stringify([['15,000', '17,500'], ['22,500', '25,000'], ['12,500', '15,000']]), 'الحصص 15,000 و22,500 و12,500: المجموع 50,000 بدل 57,500');
    await shot(ops, '01-ops-group-quote-ar');
    await choose(ops, 'الخطة', /المتكاملة/);
    await quote.getByText(/33,975/).waitFor();
    await ops.getByLabel('مرجع العقد الموقع').fill(`CT-${suffix}`);
    await ops.getByRole('button', { name: 'توقيع العقد وإصدار الفاتورة' }).click();
    await ops.getByTestId('group-schools').getByText(/33,975/).waitFor();
    const lines = core(`SELECT string_agg(l.amount::text, '+' ORDER BY l.amount) FROM commerce.saas_invoice_line l JOIN commerce.saas_invoice i ON i.id = l.invoice_id JOIN commerce.customer_account a ON a.id = i.customer_account_id JOIN org.tenant t ON t.organization_id = a.organization_id WHERE t.id = '${group.tenant}'`);
    check('والخطة المتكاملة وُقّعت: فاتورة واحدة للمجموعة فيها سطر لكل مدرسة', lines.split('+').length === 3 && sum(lines.split('+'), Number) === 75500, `${lines} = 75,500 قبل الضريبة`);
    await shot(ops, '02-ops-group-contract-ar');
    await ops.goto(`${WEB}/ops/schools/${riyadh.tenant}`);
    await ops.getByText(/يغطيها عقد المجموعة/).waitFor();
    await shot(ops, '03-ops-covered-school-ar', false);
  }

  // ------------------------------------------------------------- 2. المدارس تعمل
  console.log('2) ثلاث مدارس تعمل');
  await Promise.all(SCHOOLS.map(async (s) => wait(async () => psql(`SELECT 1 FROM lifecycle.trial WHERE tenant_id = '${s.tenant}' AND cleared_at IS NOT NULL`) === '1' || psql(`SELECT count(*) FROM lifecycle.trial WHERE tenant_id = '${s.tenant}'`) === '0', 30, 0.3)));
  for (const s of SCHOOLS) {
    s.page = await open(s.email);
    s.api = caller(SIS, s.page);
    s.core = caller(CORE, s.page);
  }
  if (from < 3) {
    // القرار أولًا: الرياض وجدة تشاركان في خصم الإخوة، والدمام لا
    for (const s of [riyadh, jeddah]) {
      const { group: g } = await s.core('GET', '/school-group');
      await s.core('PUT', '/school-group/sharing', { details: false, family_index: true, version: g.version });
    }
    father = { name: 'طارق سعد البقمي', phone: `05${String(Math.floor(1e7 + Math.random() * 8.9e7))}` };
    const all = schoolFile((await prepare(riyadh)).grades);
    await Promise.all([prepare(jeddah), prepare(dammam)]);
    let start = 0;
    for (const s of SCHOOLS) {
      s.rows = all.slice(start, (start += s.students)).map((r, i) => [String(i + 1), ...r.slice(1)]);
      for (const r of s.rows) r[COLUMN.grade + 1] = `${s.grades.find((g) => g.name.ar === r[COLUMN.grade]).code}-${r[COLUMN.gender] === 'أنثى' ? 1 : 2}`;
    }
    const child = (s, grade, gender, name, en) => {
      const alone = Map.groupBy(s.rows, (r) => r[COLUMN.phone]);
      const row = s.rows.find((r) => r[COLUMN.grade] === grade && r[COLUMN.gender] === gender && r[COLUMN.id][0] === '1' && alone.get(r[COLUMN.phone]).length === 1);
      row[COLUMN.name] = `${name} ${father.name}`;
      row[COLUMN.name + 1] = en;
      row[COLUMN.id] = nationalId();
      row[GUARDIAN_NAME] = father.name;
      row[COLUMN.phone] = father.phone;
      return row[COLUMN.name];
    };
    elder = child(riyadh, 'السادس الابتدائي', 'ذكر', 'راكان', 'Rakan Albogami');
    younger = child(jeddah, 'الثاني الابتدائي', 'أنثى', 'لتين', 'Lateen Albogami');
    await Promise.all(SCHOOLS.map(load)); // المدارس تستورد معًا، ثم تفوتر: الترتيب يعرف كل إخوة قبل أول فاتورة
    await Promise.all(SCHOOLS.map(work));
    check('2,000 طالب في ثلاث مدارس، برسوم وتحصيل وحضور', true, SCHOOLS.map((s) => `${s.ar}: ${money(s.issued.invoices)} فاتورة بـ ${money(s.issued.total)} ر.س`).join('، '));
    leave('1b-stage8', { suffix, group, father, elder, younger, schools: SCHOOLS.map(({ code, tenant, campus, email, rows }) => ({ code, tenant, campus, email, rows })) });
  }

  // ------------------------------------------------------------- 3. لوحة المجموعة
  console.log('3) لوحة المجموعة تساوي تقارير المدارس');
  const boss = await open(group.email);
  const bossApi = caller(SIS, boss);
  if (from < 4) {
    const numbers = async () => {
      const own = await Promise.all(SCHOOLS.map(async (s) => ({ students: (await s.api('GET', '/reports/students')).totals, fees: (await s.api('GET', '/reports/collection')).totals, attendance: (await s.api('GET', '/reports/attendance')).totals })));
      return { enrolled: sum(own, (x) => x.students.enrolled), female: sum(own, (x) => x.students.female), saudi: sum(own, (x) => x.students.saudi), capacity: sum(own, (x) => x.students.capacity), billed: sum(own, (x) => x.fees.billed), collected: sum(own, (x) => x.fees.collected), overdue: sum(own, (x) => x.fees.overdue), guardians: sum(own, (x) => x.fees.overdue_guardians), absent: sum(own, (x) => x.attendance.absent), entries: sum(own, (x) => x.attendance.entries) };
    };
    await wait(async () => (await bossApi('GET', '/group/dashboard')).schools.every((s) => s.figures?.fees?.overdue > 0 && s.figures.attendance?.absent > 0), 90, 1);
    const mine = await numbers();
    const board = await wait(async () => {
      const d = await bossApi('GET', '/group/dashboard');
      return d.totals.fees.collected === mine.collected && d.totals.attendance.absent === mine.absent && d;
    }, 60, 1);
    const { students, fees, attendance } = board?.totals ?? (await bossApi('GET', '/group/dashboard')).totals;
    check('الطلاب', students.enrolled === mine.enrolled && students.female === mine.female && students.saudi === mine.saudi && students.capacity === mine.capacity, `${money(students.enrolled)} = 600 + 900 + 500`);
    check('التحصيل بالهللة', fees.billed === mine.billed && fees.collected === mine.collected && fees.overdue === mine.overdue && fees.overdue_guardians === mine.guardians, `${money(fees.collected)} من ${money(fees.billed)} ر.س، ومتأخر ${money(fees.overdue)}`);
    check('وحضور اليوم', attendance.absent === mine.absent, `${money(attendance.absent)} غائبًا`);
    const period = await bossApi('GET', `/group/reports/attendance?from=${today}&to=${today}`);
    check('وتقرير الحضور في مدة', period.totals.entries === mine.entries && period.totals.absent === mine.absent, `${money(period.totals.entries)} تسجيل`);
    await boss.goto(`${WEB}/`);
    await boss.getByTestId('group-students').waitFor();
    await shot(boss, '04-group-home-ar');
    await switchLanguage(boss);
    await shot(boss, '04-group-home-en');
    await switchLanguage(boss);
    await boss.getByRole('link', { name: 'التقارير' }).click();
    await boss.getByText('التحصيل بالقسط').waitFor();
    await boss.waitForTimeout(800);
    await shot(boss, '05-group-reports-ar');
    const download = boss.waitForEvent('download');
    await boss.getByRole('button', { name: /Excel/ }).first().click();
    const sheet = readSheet(readFileSync(await (await download).path())).map((r) => r.join('|'));
    check('وملف Excel بالأرقام نفسها', sheet.some((r) => r.includes('2000') && r.includes(String(mine.collected))), `${sheet.length} سطرًا`);
    check('ولا اسم طالب ولا ولي أمر في شيء منها', !SCHOOLS.some((s) => s.rows.some((r) => JSON.stringify([board, period]).includes(r[COLUMN.name]) || JSON.stringify([board, period]).includes(r[GUARDIAN_NAME]))));
    await boss.getByRole('link', { name: 'العقد والفواتير' }).click();
    await boss.getByText('المدارس وحصصها').waitFor();
    await boss.waitForTimeout(500);
    await shot(boss, '06-group-contract-ar');

  }

  // ------------------------------------------------------------- 4. ما تراه المجموعة
  console.log('4) المدرسة تقرر ما تراه المجموعة');
  const head = riyadh.page;
  if (from < 5) {
    const inside = { 'X-School': riyadh.tenant };
    const refused = [await codeFrom(bossApi('GET', '/students', undefined, inside)), await codeFrom(bossApi('GET', '/students'))];
    check('قبل موافقة المدرسة لا يفتح مدير المجموعة قائمة طلابها', refused[0] === 'details_not_shared', refused.join('، '));
    await boss.getByRole('link', { name: 'المدارس' }).click();
    await boss.getByRole('region', { name: riyadh.ar }).waitFor();
    await shot(boss, '07-group-schools-closed-ar', false);
    watch(head);
    await head.goto(`${WEB}/group`);
    await head.getByText('أنت من يقرر ما تراه المجموعة').waitFor();
    await head.getByRole('switch', { name: 'تفاصيل المدرسة' }).click({ force: true });
    await head.getByText(/وافقت المدرسة في/).waitFor();
    await boss.reload();
    await boss.getByRole('region', { name: riyadh.ar }).getByRole('link', { name: 'الطلاب' }).click();
    await boss.getByTestId('view-banner').waitFor();
    await boss.getByRole('table').waitFor();
    await shot(boss, '08-group-inside-school-ar', false);
    await boss.getByRole('table').getByRole('link').first().click();
    await boss.getByTestId('view-banner').waitFor();
    await boss.waitForTimeout(1200);
    await shot(boss, '09-group-inside-student-ar', false);
    const write = [await codeFrom(bossApi('POST', '/academic/subjects', { code: 'X', name: { ar: 'مادة' } }, inside)), await codeFrom(bossApi('GET', '/messages', undefined, inside)), await codeFrom(bossApi('GET', '/students', undefined, { 'X-School': jeddah.tenant }))];
    check('وبعدها يقرأ ولا يكتب، ولا يفتح مدرسة لم توافق', write[0] === 'group_reads_only' && write[1] === 'not_for_group' && write[2] === 'details_not_shared', write.join('، '));
    await head.reload();
    await head.getByText('من اطّلع على تفاصيل مدرستك').waitFor();
    await head.getByRole('cell', { name: /سلطان العمري/ }).first().waitFor();
    const seen = await riyadh.core('GET', '/school-group/access');
    check('وكل ما فتحه وما رُفض مكتوب عند المدرسة باسمه', seen.length >= 4 && seen.every((x) => x.employee.ar === 'سلطان العمري') && seen.some((x) => x.outcome === 'denied'), `${seen.length} سطرًا`);
    await shot(head, '10-school-group-ar');
    await switchLanguage(head);
    await shot(head, '10-school-group-en');
    await switchLanguage(head);
  }

  // ------------------------------------------------------------- 5. أب بابنين في مدرستين
  console.log('5) أب بابنين في مدرستين');
  const find = async (s, name) => (await s.api('GET', `/students?q=${encodeURIComponent(name)}`)).items[0];
  const [rakan, lateen] = [await find(riyadh, elder), await find(jeddah, younger)];
  if (from < 6) {
    const profile = await jeddah.api('GET', `/students/${lateen.id}`);
    const bill = psql(`SELECT l.invoice_id FROM fees.invoice_line l WHERE l.tenant_id = '${jeddah.tenant}' AND l.student_id = '${lateen.id}' LIMIT 1`);
    const detail = await jeddah.api('GET', `/fees/invoices/${bill}`);
    check('الصغيرة في جدة ثانية بعد أخيها في الرياض، وخصمها في فاتورتها الأولى', profile.rank_across_group && detail.discount === FEES[1][0] * 0.4 * 0.1, `خصم ${money(detail.discount)} ر.س`);
    const columns = psql(`SELECT string_agg(column_name, '، ' ORDER BY ordinal_position) FROM information_schema.columns WHERE table_schema = 'family' AND table_name = 'member'`);
    check('وفهرس العائلات بلا اسم ولا مبلغ', !/name|amount|phone/.test(columns), columns);
    watch(jeddah.page);
    await jeddah.page.goto(`${WEB}/students/${lateen.id}`);
    await jeddah.page.getByRole('tab', { name: /^الإخوة/ }).click();
    await jeddah.page.getByText(/الترتيب محسوب على مدارس المجموعة/).waitFor();
    await shot(jeddah.page, '11-sibling-across-schools-ar', false);
    const app = await guardianApp(browser, phone, father.phone, watch);
    await app.waitForTimeout(1500);
    await shot(app, '12-father-two-schools-ar', false);
    const kids = async () => (await app.locator('flt-semantics').evaluateAll((all) => all.map((e) => `${e.textContent} ${e.getAttribute('aria-label') ?? ''}`))).join(' ');
    const first = await kids();
    await press(app.getByRole('button', { name: first.includes('راكان') ? /الأفق جدة/ : /الأفق الرياض/ }).last());
    const other = first.includes('راكان') ? 'لتين' : 'راكان';
    const second = await wait(async () => (await kids()).includes(other) && (await kids()), 20, 0.5);
    await app.waitForTimeout(800);
    await shot(app, '12-father-other-school-ar', false);
    check('والأب يراهما بحساب واحد، ويبدّل بين المدرستين بلمسة', /راكان|لتين/.test(first) && !!second, 'راكان في الرياض، ولتين في جدة، بلا دخول جديد');

  }

  // ------------------------------------------------------------- 6. الأدوار والفروع
  console.log('6) أدوار مخصصة، وموظفة لفرع واحد');
  if (from < 7) {
    watch(boss);
    await boss.goto(`${WEB}/group/templates`);
    await boss.getByLabel(/^اسم الدور/).fill('مشرف شؤون الطلاب');
    for (const p of ['عرض الطلاب', 'عرض حضور المدرسة']) await boss.getByRole('checkbox', { name: new RegExp(p) }).first().check();
    await boss.getByRole('button', { name: 'حفظ' }).click();
    await boss.getByText(/مدارس تتبعه: 3/).waitFor();
    await shot(boss, '13-group-template-ar');
    watch(head);
    await head.goto(`${WEB}/roles`);
    await head.getByRole('button', { name: /محاسب/ }).first().click();
    await head.getByRole('button', { name: 'انسخه إلى دور جديد' }).click();
    await head.getByLabel(/^اسم الدور/).fill('متابعة طالبات الفرع');
    await head.getByRole('checkbox', { name: /عرض حضور المدرسة/ }).first().check();
    await shot(head, '14-role-editor-ar');
    await head.getByRole('button', { name: 'حفظ' }).click();
    await head.getByText(/^حُفظ|تم الحفظ/).first().waitFor();
    const role = (await riyadh.core('GET', '/roles')).find((r) => r.name.ar === 'متابعة طالبات الفرع');
    check('دور جديد من نسخة، وقالب المجموعة وصل المدرسة دورًا', !!role && (await riyadh.core('GET', '/roles')).some((r) => r.origin === 'group' && r.name.ar === 'مشرف شؤون الطلاب'));
    await head.goto(`${WEB}/staff`);
    await head.getByRole('button', { name: 'دعوة موظف' }).click();
    const invite = head.getByRole('dialog');
    const samia = `samia.${suffix}@alofuq.test`;
    await invite.getByLabel(/^الاسم/).first().fill('سامية الحربي');
    await invite.getByLabel(/^البريد/).fill(samia);
    await choose(invite, 'الدور', /متابعة طالبات الفرع/);
    await choose(invite, 'المكان', /فرع البنات/);
    await shot(head, '15-invite-to-campus-ar', false);
    await invite.getByRole('button', { name: 'دعوة موظف' }).click();
    await head.getByRole('link', { name: 'سامية الحربي' }).click();
    await head.getByText('ما تفتحه أدواره').waitFor();
    await shot(head, '16-staff-member-ar');
    const near = await open(samia);
    const nearApi = caller(SIS, near);
    const girls = riyadh.rows.filter((r) => r[COLUMN.gender] === 'أنثى').length;
    const [list, report, collected, sheets] = [await nearApi('GET', '/students?page_size=100'), await nearApi('GET', '/reports/students'), await nearApi('GET', '/reports/collection'), await nearApi('GET', '/reports/attendance')];
    const whole = { report: await riyadh.api('GET', '/reports/students'), sheets: await riyadh.api('GET', '/reports/attendance') };
    check('موظفة فرع البنات ترى طالباته وحدهن: القائمة والأعداد والتحصيل والحضور', list.total === girls && report.totals.enrolled === girls && report.totals.male === 0 && collected.totals.students === girls && sheets.totals.entries < whole.sheets.totals.entries, `${girls} من ${whole.report.totals.enrolled}`);
    const boy = await codeFrom(nearApi('GET', `/students/${rakan.id}`));
    check('وملف طالب من الفرع الآخر غير موجود لها', boy !== 'ok', boy);
    await near.goto(`${WEB}/students`);
    await near.getByRole('table').waitFor();
    await shot(near, '17-campus-employee-ar', false);
    await near.goto(`${WEB}/reports`);
    await near.waitForTimeout(1200);
    await shot(near, '18-campus-employee-report-ar', false);
    watch(head);
    await head.goto(`${WEB}/documents/settings`);
    await head.waitForTimeout(1000);
    await shot(head, '19-signatories-ar');
    await head.goto(`${WEB}/admissions/setup`);
    await head.waitForTimeout(1000);
    await shot(head, '20-admission-setup-ar');
    await head.goto(`${WEB}/academic`);
    await head.waitForTimeout(1000);
    await shot(head, '21-campuses-ar', false);

  }

  // ------------------------------------------------------------- 7. نقل طالب
  console.log('7) طالب ينتقل من الرياض إلى جدة');
  if (from < 8) {
    const moved = (await riyadh.api('GET', '/students?page_size=100')).items.find((x) => x.id !== rakan.id && x.nationality === 'SA' && x.status === 'enrolled');
    await head.goto(`${WEB}/students/${moved.id}`);
    await head.getByRole('link', { name: 'نقل إلى مدرسة في المجموعة' }).or(head.getByRole('button', { name: 'نقل إلى مدرسة في المجموعة' })).or(head.getByRole('link', { name: 'نقل داخل المجموعة' })).first().click();
    await head.getByRole('heading', { name: 'نقل إلى مدرسة في المجموعة' }).waitFor();
    await choose(head, 'إلى', jeddah.ar);
    await choose(head, 'ولي الأمر الذي طلب النقل', /./);
    await head.getByLabel(/^ملاحظة للمدرسة الأخرى/).fill('ينتقل مع أسرته إلى جدة.');
    await shot(head, '22-move-request-ar');
    await head.getByRole('button', { name: 'أرسل الطلب' }).click();
    await head.getByText(/أُرسل الطلب/).waitFor();
    const away = jeddah.page;
    watch(away);
    await away.goto(`${WEB}/students`);
    await away.getByText(/طلبات نقل من مدارس المجموعة/).waitFor();
    await away.goto(`${WEB}/student-moves`);
    await away.getByRole('link', { name: 'راجع الطلب' }).or(away.getByRole('link', { name: moved.legal_name.ar })).first().click();
    await away.getByRole('button', { name: 'اقبل النقل' }).waitFor();
    await shot(away, '23-move-incoming-ar');
    await away.getByRole('button', { name: 'اقبل النقل' }).click();
    await away.waitForURL(/\/students\/[0-9a-f-]{36}/); // يفتح ملفه الجديد عندها
    await away.getByText('منتظم').first().waitFor();
    await shot(away, '24-move-done-ar');
    const [was, now] = [await riyadh.api('GET', `/students/${moved.id}`), await jeddah.api('GET', `/students/${away.url().split('/').pop()}`)];
    check('انتقل في اللحظة نفسها: خرج من الرياض، وهو في جدة برقم جديد', was.status === 'transferred_out' && now.status === 'enrolled' && now.legal_name.ar === moved.legal_name.ar && now.id !== moved.id, `${was.student_number} ثم ${now.student_number}`);

  }

  // ------------------------------------------------------------- 8. مدرسة تغادر
  console.log('8) الدمام تغادر المجموعة');
  await wait(async () => (await bossApi('GET', '/group/dashboard')).totals.students.enrolled === 2000, 60);
  const tables = psql(`SELECT string_agg(format('%I.%I', table_schema, table_name), ',') FROM information_schema.columns c JOIN information_schema.tables USING (table_schema, table_name) WHERE column_name = 'tenant_id' AND table_type = 'BASE TABLE' AND table_schema IN ('student', 'academic', 'attendance', 'fees', 'einvoice', 'results', 'documents')`).split(',');
  const rowsOf = () => Object.fromEntries(psql(tables.map((t) => `SELECT '${t}', count(*) FROM ${t} WHERE tenant_id = '${dammam.tenant}'`).join(' UNION ALL ')).split('\n').map((l) => l.split('|')));
  const before = rowsOf();
  watch(ops);
  await ops.goto(`${WEB}/ops/groups/${group.tenant}`);
  await ops.getByTestId('group-schools').getByRole('row', { name: new RegExp(dammam.ar) }).getByRole('button', { name: 'أخرجها من المجموعة' }).click();
  await dialog().getByLabel(/^رقم المستند الموقَّع/).fill(`END-${suffix}`);
  await dialog().getByLabel(/^اكتب رمز المدرسة/).fill(dammam.code);
  await shot(ops, '25-ops-leave-ar', false);
  await dialog().getByRole('button', { name: 'أخرجها من المجموعة' }).click();
  await ops.getByText('مدارس خرجت').waitFor();
  await shot(ops, '26-ops-after-leave-ar');
  const after = rowsOf();
  const kept = Object.keys(before).filter((t) => before[t] === after[t]).length;
  check('كل صف من بياناتها باقٍ معها', kept === tables.length, `${tables.length} جدولًا، ${money(sum(Object.values(after), Number))} صف`);
  const gone = await wait(async () => {
    const d = await bossApi('GET', '/group/dashboard');
    return d.schools.length === 2 && d;
  }, 60);
  check('والمجموعة لا ترى إلا مدرستين الآن', gone?.totals.students.enrolled === 1500, `${money(gone?.totals.students.enrolled ?? 0)} طالب`);
  check('ولا يصل مديرها إليها', (await codeFrom(bossApi('GET', '/students', undefined, { 'X-School': dammam.tenant }))) === 'school_unknown');
  watch(boss);
  await boss.goto(`${WEB}/`);
  await boss.getByTestId('group-students').waitFor();
  await shot(boss, '27-group-after-leave-ar');
  const noura = dammam.page;
  watch(noura);
  await noura.goto(`${WEB}/`);
  await noura.getByText('خرجت المدرسة من مجموعتها.').waitFor();
  await shot(noura, '28-left-school-home-ar', false);
  await noura.goto(`${WEB}/subscription`);
  await noura.waitForTimeout(1200);
  await shot(noura, '29-left-school-subscription-ar');
  const working = await dammam.api('POST', '/academic/subjects', { code: 'ROBOT', name: { ar: 'الروبوت', en: 'Robotics' } });
  check('وتعمل كاملة حتى توقّع اشتراكها: 30 يومًا', !!working.id && core(`SELECT state || '|' || (current_period_end - current_period_start) FROM commerce.subscription s JOIN commerce.customer_account a ON a.id = s.customer_account_id JOIN org.tenant t ON t.organization_id = a.organization_id WHERE t.id = '${dammam.tenant}' ORDER BY s.created_at DESC LIMIT 1`) === 'grace|30');

  // ------------------------------------------------------------- فريقنا
  watch(ops);
  await ops.goto(`${WEB}/ops/operators`);
  await ops.getByRole('button', { name: 'ادعُ زميلًا' }).click();
  await dialog().getByLabel(/^الاسم/).first().fill('زميل العرض');
  await dialog().getByLabel(/البريد/).fill(`operator.${suffix}@edu-erp.test`);
  await dialog().getByRole('button', { name: 'أرسل الدعوة' }).click();
  await ops.getByText(`operator.${suffix}@edu-erp.test`).waitFor();
  await shot(ops, '30-operators-ar', false);
  await ops.getByRole('row', { name: new RegExp(`operator.${suffix}`) }).getByRole('button', { name: 'أوقف دخوله' }).click();
  await dialog().getByRole('button', { name: 'أوقف دخوله' }).click();
  await dialog().waitFor({ state: 'hidden' });
  check('فريقنا يضيف زميلًا من الشاشة ويوقفه', true);
  await browser.close();
}

/** هيكل المدرسة: شعبتان لكل صف، بنات في فرعهن وبنون في فرعهم، والرسوم وبيانات المنشأة. */
async function prepare(s) {
  const structure = await s.api('POST', '/academic/structure/template', { stages: null });
  s.stages = structure.stages;
  s.grades = structure.stages.flatMap((x) => x.grades);
  s.year = await s.api('POST', '/academic/years', { code: '2026-2027', starts_on: '2026-08-23', ends_on: '2027-06-24' });
  await s.api('POST', `/academic/years/${s.year.id}/status`, { status: 'open' });
  const capacity = Math.ceil((s.students / s.grades.length / 2) * 1.2);
  await Promise.all(s.grades.map(async (g) => {
    await s.api('POST', '/academic/sections', { grade_id: g.id, code: `${g.code}-1`, capacity, gender: 'girls', campus_unit_id: s.campus.girls });
    await s.api('POST', '/academic/sections', { grade_id: g.id, code: `${g.code}-2`, capacity, gender: 'boys', campus_unit_id: s.campus.boys });
  }));
  const setup = await s.api('GET', `/fees/years/${s.year.id}/setup`);
  const codes = setup.items.map((i) => i.code);
  await s.api('PUT', `/fees/years/${s.year.id}/setup`, { ...setup, approve: true, grades: s.stages.flatMap((x, i) => x.grades.map((g) => ({ grade_id: g.id, amounts: codes.slice(0, 4).map((item_code, j) => ({ item_code, amount: FEES[i][j] })) }))) });
  await s.api('PUT', '/einvoice/seller', { registration_name: `شركة ${s.ar} للتعليم`, vat_number: '399999999900003', commercial_registration: '1010010000', street: 'طريق الملك فهد', building_number: '2322', district: 'المروج', city: 'الرياض', postal_zone: '23333' });
  await s.api('POST', '/einvoice/registration', { otp: '123456' });
  return s;
}

/** استيراد الطلاب من ملف المدرسة. */
async function load(s) {
  const form = new FormData();
  form.append('file', new Blob([writeSheet([HEADERS, ...s.rows])], { type: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet' }), 'students.xlsx');
  const file = await s.api('POST', '/imports/students', form);
  if (file.errors > 0 || file.total !== s.students) throw new Error(`${s.key}: ${file.status} ${file.ready} ${JSON.stringify(file.issues.filter((i) => i.severity === 'error').slice(0, 3))}`);
  await s.api('POST', `/imports/students/${file.id}/commit`);
  await wait(async () => (await s.api('GET', '/students?page_size=1')).total === s.students, 120, 0.5);
}

/** القسط الأول، وتحصيل ثلثيه، وحضور اليوم. */
async function work(s) {
  s.issued = await s.api('GET', `/fees/years/${s.year.id}/issuing/preview?due_on=${DUE}`);
  await s.api('POST', `/fees/years/${s.year.id}/issuing`, { due_on: DUE, invoices: s.issued.invoices, total: s.issued.total });
  await s.page.goto(`${WEB}/collect`);
  await s.page.getByLabel(/^عهدة الفتح/).fill('500');
  await s.page.getByRole('button', { name: 'فتح الخزينة' }).click();
  await s.page.getByText(/مفتوحة منذ/).first().waitFor();
  const bills = [];
  for (let page = 1; ; page++) {
    const { items } = await s.api('GET', `/fees/invoices?year_id=${s.year.id}&page_size=100&page=${page}`);
    bills.push(...items);
    if (items.length < 100) break;
  }
  const payer = new Map(psql(`SELECT id, guardian_profile_id FROM fees.invoice WHERE tenant_id = '${s.tenant}'`).split('\n').map((l) => l.split('|')));
  const paid = bills.filter((_, i) => i % 3 !== 0);
  const { sections } = await s.api('GET', '/attendance/sections');
  await Promise.all([
    ...Array.from({ length: 4 }, async () => {
      for (let b; (b = paid.shift()); ) await s.api('POST', '/fees/payments', { request_id: randomUUID(), guardian_id: payer.get(b.id), amount: b.outstanding, method: 'mada', invoice_id: b.id, reference: null });
    }),
    ...Array.from({ length: 2 }, async () => {
      for (let x; (x = sections.shift()); ) {
        const path = `/attendance/sections/${x.section_id}/days/${today}`;
        const sheet = await s.api('GET', path);
        await s.api('PUT', path, { version: sheet.version, marks: sheet.students.map((p, i) => ({ student_id: p.student_id, status: i % 17 === 7 ? 'absent' : i % 23 === 11 ? 'late' : 'present', minutes_late: i % 17 !== 7 && i % 23 === 11 ? 10 : null })) });
      }
    }),
  ]);
  // مرّ الموعد: من لم يدفع صار متأخرًا. الموعد لا يُعدَّل من النظام، فيُقدَّم في القاعدة
  psql(`SET session_replication_role = replica; UPDATE fees.invoice SET due_on = due_on - 40 WHERE tenant_id = '${s.tenant}'`);
}

main().then(
  () => {
    console.log(failed.length ? `\nفشل ${failed.length}: ${failed.join('؛ ')}` : '\nكل الفحوص نجحت.');
    process.exit(failed.length ? 1 : 0);
  },
  async (e) => {
    await onFailure?.().catch(() => undefined);
    console.error(e);
    process.exit(1);
  },
);
