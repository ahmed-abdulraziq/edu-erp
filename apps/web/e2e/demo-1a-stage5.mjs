// عرض الشريحة 1أ، المرحلة 5، على المنظومة المحلية وفي متصفح حقيقي: الحضور ومساحة المعلم، والفاتورة الختامية.
//   1. مدرسة من 3,000 طالب في فرعين، وفيها شعبة من 40 طالبة لها رائدة فصل.
//   2. المعلمة من متصفح الجوال: تسجّل شعبة الأربعين بأربعة أنواع، فيصل إشعار الغياب إلى جوال ولي الأمر وإلى تطبيقه.
//   3. تعديل اليوم: التصحيح يصل، والحفظ المكرر لا يرسل شيئًا.
//   4. صباح المدرسة: بقية الشعب كلها تُحفظ معًا، ثم شاشات الإدارة وملف الطالبة.
//   5. منسحب درس أشهرًا أكثر مما فُوتر: فاتورة ختامية بالفرق.
// اللقطات في artifacts/1a-stage5/.
//
//   cd apps/web && node e2e/demo-1a-stage5.mjs        (STUDENTS لعدد آخر)
import { execFileSync } from 'node:child_process';
import { randomUUID } from 'node:crypto';
import { chromium } from 'playwright';
import { acceptAndSignIn, apiSignIn, appInEnglish, check, COLUMN, CORE, COUNT, failed, goLive, guardianApp, HEADERS, messagesTo, needsSchoolDay, OPERATOR, pick, post, press, schoolFile, shot, SIS, switchLanguage, tokenOf, useShots, wait, WEB } from './support.mjs';
import { writeSheet } from './xlsx.mjs';

const SHOTS = useShots('1a-stage5');
const SECTION = COLUMN.grade + 1;
const GUARDIAN_NAME = COLUMN.phone - 2;
const NATIONALITY = COLUMN.id + 1;
const DUE = '2026-09-15';
const FEES = [[12000, 400, 600, 350], [15000, 500, 800, 400], [18000, 650, 900, 450], [21000, 800, 1000, 450]];
const today = new Intl.DateTimeFormat('en-CA', { timeZone: 'Asia/Riyadh' }).format(new Date());
const daysAgo = (n) => new Date(Date.parse(today) - n * 86_400_000).toISOString().slice(0, 10);
const round = (n) => Math.round(n * 100) / 100;
const money = (n) => (Number.isInteger(n) ? n.toLocaleString('en') : n.toLocaleString('en', { minimumFractionDigits: 2, maximumFractionDigits: 2 }));
const psql = (sql) => execFileSync('docker', ['exec', 'edu-erp-postgres-1', 'psql', '-U', 'postgres', '-d', 'edu_sis', '-Atc', sql]).toString().trim();
const percentile = (times, p) => [...times].sort((a, b) => a - b)[Math.ceil(times.length * p) - 1];
const attendance = (message) => /^attendance\./.test(message.template);

let onFailure;
const watch = (page) => (onFailure = () => shot(page, 'failed', false));

/** شعبة الخامس الأولى أربعون طالبة: يُكملها من بقية شعب بنات الصف. وفيها ريم، وهي وحيدة أبيها هنا. وعمر سينسحب. */
function shape(rows, grade) {
  const target = `${grade.code}-1`;
  const inGrade = rows.filter((r) => r[COLUMN.grade] === grade.name.ar);
  const missing = 40 - inGrade.filter((r) => r[SECTION] === target).length;
  inGrade.filter((r) => ['3', '5', '7'].some((n) => r[SECTION] === `${grade.code}-${n}`)).slice(0, missing).forEach((r) => (r[SECTION] = target));
  const phones = Map.groupBy(rows, (r) => r[COLUMN.phone]);
  const single = (r) => phones.get(r[COLUMN.phone]).length === 1 && r[NATIONALITY].startsWith('سعودي');
  const reem = inGrade.find((r) => r[SECTION] === target && single(r));
  const omar = inGrade.find((r) => r[SECTION] === `${grade.code}-2` && single(r));
  for (const [row, name, latin, father] of [[reem, 'ريم', 'Reem Alqahtani', 'عبدالله سعد القحطاني'], [omar, 'عمر', 'Omar Alotaibi', 'خالد ناصر العتيبي']]) {
    row[COLUMN.name] = `${name} ${father}`;
    row[COLUMN.name + 1] = latin;
    row[GUARDIAN_NAME] = father;
  }
  return { reem: { name: reem[COLUMN.name], phone: reem[COLUMN.phone] }, omar: { name: omar[COLUMN.name], phone: omar[COLUMN.phone] } };
}

async function main() {
  needsSchoolDay();
  const browser = await chromium.launch({ executablePath: process.env.CHROMIUM_PATH || undefined });
  const desktop = { viewport: { width: 1440, height: 900 }, deviceScaleFactor: 2, locale: 'ar-SA', timezoneId: 'Asia/Riyadh' };
  const phone = { viewport: { width: 390, height: 844 }, deviceScaleFactor: 3, isMobile: true, hasTouch: true, locale: 'ar-SA', timezoneId: 'Asia/Riyadh' };
  const suffix = randomUUID().slice(0, 8);

  // ------------------------------------------------------------- 1. المدرسة
  console.log(`1) مدرسة من ${COUNT} طالب، وشعبة من 40 طالبة`);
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
  await Promise.all(grades.map(async (g) => {
    for (let n = 1; n <= 8; n++) await api('POST', '/academic/sections', { grade_id: g.id, code: `${g.code}-${n}`, capacity: 40, gender: n % 2 ? 'girls' : 'boys', campus_unit_id: n % 2 ? campus.girls : campus.boys });
  }));
  const rows = schoolFile(grades);
  const fifth = grades.find((g) => g.code === 'G5');
  const { reem, omar } = shape(rows, fifth);
  await admin.goto(`${WEB}/students/import`);
  await admin.locator('input[type=file]').first().setInputFiles({ name: 'طلاب.xlsx', mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', buffer: writeSheet([HEADERS, ...rows]) });
  await admin.getByRole('button', { name: /استيراد الطلاب/ }).click({ timeout: 60000 });
  await admin.getByText('استُورد الطلاب').first().waitFor({ timeout: 180000 });

  const teacherEmail = `amal.${suffix}@pilot.test`;
  await post(`${CORE}/staff/invitations`, { email: teacherEmail, display_name: { ar: 'أمل الغامدي', en: 'Amal Alghamdi' }, role: 'teacher', kind: 'teacher' }, await tokenOf(admin));
  const teacher = await (await browser.newContext(phone)).newPage();
  watch(teacher);
  await acceptAndSignIn(teacher, teacherEmail, 'demo-teacher-password');
  const [amal] = await wait(async () => {
    const teachers = await api('GET', '/academic/teachers');
    return teachers.length > 0 && teachers;
  }, 30);
  const teacherId = amal.profile_id ?? amal.id;
  const day = await api('GET', '/attendance/sections');
  const find = (code) => day.sections.find((s) => s.code === code);
  const forty = find('G5-1');
  const subject = (await api('GET', '/academic/subjects'))[0];
  await api('PUT', `/academic/sections/${forty.section_id}/assignments`, { assignments: [{ teacher_profile_id: teacherId, is_homeroom: true }] });
  await api('PUT', `/academic/sections/${find('G5-3').section_id}/assignments`, { assignments: [{ subject_id: subject.id, teacher_profile_id: teacherId, is_homeroom: false }] });
  check('الشعبة من 40 طالبة، ولها رائدة فصل', forty.students === 40, `${money(day.sections.length)} شعبة في المدرسة`);

  // ------------------------------------------------------------- 2. المعلمة على الجوال
  console.log('2) المعلمة تسجّل من متصفح الجوال');
  const app = await guardianApp(browser, phone, reem.phone, watch); // ولي الأمر فاتح التطبيق قبل أن يُسجَّل شيء
  await app.getByText('لم يُسجَّل بعد').or(app.getByLabel(/لم يُسجَّل بعد/)).first().waitFor();
  await shot(app, '01-guardian-before-ar', false);
  watch(teacher);
  await teacher.goto(WEB);
  await teacher.locator(`a[href^="/attendance/"]`).first().waitFor();
  check('مساحة المعلمة شعبتاها وحدهما، ولا قائمة طلاب المدرسة', (await teacher.getByRole('link', { name: /تسجيل الحضور/ }).count()) === 2 && (await teacher.getByRole('link', { name: 'الطلاب', exact: true }).count()) === 0);
  await shot(teacher, '02-teacher-home-ar', false);
  await teacher.locator(`a[href="/attendance/${forty.section_id}"]`).click();
  const row = (name) => teacher.getByRole('group', { name, exact: true });
  await row(reem.name).waitFor();
  const names = (await as(teacher)('GET', `/attendance/sections/${forty.section_id}/days/${today}`)).students.map((s) => s.name.ar);
  const others = names.filter((n, i) => n !== reem.name && names.indexOf(n) === i && names.lastIndexOf(n) === i);
  await row(reem.name).getByRole('button', { name: 'غائبة' }).click();
  await row(others[0]).getByRole('button', { name: 'غائبة' }).click();
  await row(others[1]).getByRole('button', { name: 'متأخرة' }).click();
  await teacher.getByRole('group', { name: `دقائق تأخر ${others[1]}` }).getByText('15', { exact: true }).click();
  await row(others[2]).getByRole('button', { name: 'مستأذنة' }).click();
  await teacher.evaluate(() => window.scrollTo(0, 0));
  await shot(teacher, '03-sheet-ar', false);
  const width = await teacher.evaluate(() => document.documentElement.scrollWidth);
  check('الكشف في عرض الجوال بلا تمرير أفقي', width <= 390, `${width} بكسل`);

  const pressed = Date.now();
  await teacher.getByRole('button', { name: 'حفظ الحضور' }).click();
  await teacher.getByText(/أُرسل إشعار الغياب/).waitFor();
  const saved = Date.now() - pressed;
  check('شعبة الأربعين حُفظت في أقل من ثانيتين، من الضغط إلى التأكيد', saved < 2000, `${saved} م.ث`);
  const sms = await wait(async () => (await messagesTo(reem.phone)).find((m) => m.template === 'attendance.absent'), 20, 0.1);
  check('إشعار الغياب وصل جوال ولي الأمر', sms?.parameters.student === 'ريم', `${((Date.now() - pressed) / 1000).toFixed(1)} ث من ضغط الحفظ`);
  await shot(teacher, '04-sheet-saved-ar', false);
  const events = () => psql(`SELECT coalesce(max(version), 0) FROM attendance.session WHERE tenant_id = '${school.tenant_id}' AND section_id = '${forty.section_id}'`);
  check('جلسة واحدة للشعبة بإصدارها الأول', events() === '1');

  // التطبيق يُحدَّث حين يعود إليه ولي الأمر من الإشعار
  watch(app);
  const resume = async () => {
    await app.evaluate(() => {
      for (const state of ['hidden', 'visible']) {
        Object.defineProperty(document, 'visibilityState', { value: state, configurable: true });
        document.dispatchEvent(new Event('visibilitychange'));
      }
      window.dispatchEvent(new Event('focus'));
    });
  };
  await resume();
  await app.getByLabel(/غائبة/).or(app.getByText(/غائبة/)).first().waitFor({ timeout: 15000 });
  await shot(app, '05-guardian-home-ar', false);
  await app.getByRole('tab', { name: /الحضور/ }).click();
  await app.getByText(/هذا الفصل/).or(app.getByLabel(/هذا الفصل/)).first().waitFor();
  check('التطبيق يعرض غياب اليوم وأيام الفصل', true);

  // ------------------------------------------------------------- 3. تعديل اليوم
  console.log('3) تعديل اليوم');
  watch(teacher);
  const before = (await messagesTo(reem.phone)).filter(attendance).length;
  await row(reem.name).getByRole('button', { name: 'متأخرة' }).click();
  await teacher.getByRole('group', { name: `دقائق تأخر ${reem.name}` }).getByText('20', { exact: true }).click();
  await shot(teacher, '06-sheet-edit-ar', false);
  await teacher.getByRole('button', { name: 'حفظ الحضور' }).click();
  await teacher.getByTestId('sheet-state').filter({ hasText: /حُفظ/ }).waitFor();
  const corrected = await wait(async () => (await messagesTo(reem.phone)).find((m) => m.template === 'attendance.corrected'), 20, 0.1);
  check('التصحيح وصل ولي الأمر', corrected?.parameters.status === 'متأخرة', 'وصلت متأخرة لا غائبة');
  const sheet = await as(teacher)('GET', `/attendance/sections/${forty.section_id}/days/${today}`);
  const again = await as(teacher)('PUT', `/attendance/sections/${forty.section_id}/days/${today}`, { version: sheet.version, marks: sheet.students.map((s) => ({ student_id: s.student_id, status: s.status, minutes_late: s.minutes_late })) });
  await new Promise((r) => setTimeout(r, 1500));
  check('حفظ الكشف نفسه مرة أخرى لا يغيّر الإصدار ولا يرسل شيئًا', again.version === sheet.version && (await messagesTo(reem.phone)).filter(attendance).length === before + 1, `الإصدار ${again.version}`);
  await switchLanguage(teacher);
  await teacher.getByRole('button', { name: 'Save attendance' }).waitFor();
  await teacher.evaluate(() => window.scrollTo(0, 0));
  await shot(teacher, '07-sheet-en', false);
  await teacher.goto(WEB);
  await teacher.getByRole('heading', { name: 'My sections today' }).waitFor();
  await shot(teacher, '08-teacher-home-en', false);
  await switchLanguage(teacher);

  // ------------------------------------------------------------- 4. صباح المدرسة
  console.log('4) بقية الشعب تُحفظ معًا، وشاشات الإدارة');
  watch(admin);
  const student = (await api('GET', `/students?q=${encodeURIComponent(reem.name)}`)).items[0];
  const rest = (await api('GET', '/attendance/sections')).sections.filter((s) => !s.recorded);
  const left = rest.splice(-2); // شعبتان لم تسجّلا بعد
  const reads = [];
  const writes = [];
  const timed = async (list, work) => {
    const s = performance.now();
    const result = await work();
    list.push(performance.now() - s);
    return result;
  };
  const queue = [...rest];
  const morning = Date.now();
  let seed = 7;
  const random = () => (seed = (seed * 48271) % 2147483647) / 2147483647;
  await Promise.all(Array.from({ length: 16 }, async () => {
    for (let s; (s = queue.shift()); ) {
      const path = `/attendance/sections/${s.section_id}/days/${today}`;
      const open = await timed(reads, () => api('GET', path));
      const marks = open.students.map((x) => {
        const r = random();
        const status = r < 0.045 ? 'absent' : r < 0.065 ? 'late' : r < 0.075 ? 'excused' : 'present';
        return { student_id: x.student_id, status, minutes_late: status === 'late' ? 5 + Math.floor(random() * 25) : null };
      });
      await timed(writes, () => api('PUT', path, { version: null, marks }));
    }
  }));
  const took = ((Date.now() - morning) / 1000).toFixed(1);
  check(`${rest.length} شعبة تُحفظ معًا (16 في اللحظة): الحفظ p95 تحت 500 م.ث`, percentile(writes, 0.95) < 500, `p95 ${percentile(writes, 0.95).toFixed(0)} م.ث، والكل في ${took} ث`);
  check('وفتح الكشف p95 تحت 300 م.ث', percentile(reads, 0.95) < 300, `p95 ${percentile(reads, 0.95).toFixed(0)} م.ث`);
  const notices = await wait(async () => {
    const [waiting, sent, bad] = psql(`SELECT count(*) FILTER (WHERE status = 'waiting'), count(*) FILTER (WHERE status = 'sent'), count(*) FILTER (WHERE status = 'failed') FROM attendance.notice WHERE tenant_id = '${school.tenant_id}'`).split('|').map(Number);
    return waiting === 0 && { sent, bad };
  }, 90, 0.25);
  check('كل إشعارات الصباح خرجت', notices?.bad === 0 && notices.sent > 100, `${notices?.sent} إشعارًا في ${((Date.now() - morning) / 1000).toFixed(1)} ث من أول حفظ`);

  // أيام سابقة لشعبة الأربعين، تسجّلها الإدارة، ليظهر الفصل في ملف الطالبة وتطبيق أبيها
  for (let n = 1; n <= 12; n++) {
    const date = daysAgo(n);
    if ([5, 6].includes(new Date(date).getUTCDay())) continue;
    const old = await api('GET', `/attendance/sections/${forty.section_id}/days/${date}`);
    await api('PUT', `/attendance/sections/${forty.section_id}/days/${date}`, { version: old.version, marks: old.students.map((s) => ({ student_id: s.student_id, status: s.student_id === student.id && n >= 9 && n <= 10 ? 'excused' : 'present', minutes_late: null })) });
  }
  await admin.goto(`${WEB}/attendance`);
  await admin.getByTestId('attendance-totals').waitFor();
  await shot(admin, '09-attendance-ar', false);
  await admin.getByText(/لم تسجّل \(2\)/).click();
  await admin.getByText('G5-1').waitFor({ state: 'detached' }).catch(() => undefined);
  check('الشعبتان اللتان لم تسجّلا تظهران بنقرة', (await admin.getByRole('row').count()) === 3, left.map((s) => s.code).join('، '));
  await shot(admin, '10-attendance-missing-ar', false);
  await admin.goto(`${WEB}/students/${student.id}`);
  await admin.getByTestId('student-attendance').waitFor();
  await admin.getByRole('tab', { name: 'الحضور' }).click();
  await admin.getByText('الغياب والتأخر فقط').waitFor();
  await shot(admin, '11-student-attendance-ar');
  await admin.goto(WEB);
  await admin.getByTestId('stat-attendance').filter({ hasText: '%' }).waitFor();
  await shot(admin, '12-home-ar');
  await switchLanguage(admin);
  await admin.getByText('Attendance today').waitFor();
  await shot(admin, '13-home-en');
  await admin.goto(`${WEB}/attendance`);
  await admin.getByTestId('attendance-totals').waitFor();
  await shot(admin, '14-attendance-en', false);
  await switchLanguage(admin);

  watch(app);
  await resume();
  await app.getByLabel(/مستأذنة/).or(app.getByText(/مستأذنة/)).first().waitFor({ timeout: 15000 });
  await wait(async () => (await app.getByText(/متأخرة.*20|20.*متأخرة/).or(app.getByLabel(/متأخرة.*20/)).count()) > 0, 10, 0.2);
  await shot(app, '15-guardian-attendance-ar', false);
  await press(app.getByRole('tab', { name: /الرئيسية/ }));
  await appInEnglish(app);
  await press(app.getByRole('tab', { name: /Attendance/ }));
  await shot(app, '16-guardian-attendance-en', false);

  for (const [label, path] of [['حضور المدرسة اليوم', '/attendance/sections'], ['كشف الأربعين', `/attendance/sections/${forty.section_id}/days/${today}`], ['حضور طالبة', `/students/${student.id}/attendance`]]) {
    const times = [];
    for (let i = 0; i < 20; i++) await timed(times, () => api('GET', path));
    check(`${label}: القراءة p95 تحت 300 م.ث`, percentile(times, 0.95) < 300, `${percentile(times, 0.95).toFixed(0)} م.ث`);
  }

  // ------------------------------------------------------------- 5. الفاتورة الختامية
  console.log('5) منسحب درس أشهرًا أكثر مما فُوتر');
  watch(admin);
  const setup = await api('GET', `/fees/years/${year.id}/setup`);
  const codes = setup.items.map((i) => i.code);
  await api('PUT', `/fees/years/${year.id}/setup`, {
    ...setup, approve: true,
    grades: structure.stages.flatMap((s, i) => s.grades.map((g) => ({ grade_id: g.id, amounts: codes.slice(0, 4).map((item_code, j) => ({ item_code, amount: FEES[i][j] })) }))),
  });
  await api('PUT', '/einvoice/seller', { registration_name: 'شركة النخبة للتعليم الأهلي', vat_number: '399999999900003', commercial_registration: '1010010000', street: 'طريق الملك فهد', building_number: '2322', district: 'الملقا', city: 'الرياض', postal_zone: '13521' });
  const issuing = await api('GET', `/fees/years/${year.id}/issuing/preview?due_on=${DUE}`);
  await api('POST', `/fees/years/${year.id}/issuing`, { due_on: DUE, invoices: issuing.invoices, total: issuing.total });
  const leaver = (await api('GET', `/students?q=${encodeURIComponent(omar.name)}`)).items[0];
  await admin.goto(`${WEB}/students/${leaver.id}/leave?kind=withdraw`);
  await admin.getByRole('radio', { name: /التناسب بالشهر/ }).click();
  await pick(admin, 'السبب', 'انتقال السكن');
  const confirm = admin.getByRole('button', { name: 'تأكيد الانسحاب وإصدار المستندات' });
  await confirm.waitFor();
  const plan = await api('GET', `/students/${leaver.id}/leaving-fees?effective_date=${today}&policy=prorate_credit`);
  // حساب مستقل: أشهر من عشرة على كل بند. القسط الأول 40% من الدراسية والأنشطة، والكتب والزي كاملين
  const [tuition, books, activities, uniform] = FEES[structure.stages.findIndex((s) => s.grades.some((g) => g.id === fifth.id))];
  const share = plan.months / 10;
  const extra = { subtotal: round(tuition * (share - 0.4) + activities * (share - 0.4)), tax: round(activities * (share - 0.4) * 0.15) };
  const back = round((books + uniform) * (1 - share));
  check('المستحق فوق المفوتر على فاتورة ختامية، بحساب مستقل', plan.final_invoice.subtotal === extra.subtotal && plan.final_invoice.tax === extra.tax, `${plan.months} أشهر من 10: ${money(extra.subtotal)} + ضريبة ${money(extra.tax)} = ${money(plan.final_invoice.total)} ر.س`);
  check('وما فُوتر فوق المستحق من كتب وزي على إشعار دائن', plan.credits.length === 1 && plan.credits[0].subtotal === back, `${money(plan.credits[0]?.total)} ر.س`);
  await shot(admin, '17-withdraw-preview-ar');
  await confirm.click();
  await admin.getByText(/وصدرت الفاتورة الختامية/).waitFor();
  await shot(admin, '18-withdraw-done-ar');
  const account = await api('GET', `/fees/accounts/${plan.account.guardian_id}`);
  const final = account.invoices.find((i) => i.is_final);
  check('الفاتورة على حساب ولي الأمر برقم متسلسل', final && /^FEE-\d{4}-\d{6}$/.test(final.number) && account.outstanding === plan.account.outstanding_after, `${final?.number}، والمستحق عليه ${money(account.outstanding)} ر.س`);
  await admin.goto(`${WEB}/invoices/${final.id}`);
  await admin.getByText('فاتورة ختامية').first().waitFor();
  await shot(admin, '19-final-invoice-ar');
  await switchLanguage(admin);
  await admin.getByText('Final invoice').first().waitFor();
  await shot(admin, '20-final-invoice-en');
  const father = await guardianApp(browser, phone, omar.phone, watch);
  await father.getByRole('tab', { name: /الفواتير/ }).click();
  await father.getByRole('button', { name: /فاتورة ختامية/ }).waitFor();
  await shot(father, '21-guardian-final-ar', false);

  await browser.close();
  console.log(`\nاللقطات في ${SHOTS}\ntenant ${school.tenant_id}`);
  console.log(failed.length ? `\nفشل: ${failed.join('، ')}` : '\nالعرض اكتمل.');
  process.exit(failed.length ? 1 : 0);
}

main().catch(async (e) => {
  console.error(e);
  await onFailure?.().catch(() => {});
  process.exit(1);
});
