// عرض الشريحة 1ب، المرحلة 1، على المنظومة المحلية وفي متصفح حقيقي: التقييم والنتائج.
//   1. مدرسة من 3,000 طالب بقالب الوزارة لكل صف، والمدرسة تكمله قبل أول رصد.
//   2. معلمة الرياضيات على الجوال وبملف Excel لشعبة من 40، ولا ترى مادة غيرها.
//   3. الوكيل يعيد بملاحظة ثم يعتمد، والمديرة تنشر. وولي الأمر لا يرى شيئًا قبل النشر.
//   4. نتيجة الفصل للمدرسة كلها، ثم تصحيح بعد النشر.
//   5. الفصل الثاني، والدور الثاني، والتعثر، ثم حساب مستقل لكل نتيجة منشورة (scripts/results-check.py).
//   6. مدرسة على الخطة الأساسية: لا شاشة ولا واجهة برمجية.
// اللقطات في artifacts/1b-stage1/.
//
//   cd apps/web && node e2e/demo-1b-stage1.mjs        (STUDENTS لعدد آخر)
import { spawnSync } from 'node:child_process';
import { randomUUID } from 'node:crypto';
import { writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { chromium } from 'playwright';
import { acceptAndSignIn, apiSignIn, appBack, appInEnglish, check, COLUMN, CORE, COUNT, failed, field, goLive, guardianApp, HEADERS, leave, messagesTo, OPERATOR, post, press, schoolFile, shot, SIS, switchLanguage, tokenOf, useShots, wait, WEB } from './support.mjs';
import { writeSheet } from './xlsx.mjs';

const SHOTS = useShots('1b-stage1');
const SECTION = COLUMN.grade + 1;
const today = new Intl.DateTimeFormat('en-CA', { timeZone: 'Asia/Riyadh' }).format(new Date());
const plus = (days) => new Date(Date.parse(today) + days * 86_400_000).toISOString().slice(0, 10);
const TERMS = [{ code: 'T1', starts_on: plus(-120), ends_on: plus(-15) }, { code: 'T2', starts_on: plus(-14), ends_on: plus(80) }];
const percentile = (times, p) => [...times].sort((a, b) => a - b)[Math.ceil(times.length * p) - 1];
// حصص الأسبوع: مثال لمدرسة العرض، لا خطة الوزارة
const PERIODS = { QUR: 4, ISL: 3, ARA: 6, MAT: 6, SCI: 4, ENG: 4, SOC: 3, DIG: 2, ART: 1, PE: 2, LIF: 1, CRT: 2, PHY: 4, CHE: 4, BIO: 4, ENV: 2, TEC: 3 };

let seed = 20261224;
const random = () => (seed = (seed * 48271) % 2147483647) / 2147483647;
const normal = () => random() + random() + random() - 1.5;

let onFailure;
const watch = (page) => (onFailure = () => shot(page, 'failed', false));

/** عمل كثير في وقت واحد. */
async function each(list, work, width = 12) {
  const queue = [...list];
  await Promise.all(Array.from({ length: width }, async () => {
    while (queue.length > 0) await work(queue.shift());
  }));
}

const times = { open: [], save: [], publish: [], read: [] };
const as = (page) => async (method, path, body, kind) => {
  for (let attempt = 0; ; attempt++) {
    const started = performance.now();
    const response = await fetch(`${SIS}${path}`, { method, headers: { Authorization: `Bearer ${await tokenOf(page)}`, ...(body ? { 'Content-Type': 'application/json' } : {}) }, body: body && JSON.stringify(body) });
    if (response.status === 401 && attempt === 0) {
      await renew(page);
      continue;
    }
    if (!response.ok) throw Object.assign(new Error(`${method} ${path}: ${response.status} ${await response.text()}`), { status: response.status });
    const value = await response.json();
    if (kind) times[kind].push(performance.now() - started);
    return value;
  }
};
const renewing = new Map();
/** انتهى رمز الدخول (10 دقائق): البوابة تجدده بنفسها حين تُفتح. */
const renew = (page) => {
  if (!renewing.has(page)) renewing.set(page, page.reload().then(() => page.getByTestId('school-name').waitFor()).finally(() => renewing.delete(page)));
  return renewing.get(page);
};
const status = (promise) => promise.then(() => 200, (e) => e.status);

/** شعبة الخامس الأولى أربعون طالبة، وفيها ريم: وحيدة أبيها. */
function shape(rows, grade) {
  const target = `${grade.code}-1`;
  const inGrade = rows.filter((r) => r[COLUMN.grade] === grade.name.ar);
  const missing = 40 - inGrade.filter((r) => r[SECTION] === target).length;
  inGrade.filter((r) => ['7', '5', '3'].some((n) => r[SECTION] === `${grade.code}-${n}`)).sort((a, b) => b[SECTION].localeCompare(a[SECTION])).slice(0, missing).forEach((r) => (r[SECTION] = target));
  const phones = Map.groupBy(rows, (r) => r[COLUMN.phone]);
  const reem = inGrade.find((r) => r[SECTION] === target && phones.get(r[COLUMN.phone]).length === 1);
  reem[COLUMN.name] = 'ريم عبدالله سعد القحطاني';
  reem[COLUMN.name + 1] = 'Reem Alqahtani';
  reem[COLUMN.phone - 2] = 'عبدالله سعد القحطاني';
  return { name: reem[COLUMN.name], phone: reem[COLUMN.phone] };
}

const LEVELS = ['not_met', 'proficient', 'advanced', 'distinguished'];
/** درجات طالب في خانات كشف: قدرته، ويوم المادة، وغياب قليل. من انقطع عن الفصل كله بعذر فكل خاناته عذر. */
function marksOf(student, sheet, term) {
  const items = sheet.items.filter((i) => i.part === sheet.part);
  const away = student.away === term;
  let level = Math.min(0.99, Math.max(0.08, student.ability + normal() * 0.22));
  return items.map((i, n) => {
    const mark = { student_id: student.id, item_id: i.item_id, score: null, absence: null, level: null, note: null };
    if (sheet.model === 'levels') return { ...mark, level: away ? 'proficient' : LEVELS[Math.min(3, Math.floor(level * 4))], note: level < 0.25 ? 'يحتاج مراجعة ما لم يتقنه مع المعلم' : null };
    const chance = random();
    if (away) return { ...mark, absence: 'excused' };
    if (i.component === 'final' && chance < 0.02) return { ...mark, absence: chance < 0.012 ? 'excused' : 'absent' };
    if (i.component === 'tests' && n === 1 && sheet.part === 'mid' && chance < 0.03) return { ...mark, absence: chance < 0.02 ? 'excused' : 'absent' };
    if (i.component === 'final' && chance > 0.975) level = 0.05 + random() * 0.2; // درس العام وأخفق في النهائي
    return { ...mark, score: Math.min(i.max, Math.max(0, Math.round((level + normal() * 0.08) * i.max * 4) / 4)) };
  });
}

async function main() {
  const browser = await chromium.launch({ executablePath: process.env.CHROMIUM_PATH || undefined });
  const desktop = { viewport: { width: 1440, height: 900 }, deviceScaleFactor: 2, locale: 'ar-SA', timezoneId: 'Asia/Riyadh' };
  const phone = { viewport: { width: 390, height: 844 }, deviceScaleFactor: 3, isMobile: true, hasTouch: true, locale: 'ar-SA', timezoneId: 'Asia/Riyadh' };
  const suffix = randomUUID().slice(0, 8);
  const began = Date.now();

  // ------------------------------------------------------------- 1. المدرسة والقالب
  console.log(`1) مدرسة من ${COUNT} طالب، وقالب الوزارة`);
  const op = await apiSignIn(OPERATOR.login, OPERATOR.password, 'ops-console');
  const open = async (code, plan) => {
    const school = await post(`${CORE}/ops/schools`, {
      name: { ar: `مدارس النخبة الأهلية ${suffix}`, en: `Al-Nukhba Schools ${suffix}` }, short_code: `${code}-${suffix}`,
      campuses: [{ code: 'girls', name: { ar: 'فرع البنات', en: 'Girls campus' } }, { code: 'boys', name: { ar: 'فرع البنين', en: 'Boys campus' } }],
    }, op);
    await post(`${CORE}/ops/schools/${school.tenant_id}/trial`, { plan, committed_quantity: COUNT }, op);
    if (plan === 'sis-complete') await goLive(school.tenant_id, op, COUNT);
    const email = `${code}.${suffix}@pilot.test`;
    await post(`${CORE}/ops/schools/${school.tenant_id}/admins`, { email, display_name: { ar: 'منى الشهري', en: 'Mona Alshehri' } }, op);
    const page = await (await browser.newContext(desktop)).newPage();
    watch(page);
    await acceptAndSignIn(page, email, 'demo-admin-password');
    return { school, page };
  };
  const { school, page: admin } = await open('nukhba', 'sis-complete');
  const campus = Object.fromEntries(school.campuses.map((c) => [c.code, c.id]));
  const api = as(admin);
  const structure = await api('POST', '/academic/structure/template', { stages: null });
  const grades = structure.stages.flatMap((s) => s.grades);
  const number = Object.fromEntries(grades.map((g) => [g.id, /^G\d+$/.test(g.code) ? Number(g.code.slice(1)) : 0]));
  const year = await api('POST', '/academic/years', { code: '2026-2027', starts_on: TERMS[0].starts_on, ends_on: TERMS[1].ends_on, terms: TERMS });
  await api('POST', `/academic/years/${year.id}/status`, { status: 'open' });
  await each(grades, async (g) => {
    for (let n = 1; n <= 8; n++) await api('POST', '/academic/sections', { grade_id: g.id, code: `${g.code}-${n}`, capacity: 40, gender: n % 2 ? 'girls' : 'boys', campus_unit_id: n % 2 ? campus.girls : campus.boys });
  });
  const taught = grades.filter((g) => number[g.id] > 0);
  const rows = schoolFile(taught);
  const reem = shape(rows, grades.find((g) => g.code === 'G5'));
  await admin.goto(`${WEB}/students/import`);
  await admin.locator('input[type=file]').first().setInputFiles({ name: 'طلاب.xlsx', mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', buffer: writeSheet([HEADERS, ...rows]) });
  await admin.getByRole('button', { name: /استيراد الطلاب/ }).click({ timeout: 60000 });
  await admin.getByText('استُورد الطلاب').first().waitFor({ timeout: 180000 });

  await admin.goto(`${WEB}/results/template`);
  await admin.getByRole('button', { name: 'تطبيق قالب الوزارة' }).click();
  await admin.getByText(/طُبق القالب على/).waitFor();
  const templates = await api('GET', '/assessment/template');
  const terms = Object.fromEntries(templates.terms.map((t) => [t.code, t.id]));
  const subjects = await api('GET', '/academic/subjects');
  const code = Object.fromEntries(subjects.map((s) => [s.id, s.code]));
  const plans = {};
  await each(taught.flatMap((g) => Object.keys(terms).map((t) => [g, t])), async ([g, t]) => {
    const path = `/assessment/template/${terms[t]}/${g.id}`;
    const { rules, subjects: list } = await api('GET', path);
    const saved = await api('PUT', path, { ...rules, subjects: list.map((s) => ({ ...s, weekly_periods: PERIODS[code[s.subject_id]] })) });
    for (const s of saved.subjects) plans[`${g.id}/${s.subject_id}/${t}`] = s;
  });
  const fifth = grades.find((g) => g.code === 'G5');
  await admin.goto(`${WEB}/results/template?grade=${fifth.id}&term=${terms.T1}`);
  await admin.getByTestId('template').waitFor();
  await shot(admin, '01-template-ar');
  await admin.goto(`${WEB}/results/template?grade=${grades.find((g) => g.code === 'G11').id}&term=${terms.T1}`);
  await admin.getByTestId('template').waitFor();
  await switchLanguage(admin);
  await admin.getByText('Extended', { exact: true }).waitFor();
  await shot(admin, '02-template-secondary-en');
  await switchLanguage(admin);
  const totals = Object.values(plans).filter((p) => p.model !== 'levels').every((p) => p.tasks_max + p.tests_max + p.final_max === 100);
  check('قالب لكل صف وفصل، ومجموع كل مادة 100', totals && Object.keys(plans).length > 200, `${Object.keys(plans).length} قالب مادة في 12 صفًا وفصلين`);

  // ------------------------------------------------------------- الموظفون
  const invite = async (who, name, role, kind, options) => {
    const email = `${who}.${suffix}@pilot.test`;
    await post(`${CORE}/staff/invitations`, { email, display_name: name, role, kind }, await tokenOf(admin));
    const page = await (await browser.newContext(options)).newPage();
    watch(page);
    await acceptAndSignIn(page, email, 'demo-staff-password');
    return page;
  };
  const teacher = await invite('amal', { ar: 'أمل الغامدي', en: 'Amal Alghamdi' }, 'teacher', 'teacher', phone);
  const deputy = await invite('huda', { ar: 'هدى العمري', en: 'Huda Alamri' }, 'deputy', 'staff', desktop);
  const others = await invite('team', { ar: 'فريق المعلمين', en: 'Teaching team' }, 'teacher', 'teacher', desktop);
  const profiles = await wait(async () => {
    const list = await api('GET', '/academic/teachers');
    return list.length === 2 && list;
  }, 30);
  const profile = (ar) => profiles.find((p) => (p.name ?? p.display_name).ar === ar).profile_id ?? profiles.find((p) => (p.name ?? p.display_name).ar === ar).id;
  const [amal, team] = [profile('أمل الغامدي'), profile('فريق المعلمين')];
  const overview = await api('GET', `/assessment/overview?term_id=${terms.T1}`);
  const sections = overview.sections.filter((s) => s.students > 0);
  const forty = sections.find((s) => s.code === 'G5-1');
  const math = subjects.find((s) => s.code === 'MAT').id;
  await each(sections, (s) => api('PUT', `/academic/sections/${s.section_id}/assignments`, {
    assignments: s.subjects.map((x) => ({ subject_id: x.subject_id, teacher_profile_id: ['G5-1', 'G5-3'].includes(s.code) && x.subject_id === math ? amal : team, is_homeroom: false })),
  }));

  // ما يُرصد يُكتب هنا كما أُرسل، ويقرؤه البرنامج المستقل
  const entered = { codes: code, students: {} };
  const people = {};
  const planOf = (g, s, t) => plans[`${g}/${s}/${t}`];
  for (const s of sections) people[s.section_id] = [];

  const [asTeacher, asDeputy, asTeam] = [as(teacher), as(deputy), as(others)];
  const sheetPath = async (section, term, subject, part) => {
    const all = await api('GET', `/assessment/overview?term_id=${terms[term]}`);
    return `/assessment/sheets/${section.section_id}/${all.sections.find((s) => s.section_id === section.section_id).subjects.find((s) => s.subject_id === subject).plan_id}/${part}`;
  };
  const learn = (section, sheet) => {
    if (people[section.section_id].length > 0) return;
    people[section.section_id] = sheet.students.map((s) => {
      const chance = random();
      const student = { id: s.student_id, name: s.name.ar, ability: s.name.ar === reem.name ? 0.93 : Math.min(0.97, 0.74 + normal() * 0.3), away: chance < 0.004 ? 'T1' : chance < 0.008 ? 'T2' : null };
      if (s.name.ar === reem.name) student.away = null;
      entered.students[s.student_id] = { grade: number[section.grade_id], terms: { T1: { absent_days: 0, conduct: 80, subjects: {} }, T2: { absent_days: 0, conduct: 80, subjects: {} } }, second: { T1: { T1: {}, T2: {} }, T2: { T1: {}, T2: {} } }, carry: { T1: {}, T2: {} } };
      return student;
    });
  };
  const remember = (section, term, sheet, marks) => {
    const plan = planOf(section.grade_id, sheet.subject_id, term);
    const item = Object.fromEntries(sheet.items.map((i) => [i.item_id, i]));
    for (const m of marks) {
      const mine = (entered.students[m.student_id].terms[term].subjects[code[sheet.subject_id]] ??= { model: plan.model, extended: plan.is_extended, periods: plan.weekly_periods, max: { tasks: plan.tasks_max, tests: plan.tests_max, final: plan.final_max }, marks: [] });
      if (plan.model !== 'levels') mine.marks.push([item[m.item_id].component, item[m.item_id].max, m.absence ?? m.score]);
    }
  };
  /** معلم يرصد كشفًا ويرفعه، والوكيل يعتمده. */
  const fill = async (section, term, plan, subject, part) => {
    const mine = ['G5-1', 'G5-3'].includes(section.code) && subject === math ? asTeacher : asTeam;
    const path = `/assessment/sheets/${section.section_id}/${plan}/${part}`;
    const sheet = await mine('GET', path, undefined, 'open');
    if (sheet.status === 'approved') return;
    learn(section, sheet);
    const marks = people[section.section_id].flatMap((s) => marksOf(s, sheet, term));
    // نهائي ريم يُصحَّح بعد النشر بدرجة أعلى، فلا يبدأ من الدرجة الكاملة
    const finals = sheet.items.find((i) => i.component === 'final');
    const hers = marks.find((m) => m.item_id === finals?.item_id && m.score === finals.max && people[section.section_id].find((s) => s.id === m.student_id).name === reem.name);
    if (hers) hers.score -= 1;
    const { version } = await mine('PUT', path, { version: sheet.version, marks }, 'save');
    remember(section, term, sheet, marks);
    await mine('POST', `${path}/submit`, { version });
    await asDeputy('POST', `${path}/approve`, { version });
  };
  const fillAll = async (term, part) => {
    const all = (await api('GET', `/assessment/overview?term_id=${terms[term]}`)).sections;
    // شعبة بعد شعبة داخل الصف الواحد من العمل، والشعب معًا
    await each(all.filter((s) => s.students > 0), async (s) => {
      for (const x of s.subjects) if (part === 'end' || x.mid) await fill(s, term, x.plan_id, x.subject_id, part);
    });
  };

  // ------------------------------------------------------------- 2. المعلمة
  console.log('2) المعلمة على الجوال، وبملف Excel');
  await fill(forty, 'T1', forty.subjects.find((s) => code[s.subject_id] === 'QUR').plan_id, subjects.find((s) => s.code === 'QUR').id, 'mid'); // يعرّف طالبات الشعبة
  const midPath = await sheetPath(forty, 'T1', math, 'mid');
  watch(teacher);
  await teacher.goto(`${WEB}/results?term=${terms.T1}`);
  await teacher.getByRole('group', { name: /الرياضيات/ }).first().waitFor();
  const cards = await teacher.getByRole('main').getByRole('group').allInnerTexts();
  const seen = (await asTeacher('GET', `/assessment/overview?term_id=${terms.T1}`)).sections.flatMap((s) => s.subjects.map((x) => `${s.code}/${code[x.subject_id]}`));
  check('المعلمة ترى مادتها في شعبتيها وحدهما', seen.sort().join() === 'G5-1/MAT,G5-3/MAT' && cards.filter((c) => c.includes('الرياضيات')).length === 2, seen.join('، '));
  const social = (await sheetPath(forty, 'T1', subjects.find((s) => s.code === 'SOC').id, 'mid'));
  check('وكشف مادة غيرها في شعبتها نفسها لا يُفتح ولو عُرف عنوانه', (await status(asTeacher('GET', social))) === 404);
  await shot(teacher, '03-teacher-subjects-ar', false);

  const sheet = await asTeacher('GET', midPath);
  const roster = people[forty.section_id];
  const marks = roster.flatMap((s) => marksOf(s, sheet, 'T1')).map((m) => (m.absence === 'excused' && m.student_id === roster[0].id ? { ...m, absence: null, score: 10 } : m));
  const [first, second] = sheet.items.filter((i) => i.part === 'mid');
  const cell = (item, name) => teacher.getByLabel(`${item.name.ar} · ${name}`, { exact: true }).filter({ visible: true }).first();
  await teacher.goto(`${WEB}/results/sheets/${midPath.split('/').slice(3).join('/')}`);
  const order = (await asTeacher('GET', midPath)).students.map((s) => s.name.ar);
  const single = order.filter((n) => order.indexOf(n) === order.lastIndexOf(n));
  const saved = teacher.waitForResponse((r) => r.request().method() === 'PUT' && r.url().includes('/assessment/sheets/') && r.ok());
  await cell(first, single[0]).fill('18.5');
  const column = (item) => teacher.getByRole('button', { name: new RegExp(`^${item.name.ar}`) }).click(); // على الجوال خانة واحدة في المرة
  await column(second);
  await cell(second, single[0]).fill('17');
  await column(first);
  await cell(first, single[1]).fill('25'); // أكبر من نهاية الخانة
  await teacher.getByText('صحح الخانات الحمراء ليُحفظ الكشف').waitFor();
  await shot(teacher, '04-sheet-phone-invalid-ar', false);
  await cell(first, single[1]).fill('16');
  await column(second);
  await cell(second, single[1]).fill('غ');
  await saved;
  await teacher.getByTestId('sheet-state').filter({ hasText: /حُفظ تلقائيًا/ }).waitFor();
  await shot(teacher, '05-sheet-phone-ar', false);
  const width = await teacher.evaluate(() => document.documentElement.scrollWidth);
  check('الكشف في عرض الجوال بلا تمرير أفقي', width <= 390, `${width} بكسل`);
  await switchLanguage(teacher);
  await teacher.getByRole('button', { name: 'Submit for approval' }).or(teacher.getByText(/saved automatically/i)).first().waitFor();
  await shot(teacher, '06-sheet-phone-en', false);
  await switchLanguage(teacher);

  // الملف: كما تنزّله المعلمة وتملؤه، وتُرفع الشعبة كلها بضغطة
  await teacher.setViewportSize({ width: 1280, height: 860 });
  const students = (await asTeacher('GET', midPath)).students;
  const wanted = Map.groupBy(marks, (m) => m.student_id);
  const shown = (m) => (m.absence === 'absent' ? 'غ' : m.absence === 'excused' ? 'ع' : String(m.score));
  const table = [['رقم الطالب', 'الاسم', ...[first, second].map((i) => `${i.name.ar} (من ${i.max})`)],
    ...students.map((s) => [s.student_number, s.name.ar, ...[first, second].map((i) => shown(wanted.get(s.student_id).find((m) => m.item_id === i.item_id)))])];
  const bulk = teacher.waitForResponse((r) => r.request().method() === 'PUT' && r.url().includes('/assessment/sheets/') && r.ok());
  await teacher.locator('input[type=file]').first().setInputFiles({ name: 'كشف.xlsx', mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', buffer: writeSheet(table) });
  await teacher.getByText(/وُضعت درجات 40/).waitFor();

  const timing = (await bulk).request();
  await teacher.getByTestId('sheet-state').filter({ hasText: /حُفظ تلقائيًا/ }).waitFor();
  const took = timing.timing().responseEnd;
  check('شعبة من 40 طالبة رُصدت من ملف Excel وحُفظت في أقل من ثانيتين', students.length === 40 && took < 2000, `${took.toFixed(0)} م.ث للحفظ`);
  await shot(teacher, '07-sheet-excel-ar', false);
  await teacher.getByRole('button', { name: 'رفع للاعتماد' }).click();
  await teacher.getByText(/رُفع للاعتماد/).first().waitFor();

  // ------------------------------------------------------------- 3. المراجعة والنشر
  console.log('3) الوكيل يعيد ثم يعتمد، والمديرة تنشر');
  watch(deputy);
  const matrix = async (page, term, grade, kind) => {
    await page.goto(`${WEB}/results?term=${terms[term]}&grade=${grade.id}&kind=${kind}`);
    await page.getByRole('button', { name: /G5-1 · الرياضيات|G5-1 · Math/ }).waitFor();
  };
  await matrix(deputy, 'T1', fifth, 'mid');
  await deputy.getByRole('button', { name: /G5-1 · الرياضيات/ }).click();
  const panel = deputy.getByRole('region', { name: /الرياضيات/ });
  await panel.getByTestId('distribution').waitFor();
  await shot(deputy, '08-review-ar');
  await panel.getByLabel('ملاحظة للمعلم عند الإعادة').fill('راجعي درجة الاختبار القصير الأول للطالبة الغائبة، فلها عذر مسجل.');
  await panel.getByRole('button', { name: 'إعادة بملاحظة' }).click();
  await deputy.getByText(/أُعيد كشف الرياضيات/).waitFor();
  watch(teacher);
  await teacher.setViewportSize(phone.viewport);
  await teacher.reload();
  await teacher.getByText(/أعادها هدى العمري/).waitFor();
  await shot(teacher, '09-returned-ar', false);
  // الخانة التي طلبها الوكيل: غياب بلا عذر يصير بعذر
  const entriesNow = (await asTeacher('GET', midPath)).students;
  const absent = entriesNow.find((s) => s.cells.some((c) => c.item_id === second.item_id && c.absence === 'absent')) ?? entriesNow.find((s) => s.student_id !== roster.find((r) => r.name === reem.name).id);
  if (single.includes(absent.name.ar)) {
    const again = teacher.waitForResponse((r) => r.request().method() === 'PUT' && r.ok());
    await column(second);
    await cell(second, absent.name.ar).fill('ع');
    await again;
    await teacher.getByTestId('sheet-state').filter({ hasText: /حُفظ تلقائيًا/ }).waitFor();
    Object.assign(marks.find((m) => m.student_id === absent.student_id && m.item_id === second.item_id), { score: null, absence: 'excused' });
  }
  await teacher.getByRole('button', { name: 'رفع للاعتماد' }).click();
  await teacher.getByText(/رُفع للاعتماد/).first().waitFor();
  remember(forty, 'T1', sheet, marks);
  watch(deputy);
  await deputy.reload();
  await deputy.getByRole('button', { name: /G5-1 · الرياضيات/ }).click();
  await panel.getByRole('button', { name: 'اعتماد', exact: true }).click();
  await deputy.getByText(/اعتُمد كشف الرياضيات/).waitFor();
  const stored = (await asDeputy('GET', midPath)).students.flatMap((s) => s.cells.map((c) => `${s.student_id}/${c.item_id}/${c.score}/${c.absence}`)).sort().join();
  check('ما اعتُمد هو ما رُصد، خانة خانة', stored === marks.map((m) => `${m.student_id}/${m.item_id}/${m.score}/${m.absence}`).sort().join(), `${marks.length} خانة`);
  check('والمعتمد لا تغيّره المعلمة', (await status(asTeacher('PUT', midPath, { version: 99, marks: marks.map((m) => (m.score === null ? m : { ...m, score: 1 })) }))) === 409);

  const app = await guardianApp(browser, phone, reem.phone, watch);
  const me = roster.find((r) => r.name === reem.name);
  await fillAll('T1', 'mid');
  await press(app.getByRole('tab', { name: /الرئيسية/ }));
  check('كل كشوف المدرسة معتمدة، ولا شيء عند ولي الأمر قبل النشر', (await app.getByRole('button', { name: /النتائج:/ }).count()) === 0);
  await shot(app, '10-guardian-before-ar', false);
  const publish = (s, term, kind) => api('POST', `/assessment/sections/${s.section_id}/terms/${terms[term]}/publish`, { kind }, 'publish');
  watch(admin);
  await admin.goto(`${WEB}/results/sections/${forty.section_id}/${terms.T1}/mid`);
  await admin.getByRole('button', { name: 'نشر النتيجة' }).first().click();
  await admin.getByRole('dialog').getByRole('button', { name: 'نشر النتيجة' }).click();
  await admin.getByText('نُشرت النتيجة ووصل الإشعار لأولياء الأمور.').waitFor();
  await each(sections.filter((s) => s !== forty), (s) => publish(s, 'T1', 'mid'), 6);
  console.log(`   ${times.save.length} كشفًا رُصدت واعتُمدت، بعد ${((Date.now() - began) / 1000).toFixed(0)} ث من البداية`);

  // ------------------------------------------------------------- 4. نتيجة الفصل
  console.log('4) نتيجة الفصل الأول');
  await fillAll('T1', 'end');
  // المواظبة من الحضور: خمسة أيام مسجلة، والسلوك من الوكيل
  const attendance = async (term, days) => each(sections.flatMap((s) => days.map((d) => [s, d])), async ([s, d]) => {
    const path = `/attendance/sections/${s.section_id}/days/${d}`;
    const { version, students: list } = await api('GET', path);
    const day = list.map((x) => {
      const chance = random();
      const mark = x.student_id === me.id ? 'present' : chance < 0.06 ? 'absent' : chance < 0.09 ? 'excused' : 'present';
      if (mark === 'absent') entered.students[x.student_id].terms[term].absent_days++;
      return { student_id: x.student_id, status: mark, minutes_late: null };
    });
    await api('PUT', path, { version, marks: day });
  });
  const school5 = (from, count) => Array.from({ length: 20 }, (_, i) => plus(from + i)).filter((d) => ![5, 6].includes(new Date(d).getUTCDay())).slice(0, count);
  await attendance('T1', school5(-60, 5));
  const conduct = (term) => each(sections, async (s) => {
    const list = people[s.section_id].map((x) => {
      const positive = random() < 0.85 ? 80 : 60 + Math.floor(random() * 20);
      const distinguished = x.id === me.id ? 18 : Math.floor(random() * 21);
      entered.students[x.id].terms[term].conduct = positive + distinguished;
      return { student_id: x.id, positive, distinguished, note: null };
    });
    await asDeputy('PUT', `/assessment/sections/${s.section_id}/terms/${terms[term]}/conduct`, { students: list });
  });
  await conduct('T1');
  watch(deputy);
  await deputy.goto(`${WEB}/results/conduct/${forty.section_id}/${terms.T1}`);
  await deputy.getByTestId('conduct').waitFor();
  await shot(deputy, '11-conduct-ar', false);
  await matrix(admin, 'T1', fifth, 'end');
  await shot(admin, '12-results-matrix-ar');
  await switchLanguage(admin);
  await admin.getByRole('button', { name: /Publish what is ready/ }).waitFor();
  await shot(admin, '13-results-matrix-en');
  await switchLanguage(admin);
  await admin.goto(`${WEB}/results/sections/${forty.section_id}/${terms.T1}/end`);
  await admin.getByTestId('section-results').waitFor();
  await shot(admin, '14-section-result-ar', false);
  const pressed = Date.now();
  await matrix(admin, 'T1', fifth, 'end');
  await admin.getByRole('button', { name: /نشر الجاهز/ }).click();
  await admin.getByRole('dialog').getByRole('button', { name: 'نشر النتيجة' }).click();
  await admin.getByText(`نُشرت ${sections.filter((s) => s.grade_id === fifth.id).length} شعبة`).waitFor({ timeout: 30000 });
  const sms = await wait(async () => (await messagesTo(reem.phone)).find((m) => m.template === 'results.term'), 60, 0.2);
  const text = JSON.stringify(sms?.parameters ?? { score: 0 });
  check('إشعار النتيجة وصل جوال ولي الأمر بلا درجة', sms && !/\d/.test(text.replace(suffix, '').replace(suffix, '').replace(/[0-9a-f]{8}-[0-9a-f-]{27}/g, '')), `بعد ${((Date.now() - pressed) / 1000).toFixed(1)} ث من فتح صفحة النشر`);
  watch(app);
  await app.reload();
  await app.locator('flt-semantics-placeholder').waitFor({ state: 'attached', timeout: 30000 });
  await app.evaluate(() => document.querySelector('flt-semantics-placeholder').click());
  await app.getByRole('button', { name: /النتائج:/ }).first().waitFor({ timeout: 20000 });
  await shot(app, '15-guardian-home-ar', false);
  await press(app.getByRole('button', { name: /النتائج:/ }));
  await app.getByText(/معدل/).or(app.getByLabel(/معدل/)).first().waitFor();
  await app.waitForTimeout(500);
  await shot(app, '16-guardian-result-ar', false);
  check('ولي الأمر يفتح نتيجة ابنته بعد النشر', true);
  await appBack(app);
  await appInEnglish(app);
  await press(app.getByRole('button', { name: /Results:/ }));
  await app.getByText(/average/i).or(app.getByLabel(/average/i)).first().waitFor();
  await app.waitForTimeout(500);
  await shot(app, '17-guardian-result-en', false);
  await each(sections.filter((s) => s.grade_id !== fifth.id), (s) => publish(s, 'T1', 'end'), 6);

  // تصحيح بعد النشر: يُرفع بسببه، ولا يُخفض
  const endPath = await sheetPath(forty, 'T1', math, 'end');
  const endSheet = await api('GET', endPath);
  const final = endSheet.items.find((i) => i.component === 'final');
  const mine = endSheet.students.find((s) => s.student_id === me.id).cells.find((c) => c.item_id === final.item_id);
  const higher = Math.min(final.max, mine.score + 1);
  const correct = (score) => api('POST', `${endPath.slice(0, -4)}/corrections`, { student_id: me.id, item_id: final.item_id, score, absence: null, level: null, note: null, reason: 'خطأ في جمع أسئلة الورقة' });
  check('بعد النشر لا تُخفض درجة', (await status(correct(mine.score - 1))) === 409);
  watch(admin);
  await admin.goto(`${WEB}/results/sheets/${endPath.split('/').slice(3).join('/')}`);
  await admin.getByRole('button', { name: new RegExp(`تصحيح درجة: ${final.name.ar} · ${reem.name}`) }).click();
  await admin.getByRole('dialog').getByLabel(field('الدرجة الجديدة')).fill(String(higher));
  await admin.getByRole('dialog').getByLabel(field('السبب')).fill('خطأ في جمع أسئلة الورقة');
  await shot(admin, '18-correct-ar', false);
  await admin.getByRole('dialog').getByRole('button', { name: 'حفظ التصحيح' }).click();
  await admin.getByRole('dialog').waitFor({ state: 'detached' });
  entered.students[me.id].terms.T1.subjects.MAT.marks.find((m) => m[0] === 'final')[2] = higher;
  const notice = await wait(async () => (await messagesTo(reem.phone)).find((m) => m.template === 'results.corrected'), 30, 0.2);
  check('والرفع بسبب مسجل يغيّر المنشور ويصل ولي الأمر', Boolean(notice), `النهائي من ${mine.score} إلى ${higher}`);

  // ------------------------------------------------------------- 5. العام كله
  console.log('5) الدور الثاني والفصل الثاني والتعثر');
  const resit = async (term, round) => {
    const list = await asTeam('GET', `/assessment/retakes?term_id=${terms[term]}&round=${round}`);
    const hers = await asTeacher('GET', `/assessment/retakes?term_id=${terms[term]}&round=${round}`);
    for (const [who, items] of [[asTeam, list.filter((r) => r.mine)], [asTeacher, hers.filter((r) => r.mine)]]) {
      const byName = Object.fromEntries(subjects.map((s) => [s.name.ar, s.code]));
      const results = items.map((r) => {
        const absent = random() < 0.05;
        const score = absent ? null : Math.round(r.out_of * Math.min(1, 0.35 + random() * 0.6) * 4) / 4;
        const student = entered.students[r.student_id];
        (round === 'second' ? student.second[term][r.term_code] : student.carry[r.term_code])[byName[r.subject.ar]] = score;
        return { retake_id: r.retake_id, score, is_absent: absent };
      });
      await each(Array.from({ length: Math.ceil(results.length / 200) }, (_, i) => results.slice(i * 200, i * 200 + 200)), (part) => who('PUT', '/assessment/retakes', { marks: part }), 4);
    }
    const all = [...new Map([...list, ...hers].map((r) => [r.retake_id, r])).values()];
    return all;
  };
  const approveAndPublish = async (term, round, list) => {
    await each(Array.from({ length: Math.ceil(list.length / 200) }, (_, i) => list.slice(i * 200, i * 200 + 200)), (part) => asDeputy('POST', '/assessment/retakes/review', { retake_ids: part.map((r) => r.retake_id), approve: true, note: null }), 4);
    await each([...new Set(list.map((r) => r.section_id))].map((id) => ({ section_id: id })), (s) => publish(s, term, round), 6);
  };
  await approveAndPublish('T1', 'second', await resit('T1', 'second'));
  await fillAll('T2', 'mid');
  await fillAll('T2', 'end');
  await attendance('T2', school5(-13, 2));
  await conduct('T2');
  await each(sections, (s) => publish(s, 'T2', 'end'), 6);
  const retakes = await resit('T2', 'second');
  watch(deputy);
  await deputy.goto(`${WEB}/results/retakes?term=${terms.T2}`);
  await deputy.getByRole('region', { name: /الدور الثاني|الخامس|الرابع/ }).first().waitFor();
  await shot(deputy, '19-retakes-ar', false);
  await approveAndPublish('T2', 'second', retakes);
  const carries = await resit('T2', 'carry');
  await approveAndPublish('T2', 'carry', carries);
  console.log(`   ${times.save.length} كشفًا، و${retakes.length} دورًا ثانيًا آخر العام، و${carries.length} تعثرًا، بعد ${((Date.now() - began) / 1000).toFixed(0)} ث من البداية`);

  const published = {};
  await each(Object.keys(entered.students), async (id) => {
    published[id] = (await api('GET', `/students/${id}/results`, undefined, 'read')).results.map((r) => r.result);
  });
  const [a, b] = ['entered.json', 'published.json'].map((name) => join(SHOTS, name));
  writeFileSync(a, JSON.stringify(entered));
  writeFileSync(b, JSON.stringify(published));
  const python = spawnSync('python3', ['-I', join(import.meta.dirname, '..', '..', '..', 'scripts', 'results-check.py'), a, b], { encoding: 'utf8', maxBuffer: 1 << 26 });
  if (!python.stdout) throw new Error(python.stderr);
  const report = JSON.parse(python.stdout);
  check(`كل نتيجة منشورة تطابق حسابًا مستقلًا لـ ${report.students.toLocaleString('en')} طالب`, report.mismatches === 0 && report.students === COUNT,
    `${report.marks.toLocaleString('en')} درجة مادة و${report.figures.toLocaleString('en')} معدلًا وحكمًا. نجاح ${report.outcomes.passed ?? 0}، وانتقال بمواد متعثرة ${report.outcomes.promoted ?? 0}، وإعادة ${report.outcomes.repeat ?? 0}`);
  if (report.mismatches > 0) console.log(report.mismatches, JSON.stringify(report.examples, null, 1));

  await admin.goto(`${WEB}/students/${me.id}`);
  await admin.getByRole('tab', { name: 'النتائج' }).click();
  await admin.getByText(/معدل العام/).first().waitFor();
  await shot(admin, '20-student-results-ar');
  watch(app);
  await appBack(app);
  await app.reload();
  await app.locator('flt-semantics-placeholder').waitFor({ state: 'attached', timeout: 30000 });
  await app.evaluate(() => document.querySelector('flt-semantics-placeholder').click());
  await press(app.getByRole('button', { name: /Results:|النتائج:/ }));
  await app.waitForTimeout(1500);
  await shot(app, '21-guardian-year', false);

  for (const [label, kind, p95, p99] of [['فتح كشف', 'open', 300, 1000], ['حفظ كشف', 'save', 500, 1500], ['نتائج طالب', 'read', 300, 1000]]) {
    check(`${label}: p95 تحت ${p95} وp99 تحت ${p99} م.ث، و12 طلبًا في اللحظة`, percentile(times[kind], 0.95) < p95 && percentile(times[kind], 0.99) < p99,
      `${percentile(times[kind], 0.95).toFixed(0)} و${percentile(times[kind], 0.99).toFixed(0)} م.ث في ${times[kind].length.toLocaleString('en')} طلب`);
  }
  console.log(`  · نشر شعبة: p95 ${percentile(times.publish, 0.95).toFixed(0)} م.ث في ${times.publish.length} نشر`);

  // عام كامل منشور: يكمل منه عرض المرحلة 2 (الوثائق والانتقال)
  leave('results-school', { tenant: school.tenant_id, suffix, reem: { id: me.id, ...reem } });

  // ------------------------------------------------------------- 6. الأساسية
  console.log('6) مدرسة على الخطة الأساسية');
  const basic = await open('basic', 'sis-essentials');
  await basic.page.goto(WEB);
  await basic.page.getByRole('link', { name: 'الطلاب', exact: true }).first().waitFor();
  check('لا نتائج في قائمتها', (await basic.page.getByRole('link', { name: 'النتائج', exact: true }).count()) === 0);
  const refused = await fetch(`${SIS}/assessment/overview`, { headers: { Authorization: `Bearer ${await tokenOf(basic.page)}` } });
  check('والواجهة البرمجية ترفض', refused.status === 403 && (await refused.json()).code === 'feature_not_entitled');
  await shot(basic.page, '22-essentials-home-ar', false);

  await browser.close();
  console.log(`\nاللقطات في ${SHOTS}\ntenant ${school.tenant_id}\nالمدة ${((Date.now() - began) / 1000).toFixed(0)} ث`);
  console.log(failed.length ? `\nفشل: ${failed.join('، ')}` : '\nالعرض اكتمل.');
  process.exit(failed.length ? 1 : 0);
}

main().catch(async (e) => {
  console.error(e);
  await onFailure?.().catch(() => {});
  process.exit(1);
});
