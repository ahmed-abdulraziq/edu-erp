// يعيش العام يومًا بيوم على الخدمات الحقيقية (يشغّله run.sh)، ويقارنها كل يوم بدفاتر مستقلة.
// كل يوم: الساعة 2 صباحًا المطابقة اليومية، ثم 9 صباحًا الإصدار والتذكيرات الآلية، ثم ما يفعله الناس: حضور، ودفع، وتسجيل، وخروج، ودرجات، ونتائج.
import { execFileSync } from 'node:child_process';
import { writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { dashboard, openGroup, signAlone } from './contracts.mjs';
import { addDays, Ledger } from './ledger.mjs';
import { RESTORE_DAY, School, YEARS } from './school.mjs';
import { idNumber } from '../stack/school.mjs';
import { clockTo, each, Operator, pg, setToday, sis, sleep, today, until } from '../stack/world.mjs';
import { check, failed, same, say, tally } from '../stack/checks.mjs';

const OUT = process.env.SEM_OUT;
const END = '2027-09-02'; // بعد أول قسط في العام الجديد بيوم
const UNTIL = process.env.UNTIL ?? END;
const QUICK = process.env.QUICK === '1'; // الحضور يوم الأحد وحده: أسرع لمن يصلح شيئًا في آخر العام
const [T1, T2] = YEARS[0].terms;
const started = performance.now();

async function main() {
  const op = new Operator('ops@edu-erp.local', 'dev-only-operator');
  await op.ops('PUT', '/billing/seller', { seller: { name: 'شركة منصة المدارس', vat_number: '399999999900003', commercial_registration: '1010010000', street: 'طريق الملك فهد', building_number: '1234', district: 'العليا', city: 'الرياض', postal_zone: '12211' }, otp: '123456' });
  // مجموعة: مدرسة بكل المراحل، وابتدائية، ومتوسطة وثانوية، وأسر لها أبناء في اثنتين منها. ومدرسة مستقلة
  const big = new School({ key: 'nukhba', name: { ar: 'مدارس النخبة', en: 'Al-Nukhba Schools' }, families: 165, prefix: '11', seed: 2026, policy: 'prorate_credit', cap: 18 });
  const north = new School({ key: 'shamal', name: { ar: 'النخبة الشمال', en: 'Al-Nukhba North' }, families: 30, prefix: '33', seed: 33, policy: 'prorate_credit', cap: 30, stages: ['KG', 'PRI'], range: [0, 6], first: 400 });
  const east = new School({ key: 'sharq', name: { ar: 'النخبة الشرق', en: 'Al-Nukhba East' }, families: 22, prefix: '44', seed: 44, policy: 'cancel_unissued', cap: 30, stages: ['INT', 'SEC'], range: [7, 12], first: 600 });
  const alone = new School({ key: 'riyada', name: { ar: 'مدرسة الريادة', en: 'Al-Riyada School' }, families: 32, prefix: '22', seed: 7, policy: 'cancel_unissued', cap: 30 });
  const group = [big, north, east];
  const schools = [...group, alone];
  let across = 0;
  for (const f of big.families.filter((x, i) => i % 7 === 2 && x.children.length > 1)) {
    const child = f.children.at(-1);
    big.children.splice(big.children.indexOf(child), 1);
    (child.grade <= 6 ? north : east).children.push(child);
    across++;
  }
  for (const f of north.families.filter((_, i) => i % 6 === 1)) {
    east.children.push({ ...east.people.child(f), id: idNumber(f.saudi ? 1 : 2, 44_900_000 + across) });
    across++;
  }

  for (const s of schools) await s.create(op);
  // الالتزام في العقد دون العدد الفعلي في مدرستين، وفوقه في اثنتين
  const contracts = [
    await openGroup(op, { key: 'nukhba-group', name: { ar: 'مجموعة النخبة', en: 'Al-Nukhba Group' }, schools: group, students: [big.children.length - 12, north.children.length - 3, east.children.length + 2] }),
    await signAlone(op, alone, alone.children.length + 6),
  ];
  const [together] = contracts;
  for (const s of schools) await s.open();
  say(`${across} أسرة لها أبناء في مدرستين من المجموعة`);

  const plan = (day, run) => big.plan(day, run); // حدث في المدارس كلها يبدأ من الأولى
  // ----------------------------------------------------------- الناس
  // تسجيل أثناء العام: أسرة قبل الاستحقاق (تصدر فاتورتها آليًا)، وأخ لمسجلين، وأسرة بعد الموعد (بطلب)
  big.plan('2026-09-08', async () => { const f = big.people.family(1); await big.register(f, f.children[0]); });
  big.plan('2026-10-12', async () => {
    const f = big.families.find((x) => x.children.length === 2);
    const child = big.people.child(f);
    f.children.push(child);
    await big.register(f, { ...child, id: idNumber(child.saudi ? 1 : 2, 11_900_001), name: `${child.name} الصغير` });
    await big.issueLate('2026-09-15');
  });
  big.plan('2026-11-03', async () => { const f = big.people.family(2); for (const c of f.children) await big.register(f, c); await big.issueLate('2026-09-15'); });
  alone.plan('2026-10-05', async () => { const f = alone.people.family(1); await alone.register(f, f.children[0]); await alone.issueLate('2026-09-15'); });

  // خروج في كل حال: مدفوع بالكامل، وغير مدفوع، وبدفعة واحدة، وشهري، وله إخوة، وبفاتورة ختامية، وبسياسة غير سياسة المدرسة
  const billed = (s) => s.billed.size > 0;
  const settled = (a) => a.invoices.every((i) => Ledger.open(i) === 0);
  const siblings = (school, s) => [...school.ledger.students.values()].filter((x) => x.phone === s.phone && !x.left).length;
  big.plan('2026-08-30', () => big.leave(big.find((s) => siblings(big, s) === 3)));
  big.plan('2026-09-27', () => big.leave(big.find((s, a) => s.plan === 'termly' && billed(s) && settled(a) && siblings(big, s) === 1)));
  big.plan('2026-10-06', () => big.leave(big.find((s, a) => s.plan === 'single' && settled(a)), { on: '2026-10-01' }));
  big.plan('2026-10-20', () => big.leave(big.find((s, a) => billed(s) && !settled(a) && siblings(big, s) === 2)));
  big.plan('2026-11-10', () => big.leave(big.find((s) => s.plan === 'monthly' && billed(s)), { transfer: true }));
  big.plan('2026-11-17', () => big.leave(big.find((s) => s.plan === 'termly' && billed(s)), { policy: 'cancel_unissued' }));
  big.plan('2026-12-27', () => big.leave(big.find((s) => s.plan === 'termly' && billed(s) && !s.grants.scholarship)));
  big.plan('2026-12-28', () => big.leave(big.find((s) => s.plan === 'termly' && billed(s) && siblings(big, s) > 1)));
  big.plan('2027-01-05', () => big.leave(big.find((s, a) => s.plan === 'termly' && s.billed.size === 2 && !settled(a))));
  big.plan('2027-02-16', () => big.leave(big.find((s) => s.plan === 'monthly' && billed(s) && siblings(big, s) > 1)));
  big.plan('2027-03-30', () => big.leave(big.find((s, a) => s.plan === 'termly' && settled(a))));
  north.plan('2027-02-09', () => north.leave(north.find((s) => s.plan === 'termly' && north.ledger.rank(s) === 1 && big.ledger.guardians.has(s.phone)) ?? north.find((s) => s.plan === 'termly')));
  alone.plan('2026-09-29', () => alone.leave(alone.find((s) => s.plan === 'termly' && billed(s))));
  alone.plan('2026-11-29', () => alone.leave(alone.find((s) => s.plan === 'monthly' && billed(s))));
  alone.plan('2026-12-15', () => alone.leave(alone.find((s) => billed(s)), { policy: 'prorate_credit' }));

  big.plan('2026-10-14', () => big.correct());
  big.plan('2026-10-28', () => big.refund());
  big.plan('2026-11-01', () => big.grant(big.find((s) => !s.grants.merit), 'merit')); // يسري على القسط التالي وحده
  big.plan('2026-12-02', () => big.correct());
  big.plan('2027-04-27', () => big.refund());

  // أول يوم في الفصل الثاني: طالب ينتقل إلى الابتدائية من المجموعة وأخوه باقٍ، وتصدر لها قسطه المستحق اليوم
  let moved;
  big.plan(T2.starts_on, async () => {
    moved = await big.moveTo(north, big.find((s) => s.grade >= 3 && s.grade <= 5 && s.plan === 'termly' && !s.grants.scholarship && siblings(big, s) > 1));
    await north.issueLate(T2.starts_on);
  });

  // ----------------------------------------------------------- النتائج
  const results = (run) => async () => { for (const s of schools) await run(s.results); };
  plan('2026-11-11', results(async (r) => { await r.enter('T1', 'mid'); await r.publish('T1', 'mid', (await r.sections('T1')).filter((s) => s.subjects.some((x) => x.mid))); }));
  plan('2027-01-06', results((r) => r.enter('T1', 'end')));
  plan('2027-01-19', results((r) => r.again('T1', 'second')));
  plan('2027-04-06', results(async (r) => { await r.enter('T2', 'mid'); await r.publish('T2', 'mid', (await r.sections('T2')).filter((s) => s.subjects.some((x) => x.mid))); }));
  plan('2027-06-22', results((r) => r.enter('T2', 'end')));
  plan('2027-06-28', results((r) => r.again('T2', 'second')));
  plan('2027-06-30', results((r) => r.again('T2', 'carry')));
  plan('2027-07-01', results((r) => r.verify()));
  plan('2027-07-04', async () => { for (const s of schools) await s.turnYear(); });
  plan('2027-07-06', async () => { for (const s of schools) await s.newFees(); });

  // ----------------------------------------------------------- الاشتراك
  plan('2026-08-20', async () => { for (const c of contracts) await c.pay(); });
  const counted = addDays(YEARS[0].starts_on, 45);
  plan(counted, async () => {
    await until('قراءة اليوم من كل مدرسة', () => pg('edu_core', `SELECT count(*) FROM commerce.usage_snapshot WHERE metric = 'enrolled_students' AND measured_on = '${today}' AND value > 0`) === String(schools.length));
    for (const c of contracts) {
      c.count = c.enrolled();
      const [before, by] = [c.sub.now.students, addDays(today, 1)];
      const total = c.count.reduce((a, b) => a + b, 0);
      c.countSoon = () => c.sub.counted(total, { messages: c.messages(by) });
      say(`عُدّ طلاب ${c.name}: ${total}، والتزامها ${before}`);
    }
  });
  plan('2026-10-20', async () => { for (const c of contracts) if ((await c.view()).subscription.invoices.some((b) => b.outstanding > 0)) await c.pay(); });
  plan('2027-02-21', () => together.pay());
  plan('2027-06-24', async () => { for (const c of contracts) { c.renewal = c.enrolled(); c.sub.renew(c.renewal.reduce((a, b) => a + b, 0)); say(`عرض التجديد لـ ${c.name}: ${c.renewal.join(' + ')} طالبًا`); } });
  plan('2027-07-24', async () => { await together.compare(); together.split('التجديد', together.sub.invoices.findLast((i) => i.reason === 'installment' && i.on === today).net, together.renewal); });
  plan('2027-08-19', async () => { for (const c of contracts) await c.pay(); });
  plan('2027-08-31', async () => { for (const c of contracts) if ((await c.view()).subscription.invoices.some((b) => b.outstanding > 0)) await c.pay(); });

  // ----------------------------------------------------------- الأيام
  const spent = {};
  let mark = performance.now();
  const lap = (phase) => { const now = performance.now(); spent[phase] = (spent[phase] ?? 0) + now - mark; mark = now; };
  const laps = () => Object.entries(spent).map(([k, v]) => `${k} ${(v / 1000).toFixed(0)}s`).join(', ');
  const summaries = {};
  for (setToday(addDays(today, 1)); today <= UNTIL; ) {
    const day = today;
    mark = performance.now();
    await clockTo(day, '02:01');
    for (const s of schools) await s.reconciled();
    lap('night');
    if (day === RESTORE_DAY) (await import('./restore.mjs')).backup({ pg, say });
    await clockTo(day, '09:01');
    if (day === addDays(counted, 1)) for (const c of contracts) c.countSoon();
    if (day === '2027-08-23') for (const c of contracts) { const extra = c.sub.settled(c.messages(day), day); say(`${c.name}: ${extra} رسالة فوق المشمول`); }
    for (const s of schools) {
      await until('الإصدار والتذكير الآليان', () => sis(`SELECT count(*) FROM fees.settings WHERE tenant_id = '${s.id}' AND reminded_on = '${day}' ${s.ledger.inLead(day).length ? `AND auto_issued_on = '${day}'` : ''}`) === '1');
    }
    lap('morning');
    // الدفاتر كلها أولًا: خصم الإخوة بحال المجموعة صباحًا، قبل أن يخرج أحد
    const morning = schools.map((s) => [s, s.ledger.remind(day), s.ledger.autoIssue(day)]);
    for (const [s, due, issued] of morning) {
      if (issued.length) say(`${s.name.ar}: صدر آليًا ${issued.length} فاتورة${due ? `، و${due} تذكيرًا` : ''}`);
      await s.invoicesArrived(issued);
    }
    lap('invoices');
    const weekday = new Date(`${day}T00:00:00Z`).getUTCDay();
    if (QUICK ? weekday === 0 : weekday < 5) await Promise.all(schools.map((s) => s.attend()));
    lap('attendance');
    if (day === T1.ends_on || day === T2.ends_on) for (const s of schools) await s.results.finish(day === T1.ends_on ? 'T1' : 'T2');
    lap('results');
    for (const [s, , issued] of morning) {
      if (issued.length) await until('رسائل الفواتير', () => sis(`SELECT count(*) FROM fees.guardian_message WHERE tenant_id = '${s.id}' AND status = 'waiting'`) === '0', 60);
      for (const run of s.agenda.get(day) ?? []) await run();
      await s.closeTill();
    }
    lap('people');
    if (day === RESTORE_DAY) await (await import('./restore.mjs')).drill({ pg, sis, say, check, same, until, each, big, small: north, sleep });
    if (day === addDays(RESTORE_DAY, 1)) (await import('./restore.mjs')).refused({ say, same, big });
    lap('restore');
    for (const c of contracts) await c.compare();
    lap('contracts');
    const closing = { [T1.ends_on]: 'إقفال الفصل الأول', '2027-07-01': 'إقفال العام', [END]: 'العام الجديد' }[day];
    if (closing) {
      for (const s of schools) summaries[day] = [...(summaries[day] ?? []), await s.close(closing)];
      await dashboard(together);
    }
    lap('closing');
    if (day.endsWith('-01')) say(`${tally.checks} فحصًا حتى الآن، والفروق ${failed.length}، في ${((performance.now() - started) / 1000).toFixed(0)} ث (${laps()})`);
    if (failed.length > 40 || day === UNTIL) break;
    setToday(addDays(day, 1));
  }

  if (today === END) {
    const waiting = () => [sis('SELECT count(*) FROM platform.outbox WHERE published_at IS NULL'), pg('edu_core', 'SELECT count(*) FROM platform.outbox WHERE published_at IS NULL')];
    await until('نشر كل الأحداث', () => waiting().every((n) => n === '0')).catch(() => {});
    same('لا حدث لم يُنشر', waiting(), ['0', '0']);
    const dead = execFileSync('docker', ['exec', 'edu-sem-mq', 'rabbitmqctl', '-q', 'list_queues', 'name', 'messages']).toString().split('\n').filter((l) => /dlq|dead/i.test(l) && !/\t0$/.test(l));
    same('لا حدث في طابور الرسائل الفاشلة', dead, []);
    check('الطالب المنتقل أكمل عامه في مدرسته الجديدة', moved && !moved.left && north.results.fates[moved.id], moved?.name);
  }
  const seconds = Math.round((performance.now() - started) / 1000);
  writeFileSync(join(OUT, 'summary.json'), JSON.stringify({
    from: '2026-08-16', to: today, checks: tally.checks, differences: failed.length, seconds, across_schools: across, closings: summaries,
    results: Object.fromEntries(schools.map((s) => [s.key, s.results.report])), rollover: Object.fromEntries(schools.map((s) => [s.key, s.turned])),
    contracts: contracts.map((c) => ({ name: c.name, terms: c.sub.terms, invoices: c.sub.invoices })), phases: spent,
  }, null, 1));
  console.log(laps());
  console.log(failed.length ? `\nفروق (${failed.length} من ${tally.checks} فحصًا):\n${failed.slice(0, 30).join('\n')}` : `\nالعام اكتمل بلا فرق: ${tally.checks} فحصًا في ${seconds} ث.`);
  process.exit(failed.length ? 1 : 0);
}

main().catch((e) => {
  console.error(e);
  for (const f of failed.slice(0, 20)) console.error(f);
  process.exit(1);
});
