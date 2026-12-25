// يجهّز المدارس عبر الواجهات (ملفات الاستيراد، والرسوم، والمعلمون)، وينقل الساعة إلى كل يوم، ويطلق حمله (pilot.js)، ثم يفحص ما بقي بعده:
// هل وصلت الإشعارات؟ وهل رُفعت الفواتير؟ وهل يطابق كل حساب مستنداته؟
import { spawn } from 'node:child_process';
import { readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { clockTo, CORE, each, goLive, hire, http, pg, signIn, sis, SIS, sleep, today, until } from '../stack/world.mjs';
import { Families } from '../stack/school.mjs';

const OUT = process.env.SEM_OUT;
const GATEWAY = `http://localhost:${process.env.GATEWAY_PORT}`;
const SCHOOLS = Number(process.env.SCHOOLS ?? 6);
const STUDENTS = Number(process.env.STUDENTS ?? 3000);
const SECONDS = Number(process.env.SECONDS_EACH ?? 60);
const ONLY = (process.env.ONLY ?? 'login,morning,issue,due').split(',');
const PER_SECTION = 28;
const TEACHERS = 10; // لكل مدرسة، ويتقاسمون شعبها
const results = {};
const say = (text) => console.log(`${today}  ${text}`);
const core = (sql) => pg('edu_core', sql);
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
    const people = new Families(100 + n, String(20 + n));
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
    const year = await head.call('POST', '/academic/years', { code: '2026-2027', starts_on: '2026-08-23', ends_on: '2027-06-24' });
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
    this.sections = (await head.call('GET', '/academic/structure')).stages.flatMap((s) => s.grades).flatMap((g) => g.sections).filter((s) => s.enrolled);
    // المعلمة i في الواجهة هي صاحبة الاسم «معلمة i»
    const byName = (i) => teachers.find((t) => (t.name ?? t.display_name).ar === `معلمة ${i}`);
    this.names = await Promise.all(this.teachers.map(async (t) => [Number(t.login.match(/teacher(\d+)/)[1]), t]));
    await each(this.sections.map((s, i) => [s, i % TEACHERS]), ([s, i]) => {
      const t = byName(i);
      s.teacher = this.names.find(([n]) => n === i)[1];
      return head.call('PUT', `/academic/sections/${s.id}/assignments`, { assignments: [{ teacher_profile_id: t.profile_id ?? t.id, is_homeroom: true }] });
    });
    say(`${this.key}: ${children.length} طالبًا لـ ${this.families.length} ولي أمر في ${this.sections.length} شعبة، استوردت في ${this.imported} ث`);
  }
}

/** تأخر صندوق الصادر في الخدمتين منذ لحظة، بالثواني. */
const lag = (since) => Object.fromEntries([['sis', sis], ['core', core]].map(([name, query]) => {
  const [events, p95, max] = query(`SELECT count(*), round(coalesce(percentile_cont(0.95) WITHIN GROUP (ORDER BY extract(epoch FROM published_at - occurred_at)), 0)::numeric, 2),
    round(coalesce(max(extract(epoch FROM published_at - occurred_at)), 0)::numeric, 2) FROM platform.outbox WHERE occurred_at >= '${since}' AND published_at IS NOT NULL`).split('|').map(Number);
  return [name, { events, p95, max }];
}));
const drained = () => until('نشر الأحداث', () => [sis, core].every((q) => q('SELECT count(*) FROM platform.outbox WHERE published_at IS NULL') === '0'), 300);

async function main() {
  const operator = await signIn('ops@edu-erp.local', 'dev-only-operator', 'ops-console');
  const schools = Array.from({ length: SCHOOLS }, (_, n) => new School(n));
  await each(schools, (s) => s.open(operator), 2);
  await drained();
  const interleaved = (list) => list[0].map((_, i) => list.map((l) => l[i])).flat().filter(Boolean);
  const phones = interleaved(schools.map((s) => s.phones));
  const heads = () => Promise.all(schools.map((s) => s.head.token()));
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
    await each(interleaved(schools.map((s) => s.sections)), async (s) => sheets.push({ section: s.id, token: await s.teacher.token() }));
    say(`صباح الحضور: ${sheets.length} شعبة، 15 جلسة في الثانية`);
    const since = new Date().toISOString();
    const run = await k6('morning', { sections: sheets.length, sheets, heads: await heads(), guardians, date: today });
    const mark = performance.now();
    await until('إشعارات الغياب', () => sis("SELECT count(*) FROM attendance.notice WHERE status = 'waiting'") === '0', 900);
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
    say('يوم إصدار القسط: ست مدارس عند السادسة صباحًا');
    const since = new Date().toISOString();
    await clockTo(today, '05:59:50'); // الحمل يعمل، ثم تحل السادسة
    const load = k6('issue', { guardians, heads: staff });
    await sleep(Date.parse(`${today}T06:00:00+03:00`) - Date.now());
    const mark = performance.now();
    const done = {};
    const count = () => sis(`SELECT s.tenant_id FROM fees.settings s WHERE s.auto_issued_on = '${today}'`).split('\n').filter(Boolean);
    while (Object.keys(done).length < SCHOOLS) {
      for (const id of count()) done[id] ??= seconds(mark);
      if (seconds(mark) > 600) throw new Error('الإصدار لم يكتمل في عشر دقائق');
      await sleep(250);
    }
    const invoices = Number(sis(`SELECT count(*) FROM fees.invoice WHERE status = 'issued'`));
    const uploaded = () => Number(sis(`SELECT count(*) FROM einvoice.zatca_document WHERE status = 'reported'`));
    // معدل الرفع بعد أن أصدرت كل المدارس؛ ومنه متى تُبلَّغ آخر فاتورة، بدل انتظارها
    const before = [uploaded(), performance.now()];
    const messages = until('رسائل الفواتير', async () => { await sleep(500); return Number(core(`SELECT count(*) FROM notify.message WHERE template_code = 'fees.invoice_issued' AND channel = 'in_app'`)) >= invoices; }, 900).then(() => seconds(mark));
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
      WHERE i.id <> ALL ('{${taken}}'::uuid[]) AND i.id NOT IN (SELECT t.invoice_id FROM unnest('{${links}}'::text[]) l, fees.link_target(l) t) ORDER BY i.id LIMIT ${cash}`).split('\n').map((r) => r.split('|'));
    const cashiers = {};
    for (const s of schools) {
      await s.cashier.call('POST', '/fees/till', { opening_float: 300 });
      cashiers[s.id] = await s.cashier.token();
    }
    say('يوم الاستحقاق: 14 دفعة في الثانية، وتذكيرات كل المدارس في الوقت نفسه');
    const since = new Date().toISOString();
    const [staff, paid] = [await heads(), free.map(([school, guardian, invoice, amount]) => ({ school, guardian, invoice, amount: Number(amount) }))];
    await clockTo(today, '08:59:50'); // التذكيرات تخرج في التاسعة، والحمل يعمل
    const load = k6('due', { guardians, payers, links, cashiers, heads: staff, cash: paid });
    const run = await load;
    const mark = performance.now();
    await until('التذكيرات', () => sis(`SELECT count(*) FROM fees.settings WHERE reminded_on = '${today}'`) === String(SCHOOLS), 600);
    await until('رسائل اليوم', () => sis("SELECT count(*) FROM fees.guardian_message WHERE status = 'waiting'") === '0', 300);
    await drained();
    const settled = seconds(mark);
    const messages = JSON.parse(core(`SELECT json_object_agg(template_code, n) FROM (SELECT template_code, count(*) n FROM notify.message WHERE created_at >= '${since}' AND channel = 'in_app' GROUP BY 1) x`));
    const payments = Number(sis(`SELECT count(*) FROM fees.payment WHERE status = 'succeeded'`));
    const gaps = Number(sis(`SELECT count(*) FROM (SELECT tenant_id FROM fees.payment WHERE status = 'succeeded' GROUP BY 1 HAVING count(*) <> max(right(receipt_number, 6)::int)) x`));
    let differences = 0;
    for (const s of schools) {
      const r = (await s.head.call('POST', '/fees/reconciliation')).last;
      differences += r.difference_count;
    }
    results.due = { ...run, payments, receiptGaps: gaps, reconciliationDifferences: differences, messages, settledAfterLoad: settled, outbox: lag(since) };
  }

  writeFileSync(join(OUT, 'results.json'), JSON.stringify(results, null, 2));
  const f = (v) => (v ? `${v['p(95)'].toFixed(0)}/${v['p(99)'].toFixed(0)}` : '-');
  let broken = 0;
  for (const [name, r] of Object.entries(results)) {
    const { endpoints, read, write, broken: missed, ...rest } = r;
    console.log(`\n${name}: قراءة p95/p99 ${f(read)}، وكتابة ${f(write)}\n${JSON.stringify({ ...rest, broken: missed })}`);
    broken += missed.length + (r.reconciliationDifferences ?? 0) + (r.receiptGaps ?? 0) + (r.allIssuedAfter > 300 ? 1 : 0) + (r.upload?.minutesForAll > 60 ? 1 : 0) + (r.messages && r.messages['fees.receipt'] !== r.payments ? 1 : 0);
  }
  console.log(broken ? `\nأهداف لم تصمد: ${broken}` : '\nكل الأهداف صمدت.');
  process.exit(broken ? 1 : 0);
}

await main();
