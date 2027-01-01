// يجهّز المدارس عبر الواجهات (ملفات الاستيراد، والرسوم، والمعلمون)، وينقل الساعة إلى كل يوم، ويطلق حمله (pilot.js)، ثم يفحص ما بقي بعده:
// هل وصلت الإشعارات؟ وهل رُفعت الفواتير؟ وهل يطابق كل حساب مستنداته؟
import { spawn } from 'node:child_process';
import { readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { clockTo, CORE, each, goLive, hire, http, Operator, pg, sis, SIS, sleep, today, until } from '../stack/world.mjs';
import { Families } from '../stack/school.mjs';

const OUT = process.env.SEM_OUT;
const GATEWAY = `http://localhost:${process.env.GATEWAY_PORT}`;
const SCHOOLS = Number(process.env.SCHOOLS ?? 6);
const STUDENTS = Number(process.env.STUDENTS ?? 3000);
const SECONDS = Number(process.env.SECONDS_EACH ?? 60);
const ONLY = (process.env.ONLY ?? 'login,morning,issue,due,results').split(',');
const PER_SECTION = 28;
const TEACHERS = Number(process.env.TEACHERS ?? 10); // لكل مدرسة، ويتقاسمون شعبها
const results = {};
const say = (text) => console.log(`${today}  ${text}`);
const core = (sql) => pg('edu_core', sql);
/** أمر طويل في قاعدة إدارة الطلاب، ومعه غيره. */
const sisAsync = (sql) => new Promise((resolve, reject) => {
  const child = spawn('psql', ['-X', '-q', '-h', 'localhost', '-p', process.env.SEM_PG_PORT, '-U', 'postgres', '-d', 'edu_sis', '-v', 'ON_ERROR_STOP=1', '-f', '-'], { env: { PATH: process.env.PATH, PGPASSWORD: 'postgres' }, stdio: ['pipe', 'ignore', 'inherit'] });
  child.on('exit', (code) => (code ? reject(new Error(`psql ${code}`)) : resolve()));
  child.stdin.end(sql);
});
const PATIENCE = 600 + SCHOOLS * 15; // ثوانٍ لما يكتمل بعد الحمل: إصدار كل المدارس ورسائلها
const seconds = (since) => Number(((performance.now() - since) / 1000).toFixed(1));

async function k6(scenario, fixture) {
  const path = join(OUT, `fixture-${scenario}.json`);
  const summary = join(OUT, `${scenario}.json`);
  writeFileSync(path, JSON.stringify({ core: CORE, sections: 0, ...fixture }));
  const { LD_PRELOAD, ...env } = { ...process.env, K6_NO_USAGE_REPORT: 'true' }; // ساعته الحقيقية تكفيه
  const child = spawn(process.env.K6, ['run', '--quiet', '--no-color', '-e', `SCENARIO=${scenario}`, '-e', `FIXTURE=${path}`, '-e', `SUMMARY=${summary}`, '-e', `GATEWAY=${GATEWAY}`, '-e', `SECONDS_EACH=${SECONDS}`,
    join(import.meta.dirname, 'pilot.js')], { env, stdio: ['ignore', 'inherit', 'inherit'] });
  await new Promise((resolve) => child.on('exit', resolve));
  return JSON.parse(readFileSync(summary, 'utf8'));
}

async function guardianToken(phone) {
  const headers = { 'Content-Type': 'application/json', 'X-Forwarded-For': `10.30.0.${1 + Math.floor(Math.random() * 40)}` };
  await fetch(`${GATEWAY}/api/core/auth/otp`, { method: 'POST', headers, body: JSON.stringify({ phone }) });
  const code = await until(`رمز ${phone}`, async () => (await http('GET', `${CORE}/dev/messages?to=${encodeURIComponent(phone)}`)).find((m) => m.parameters.code)?.parameters.code);
  const form = new URLSearchParams({ grant_type: 'urn:edu-erp:grant-type:otp', client_id: 'guardian-app', phone, code });
  return (await http('POST', `${CORE}/connect/token`, { form })).access_token;
}

class School {
  constructor(n) {
    this.key = `load-${n + 1}`;
    this.families = [];
    const people = new Families(100 + n, String(100 + n));
    for (let count = 0; count < STUDENTS; count += this.families.at(-1).children.length) this.families.push(people.family());
    this.phones = this.families.map((f) => `+966${f.phone.slice(1)}`);
  }

  async open(operator) {
    const { tenant_id: id } = await http('POST', `${CORE}/ops/schools`, { body: { name: { ar: `مدارس الحمل ${this.key}` }, short_code: this.key, campuses: [{ code: 'main', name: { ar: 'المبنى الرئيسي' } }] }, token: operator });
    this.id = id;
    await http('POST', `${CORE}/ops/schools/${id}/trial`, { body: { plan: 'sis-complete', committed_quantity: STUDENTS }, token: operator });
    await goLive(id, operator, STUDENTS);
    const mail = (role) => `${role}@${this.key}.test`;
    this.head = await hire(mail('head'), 'load-test-password', () => http('POST', `${CORE}/ops/schools/${id}/admins`, { body: { email: mail('head'), display_name: { ar: 'مديرة المدرسة' } }, token: operator }));
    const invite = async (email, body) => hire(email, 'load-test-password', async () => http('POST', `${CORE}/staff/invitations`, { body: { email, ...body }, token: await this.head.token() }));
    this.cashier = await invite(mail('cashier'), { display_name: { ar: 'أمين الصندوق' }, role: 'cashier' });
    this.teachers = [];
    await each([...Array(TEACHERS).keys()], async (i) => this.teachers.push(await invite(mail(`teacher${i}`), { display_name: { ar: `معلمة ${i}` }, role: 'teacher', kind: 'teacher' })), 4);
    const head = this.head;
    await until('وصول المدرسة إلى إدارة الطلاب', async () => { try { return (await head.call('GET', '/fees/settings')).configured; } catch { return false; } });

    const structure = await head.call('POST', '/academic/structure/template', { stages: null });
    this.grades = structure.stages.flatMap((s) => s.grades).sort((a, b) => a.order - b.order);
    const year = await head.call('POST', '/academic/years', { code: '2026-2027', starts_on: '2026-08-23', ends_on: '2027-06-24', terms: [{ code: 'T1', starts_on: '2026-08-23', ends_on: '2027-01-07' }, { code: 'T2', starts_on: '2027-01-17', ends_on: '2027-06-24' }] });
    await head.call('POST', `/academic/years/${year.id}/status`, { status: 'open' });

    const seats = {};
    const section = (c) => {
      const key = `${this.grades[c.grade].code}-${c.male ? 'ب' : 'أ'}`;
      seats[key] = (seats[key] ?? -1) + 1;
      return `${key}${1 + Math.floor(seats[key] / PER_SECTION)}`;
    };
    const children = this.families.flatMap((f) => f.children);
    const rows = [['اسم الطالب', 'رقم الهوية', 'الجنسية', 'تاريخ الميلاد', 'الجنس', 'الصف', 'الفصل', 'ولي الأمر', 'القرابة', 'الجوال'],
      ...children.map((c) => [c.name, c.id, c.saudi ? 'سعودي' : 'مصري', c.birth, c.male ? 'ذكر' : 'أنثى', this.grades[c.grade].name.ar, section(c), c.guardian, 'أب', c.phone])];
    const mark = performance.now();
    let file = await head.upload('/imports/students', rows);
    file = await head.call('POST', `/imports/students/${file.id}/sections`, { capacity: 30 });
    if (file.errors) throw new Error(JSON.stringify(file.issues.slice(0, 3)));
    await head.call('POST', `/imports/students/${file.id}/commit`, {});
    this.imported = seconds(mark);

    const setup = await head.call('GET', `/fees/years/${year.id}/setup`);
    await head.call('PUT', `/fees/years/${year.id}/setup`, { ...setup, approve: true, options: setup.options,
      grades: this.grades.map((g) => ({ grade_id: g.id, amounts: [{ item_code: 'tuition', amount: 15_275.25 }, { item_code: 'books', amount: 512.5 }, { item_code: 'activities', amount: 800 }, { item_code: 'uniform', amount: 400 }] })) });
    await head.call('PUT', '/einvoice/seller', { registration_name: `مدارس ${this.key}`, vat_number: '399999999900003', commercial_registration: '1010010000', street: 'طريق الملك فهد', building_number: '1234', district: 'العليا', city: 'الرياض', postal_zone: '12211' });
    await head.call('PUT', '/fees/gateway', { secret_key: `sk_test_${this.key}_pilot_load_test` });

    const teachers = await until('وصول المعلمات', async () => { const list = await head.call('GET', '/academic/teachers'); return list.length === TEACHERS && list; });
    await head.call('POST', '/assessment/template/apply', {});
    this.sections = (await head.call('GET', '/academic/structure')).stages.flatMap((s) => s.grades).flatMap((g) => g.sections).filter((s) => s.enrolled);
    // المعلمة i في الواجهة هي صاحبة الاسم «معلمة i»
    const byName = (i) => teachers.find((t) => (t.name ?? t.display_name).ar === `معلمة ${i}`);
    this.names = await Promise.all(this.teachers.map(async (t) => [Number(t.login.match(/teacher(\d+)/)[1]), t]));
    await each(this.sections.map((s, i) => [s, i % TEACHERS]), ([s, i]) => {
      const t = byName(i);
      s.teacher = this.names.find(([n]) => n === i)[1];
      return head.call('PUT', `/academic/sections/${s.id}/assignments`, { assignments: [{ teacher_profile_id: t.profile_id ?? t.id, is_homeroom: true }] });
    });
    if (SCHOOLS <= 20) say(`${this.key}: ${children.length} طالبًا لـ ${this.families.length} ولي أمر في ${this.sections.length} شعبة، استوردت في ${this.imported} ث`);
  }
}

/** تأخر صندوق الصادر في الخدمتين منذ لحظة، بالثواني. */
const lag = (since) => Object.fromEntries([['sis', sis], ['core', core]].map(([name, query]) => {
  const [events, p95, max] = query(`SELECT count(*), round(coalesce(percentile_cont(0.95) WITHIN GROUP (ORDER BY extract(epoch FROM published_at - occurred_at)), 0)::numeric, 2),
    round(coalesce(max(extract(epoch FROM published_at - occurred_at)), 0)::numeric, 2) FROM platform.outbox WHERE occurred_at >= '${since}' AND published_at IS NOT NULL`).split('|').map(Number);
  return [name, { events, p95, max }];
}));
const drained = () => until('نشر الأحداث', () => [sis, core].every((q) => q('SELECT count(*) FROM platform.outbox WHERE published_at IS NULL') === '0'), PATIENCE);

async function main() {
  const operator = new Operator('ops@edu-erp.local', 'dev-only-operator');
  const schools = Array.from({ length: SCHOOLS }, (_, n) => new School(n));
  const opening = performance.now();
  let opened = 0;
  await each(schools, async (s) => { await s.open(await operator.token()); if (++opened % 25 === 0) say(`${opened} مدرسة في ${seconds(opening)} ث`); }, Number(process.env.OPENING ?? 2));
  await drained();
  results.size = { schools: SCHOOLS, students: Number(sis("SELECT count(*) FROM student.student")), guardians: Number(core("SELECT count(*) FROM identity.profile WHERE kind = 'guardian'")), sections: schools.reduce((n, s) => n + s.sections.length, 0), openedIn: seconds(opening), broken: [] };
  say(JSON.stringify(results.size));
  const interleaved = (list) => Array.from({ length: Math.max(...list.map((l) => l.length)) }, (_, i) => list.map((l) => l[i])).flat().filter(Boolean);
  const phones = interleaved(schools.map((s) => s.phones));
  const heads = () => (async () => { const tokens = []; await each(schools.slice(0, 60), async (s) => tokens.push(await s.head.token()), 6); return tokens; })();
  const app = async (count) => {
    const guardians = [];
    await each(phones.slice(0, count), async (phone) => guardians.push({ phone, token: await guardianToken(phone) }), 12);
    return guardians;
  };

  if (ONLY.includes('login')) {
    await clockTo('2026-08-25', '19:00');
    say('أول أسبوع: 1,000 رمز في الدقيقة');
    const since = new Date().toISOString();
    results.login = { ...await k6('login', { phones: phones.slice(-(SECONDS * 17 + 20)), guardians: [] }), outbox: lag(since) };
  }

  if (ONLY.includes('morning')) {
    await clockTo('2026-08-31', '06:50');
    const guardians = await app(300);
    const sheets = [];
    await each(interleaved(schools.map((s) => s.sections)).slice(0, SECONDS * 15), async (s) => sheets.push({ section: s.id, token: await s.teacher.token() }));
    say(`صباح الحضور: ${sheets.length} شعبة، 15 جلسة في الثانية`);
    const since = new Date().toISOString();
    const run = await k6('morning', { sections: sheets.length, sheets, heads: await heads(), guardians, date: today });
    const mark = performance.now();
    await until('إشعارات الغياب', () => sis("SELECT count(*) FROM attendance.notice WHERE status = 'waiting'") === '0', PATIENCE);
    const afterLoad = seconds(mark);
    const [notices, failed, p95, max] = sis(`SELECT count(*), count(*) FILTER (WHERE status <> 'sent'), round((percentile_cont(0.95) WITHIN GROUP (ORDER BY extract(epoch FROM finished_at - created_at)))::numeric, 1),
      round(max(extract(epoch FROM finished_at - created_at))::numeric, 1) FROM attendance.notice`).split('|').map(Number);
    await drained();
    results.morning = { ...run, sheets: Number(sis('SELECT count(*) FROM attendance.session')), absent: Number(sis("SELECT count(*) FROM attendance.entry WHERE status = 'absent'")), notices, noticesFailed: failed, noticeSeconds: { p95, max, afterLoad }, outbox: lag(since) };
  }

  if (ONLY.includes('issue') || ONLY.includes('due')) {
    await clockTo('2026-09-01', '05:58');
    const guardians = await app(300);
    const staff = await heads();
    say(`يوم إصدار القسط: ${SCHOOLS} مدرسة عند السادسة صباحًا`);
    const since = new Date().toISOString();
    await clockTo(today, '05:59:50'); // الحمل يعمل، ثم تحل السادسة
    const load = k6('issue', { guardians, heads: staff });
    await sleep(Date.parse(`${today}T06:00:00+03:00`) - Date.now());
    const mark = performance.now();
    const done = {};
    const count = () => sis(`SELECT s.tenant_id FROM fees.settings s WHERE s.auto_issued_on = '${today}'`).split('\n').filter(Boolean);
    while (Object.keys(done).length < SCHOOLS) {
      for (const id of count()) done[id] ??= seconds(mark);
      if (seconds(mark) > PATIENCE) throw new Error('الإصدار لم يكتمل');
      await sleep(250);
    }
    const invoices = Number(sis(`SELECT count(*) FROM fees.invoice WHERE status = 'issued'`));
    const uploaded = () => Number(sis(`SELECT count(*) FROM einvoice.zatca_document WHERE status = 'reported'`));
    // معدل الرفع بعد أن أصدرت كل المدارس؛ ومنه متى تُبلَّغ آخر فاتورة، بدل انتظارها
    const before = [uploaded(), performance.now()];
    const messages = until('رسائل الفواتير', async () => { await sleep(500); return Number(core(`SELECT count(*) FROM notify.message WHERE template_code = 'fees.invoice_issued' AND channel = 'in_app'`)) >= invoices; }, PATIENCE).then(() => seconds(mark));
    const times = Object.values(done).sort((a, b) => a - b);
    results.issue = { ...await load, invoices, perSchool: times.map((t, i) => Number((t - (times[i - 1] ?? 0)).toFixed(1))), allIssuedAfter: times.at(-1), messagesAfter: await messages, outbox: (await drained(), lag(since)) };
    if (seconds(before[1]) < 30) await sleep(30_000 - (performance.now() - before[1]));
    const perSecond = (uploaded() - before[0]) / seconds(before[1]);
    results.issue.upload = { perSecond: Number(perSecond.toFixed(1)), minutesForAll: Number(((before[1] - mark) / 60_000 + (invoices - before[0]) / perSecond / 60).toFixed(1)) };
  }

  if (ONLY.includes('due')) {
    // روابط الدفع من رسائل الإصدار، قبل أن تزيحها رسائل اليوم
    const [need, cash] = [SECONDS * 6 + 10, SECONDS * 2 + 10];
    const payersPhones = new Set(phones.slice(0, need));
    const byPhone = new Map((await http('GET', `${CORE}/dev/messages`)).filter((m) => m.parameters.link && m.to.startsWith('+') && !payersPhones.has(m.to)).map((m) => [m.to, m.parameters.link.split('/pay/')[1]]));
    const links = [...byPhone.values()].slice(0, need);
    await clockTo('2026-09-15', '08:56');
    const guardians = await app(need);
    const payers = [];
    await each(guardians, async ({ token }) => payers.push({ token, invoice: (await http('GET', `${SIS}/my/invoices`, { token })).items[0].id }));
    const taken = [...payers.map((p) => p.invoice)];
    const free = sis(`SELECT i.tenant_id, i.guardian_profile_id, i.id, i.total FROM fees.invoice i
      WHERE i.id <> ALL ('{${taken}}'::uuid[]) AND i.id NOT IN (SELECT t.invoice_id FROM unnest('{${links}}'::text[]) l, fees.link_target(l) t) ORDER BY md5(i.id::text) LIMIT ${cash}`).split('\n').map((r) => r.split('|'));
    const cashiers = {};
    await each(schools.filter((s) => free.some(([id]) => id === s.id)), async (s) => {
      await s.cashier.call('POST', '/fees/till', { opening_float: 300 });
      cashiers[s.id] = await s.cashier.token();
    }, 6);
    say('يوم الاستحقاق: 14 دفعة في الثانية، وتذكيرات كل المدارس في الوقت نفسه');
    const since = new Date().toISOString();
    const [staff, paid] = [await heads(), free.map(([school, guardian, invoice, amount]) => ({ school, guardian, invoice, amount: Number(amount) }))];
    await clockTo(today, '08:59:50'); // التذكيرات تخرج في التاسعة، والحمل يعمل
    const load = k6('due', { guardians, payers, links, cashiers, heads: staff, cash: paid });
    const run = await load;
    const mark = performance.now();
    await until('التذكيرات', () => sis(`SELECT count(*) FROM fees.settings WHERE reminded_on = '${today}'`) === String(SCHOOLS), PATIENCE);
    await until('رسائل اليوم', () => sis("SELECT count(*) FROM fees.guardian_message WHERE status = 'waiting'") === '0', PATIENCE);
    await drained();
    const settled = seconds(mark);
    const messages = JSON.parse(core(`SELECT json_object_agg(template_code, n) FROM (SELECT template_code, count(*) n FROM notify.message WHERE created_at >= '${since}' AND channel = 'in_app' GROUP BY 1) x`));
    const payments = Number(sis(`SELECT count(*) FROM fees.payment WHERE status = 'succeeded'`));
    const gaps = Number(sis(`SELECT count(*) FROM (SELECT tenant_id FROM fees.payment WHERE status = 'succeeded' GROUP BY 1 HAVING count(*) <> max(right(receipt_number, 6)::int)) x`));
    let differences = 0;
    await each(schools, async (s) => { differences += (await s.head.call('POST', '/fees/reconciliation')).last.difference_count; }, 4);
    results.due = { ...run, payments, receiptGaps: gaps, reconciliationDifferences: differences, messages, settledAfterLoad: settled, outbox: lag(since) };
  }

  if (ONLY.includes('results')) {
    await clockTo('2026-12-17', '06:30');
    // درجات الفصل كلها كما يحفظها المعلمون ويعتمدها الوكيل، تُكتب في القاعدة مباشرة: الاختبار ليوم النشر لا لأسابيع الرصد
    const writing = performance.now();
    const marked = schools.slice(0, Number(process.env.MARKED ?? SCHOOLS));
    await each(marked, async (s) => sisAsync(`BEGIN; SET LOCAL session_replication_role = replica;
      UPDATE assessment.plan SET weekly_periods = 1 + position % 5 WHERE tenant_id = '${s.id}';
      CREATE TEMP TABLE part ON COMMIT DROP AS SELECT gen_random_uuid() AS id, c.id AS section_id, p.id AS plan_id, i.part
        FROM academic.section c JOIN assessment.plan p ON p.tenant_id = c.tenant_id AND p.grade_id = c.grade_id JOIN academic.term t ON t.id = p.term_id AND t.code = 'T1' CROSS JOIN LATERAL (SELECT DISTINCT part FROM assessment.item WHERE plan_id = p.id) i
        WHERE c.tenant_id = '${s.id}';
      INSERT INTO assessment.sheet (id, tenant_id, section_id, plan_id, part, status, version, saved_by, saved_at, submitted_by, submitted_at, approved_by, approved_at)
        SELECT id, '${s.id}', section_id, plan_id, part, 'approved', 2, w, now(), w, now(), w, now() FROM part, gen_random_uuid() w;
      INSERT INTO assessment.score (tenant_id, item_id, student_id, sheet_id, score, level)
        SELECT '${s.id}', i.id, e.student_id, x.id, CASE WHEN i.component <> 'level' THEN round((i.max_score * (0.45 + 0.55 * random()))::numeric, 0) END, CASE WHEN i.component = 'level' THEN 'advanced' END
        FROM part x JOIN assessment.item i ON i.plan_id = x.plan_id AND i.part = x.part
        JOIN student.placement q ON q.tenant_id = '${s.id}' AND q.section_id = x.section_id JOIN student.enrollment e ON e.id = q.enrollment_id;
      COMMIT`), 3);
    // فصل كامل كُتب في دقائق: ما تؤجله القاعدة من ترتيبه يُنجز الآن، كما تنجزه ليلًا طوال الفصل، فلا يُحسب على يوم النشر
    sis('VACUUM (ANALYZE, PARALLEL 0) assessment.score, assessment.sheet, assessment.plan'); // بلا توازٍ: ذاكرة الحاوية المشتركة 64 ميغابايت
    sis('CHECKPOINT');
    say(`درجات ${sis('SELECT count(*) FROM assessment.score')} خانة في ${seconds(writing)} ث`);
    const term = Object.fromEntries(sis("SELECT tenant_id, id FROM academic.term WHERE code = 'T1'").split('\n').map((r) => r.split('|')));
    // مدارس نشرت قبل الذروة، وأولياء أمورها يفتحون، والباقي ينشر أثناءها
    const early = marked.slice(0, Math.max(1, Math.min(12, Math.floor(marked.length / 3))));
    await each(early.flatMap((s) => s.sections.map((c) => [s, c])), ([s, c]) => s.head.call('POST', `/assessment/sections/${c.id}/terms/${term[s.id]}/publish`, { kind: 'end' }).catch((e) => { if (!/template_missing|sheets_pending/.test(e.message)) throw e; }), 4);
    await until('إشعارات أولى النتائج', () => sis("SELECT count(*) FROM assessment.notice WHERE status = 'waiting'") === '0', PATIENCE);
    const ready = new Set(sis('SELECT DISTINCT l.section_id FROM assessment.sheet l').split('\n'));
    const parents = interleaved(early.map((s) => s.phones)).slice(0, 600);
    const guardians = [];
    await each(parents, async (phone) => guardians.push({ phone, token: await guardianToken(phone) }), 12);
    const releases = [];
    await each(marked.slice(early.length), async (s) => { const token = await s.head.token(); releases.push(s.sections.filter((c) => ready.has(c.id)).map((c) => ({ section: c.id, term: term[s.id], token }))); }, 6);
    say(`يوم نشر النتائج: 3 شعب تُنشر في الثانية، و42 ولي أمر يفتحون نتائج أبنائهم في الثانية`);
    const since = new Date().toISOString();
    const run = await k6('results', { guardians, heads: await heads(), publish: interleaved(releases).slice(0, SECONDS * 3 + 5) });
    const mark = performance.now();
    await until('إشعارات النتائج', () => sis("SELECT count(*) FROM assessment.notice WHERE status = 'waiting'") === '0', PATIENCE);
    const afterLoad = seconds(mark);
    const [notices, failed, p95, max] = sis(`SELECT count(*), count(*) FILTER (WHERE status <> 'sent'), round((percentile_cont(0.95) WITHIN GROUP (ORDER BY extract(epoch FROM finished_at - created_at)))::numeric, 1),
      round(max(extract(epoch FROM finished_at - created_at))::numeric, 1) FROM assessment.notice WHERE created_at >= '${since}'`).split('|').map(Number);
    await drained();
    results.results = { ...run, scores: Number(sis('SELECT count(*) FROM assessment.score')), releases: Number(sis(`SELECT count(*) FROM assessment.release WHERE published_at >= '${since}'`)), notices, noticesFailed: failed, noticeSeconds: { p95, max, afterLoad }, outbox: lag(since) };
  }

  // لوحتنا بكل المدارس: وسيط خمس قراءات لكل صفحة
  const pages = {};
  for (const path of ['/schools', '/subscriptions', '/groups', `/audit?from=2026-08-16&to=${today}`]) {
    const times = [];
    for (let i = 0; i < 5; i++) { const at = performance.now(); await operator.ops('GET', path); times.push(performance.now() - at); }
    pages[path] = Math.round(times.sort((a, b) => a - b)[2]);
  }
  const bytes = (q, name) => Number(q(`SELECT pg_database_size('${name}')`));
  results.platform = { opsPages: pages, gigabytes: { sis: Number((bytes(sis, 'edu_sis') / 1e9).toFixed(2)), core: Number((bytes(core, 'edu_core') / 1e9).toFixed(2)) }, broken: Object.entries(pages).filter(([, ms]) => ms > 300).map(([p, ms]) => `${p} ${ms} ms`) };

  writeFileSync(join(OUT, 'results.json'), JSON.stringify(results, null, 2));
  const f = (v) => (v ? `${v['p(95)'].toFixed(0)}/${v['p(99)'].toFixed(0)}` : '-');
  // إصدار مدرسة خمس دقائق (القسم 2). وكل المدارس قبل السابعة، والرفع في نصف مهلة الهيئة (24 ساعة)
  let broken = 0;
  for (const [name, r] of Object.entries(results)) {
    const { endpoints, read, write, broken: missed, ...rest } = r;
    console.log(`\n${name}: قراءة p95/p99 ${f(read)}، وكتابة ${f(write)}\n${JSON.stringify({ ...rest, broken: missed })}`);
    broken += missed.length + (r.reconciliationDifferences ?? 0) + (r.receiptGaps ?? 0) + (r.perSchool && Math.max(...r.perSchool) > 300 ? 1 : 0) + (r.allIssuedAfter > 3600 ? 1 : 0) + (r.upload?.minutesForAll > 12 * 60 ? 1 : 0) + (r.messages && r.messages['fees.receipt'] !== r.payments ? 1 : 0);
  }
  console.log(broken ? `\nأهداف لم تصمد: ${broken}` : '\nكل الأهداف صمدت.');
  process.exit(broken ? 1 : 0);
}

await main();
