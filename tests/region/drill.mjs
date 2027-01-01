// الناس في تمرين فقدان المنطقة (يشغّله scripts/region-loss-drill.sh): مدرستان تعملان عبر الواجهات قبل الضياع، ثم تكملان بعده.
// كل مرحلة عملية وحدها، وما تتذكره في state.json: ما يعرفه الناس، لا ما في القاعدة.
import { execFileSync } from 'node:child_process';
import { createHash, randomUUID } from 'node:crypto';
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { Families } from '../stack/school.mjs';
import { CORE, each, goLive, hire, http, Person, secrets, setToday, signIn, SIS, sleep, today, until, used } from '../stack/world.mjs';

const phase = process.argv[2];
const FILE = join(process.env.SEM_OUT, 'state.json');
const COPY_PORT = '15460';
const DUE = ['2026-09-15', '2027-01-17'];
const FEE = (g) => 12_000 + g * 500;
const state = existsSync(FILE) && phase !== 'open' ? JSON.parse(readFileSync(FILE, 'utf8')) : { schools: {}, secrets: {}, used: {} };
Object.assign(secrets, state.secrets);
Object.assign(used, state.used);
setToday('2026-09-14');

/** الوقت الحقيقي: ساعة المنظومة لها فرق، والأزمنة المقيسة لا. */
const real = () => Date.now() - Number(readFileSync(process.env.SEM_CLOCK).readBigInt64LE()) * 1000;
const sql = (db, text, port = process.env.SEM_PG_PORT) => execFileSync('psql', ['-X', '-q', '-h', 'localhost', '-p', port, '-U', 'postgres', '-d', `edu_${db}`, '-At', '-v', 'ON_ERROR_STOP=1', '-c', text],
  { env: { PATH: process.env.PATH, PGPASSWORD: 'postgres' }, stdio: ['ignore', 'pipe', 'pipe'], maxBuffer: 32 << 20 }).toString().trim();
let failed = 0;
const check = (label, ok, detail = '') => { console.log(`   ${ok ? 'OK   ' : 'FAIL '} ${label}${ok || !detail ? '' : `: ${detail}`}`); if (!ok) failed++; };
const same = (label, got, want) => check(label, JSON.stringify(got) === JSON.stringify(want), `${JSON.stringify(got)?.slice(0, 300)} بدل ${JSON.stringify(want)?.slice(0, 300)}`);
const sha = (bytes) => createHash('sha256').update(bytes).digest('hex');

const who = (school, role) => new Person(`${role}@${school}.test`, `region-${role}-password`);
const staff = (school, role, body, token) => hire(`${role}@${school}.test`, `region-${role}-password`, async () => http('POST', `${CORE}/staff/invitations`, { body: { email: `${role}@${school}.test`, display_name: { ar: body.name, en: role }, role, kind: body.kind }, token: await token() }));
const guardians = (tenant, port) => Object.fromEntries(sql('sis', `SELECT guardian_profile_id, outstanding, credit FROM fees.guardian_balance WHERE tenant_id = '${tenant}' ORDER BY 1`, port).split('\n').filter(Boolean).map((l) => { const [id, ...money] = l.split('|'); return [id, money.join(' ')]; }));

// ------------------------------------------------------------------ مدرستان
async function open() {
  const operator = await signIn('ops@edu-erp.local', 'dev-only-operator', 'ops-console');
  for (const [key, name, count, prefix] of [['najd', 'مدارس نجد', 40, '31'], ['hijaz', 'مدرسة الحجاز', 8, '32']]) {
    const { tenant_id: id } = await http('POST', `${CORE}/ops/schools`, { body: { name: { ar: name, en: key }, short_code: key, campuses: [{ code: 'main', name: { ar: 'المبنى الرئيسي', en: 'Main' } }] }, token: operator });
    await http('POST', `${CORE}/ops/schools/${id}/trial`, { body: { plan: 'sis-complete', committed_quantity: 200 }, token: operator });
    await goLive(id, operator, 200);
    const head = await hire(`head@${key}.test`, 'region-head-password', () => http('POST', `${CORE}/ops/schools/${id}/admins`, { body: { email: `head@${key}.test`, display_name: { ar: 'مديرة المدرسة', en: 'Head' } }, token: operator }));
    await staff(key, 'cashier', { name: 'أمينة الصندوق' }, () => head.token());
    await staff(key, 'nurse', { name: 'ممرضة المدرسة' }, () => head.token());
    await until('وصول المدرسة إلى إدارة الطلاب', async () => { try { return (await head.call('GET', '/fees/settings')).configured; } catch { return false; } });

    const grades = (await head.call('POST', '/academic/structure/template', { stages: null })).stages.flatMap((s) => s.grades).sort((a, b) => a.order - b.order);
    const year = await head.call('POST', '/academic/years', { code: '2026-2027', starts_on: '2026-08-23', ends_on: '2027-06-24' });
    await head.call('POST', `/academic/years/${year.id}/status`, { status: 'open' });
    const people = new Families(count, prefix);
    const children = Array.from({ length: count }, () => people.family()).flatMap((f) => f.children);
    const file = await head.upload('/imports/students', [['اسم الطالب', 'رقم الهوية', 'الجنسية', 'تاريخ الميلاد', 'الجنس', 'الصف', 'الفصل', 'ولي الأمر', 'القرابة', 'الجوال'],
      ...children.map((c) => [c.name, c.id, c.saudi ? 'سعودي' : 'مصري', c.birth, c.male ? 'ذكر' : 'أنثى', grades[c.grade].name.ar, `${grades[c.grade].code}-${c.male ? 'ب' : 'أ'}`, c.guardian, 'أب', c.phone])]);
    await head.call('POST', `/imports/students/${file.id}/sections`, { capacity: 30 });
    await head.call('POST', `/imports/students/${file.id}/commit`, {});
    const setup = await head.call('GET', `/fees/years/${year.id}/setup`);
    await head.call('PUT', `/fees/years/${year.id}/setup`, { ...setup, approve: true, options: { ...setup.options, auto_issue: false }, grades: grades.map((g) => ({ grade_id: g.id, amounts: [{ item_code: 'tuition', amount: FEE(g.order) }] })) });
    await head.call('PUT', '/einvoice/seller', { registration_name: name, vat_number: '399999999900003', commercial_registration: '1010010000', street: 'طريق الملك فهد', building_number: '1234', district: 'العليا', city: 'الرياض', postal_zone: '12211' });
    await head.call('PUT', '/document-settings/signatory', { name: { ar: 'سعاد المطيري', en: 'Suad Almutairi' }, title: { ar: 'مديرة المدرسة', en: 'Principal' } });
    const invoices = await issue(head, year.id, DUE[0]);
    state.schools[key] = { id, year: year.id, phones: children.map((c) => c.phone), grade: grades[5].id };
    console.log(`   ${name}: ${children.length} طالبًا، و${invoices} فاتورة`);
  }
}

async function issue(head, year, due) {
  const url = `/fees/years/${year}/issuing`;
  const preview = await head.call('GET', `${url}/preview?due_on=${due}`);
  await head.call('POST', url, { due_on: due, invoices: preview.invoices, total: preview.total });
  return preview.invoices;
}

const pay = async (cashier, guardian, amount) => (await cashier.call('POST', '/fees/payments', { request_id: randomUUID(), guardian_id: guardian, amount, method: 'cash', invoice_id: null, reference: null })).receipt_number;
const register = (head, school, name, phone, id) => head.call('POST', '/students', {
  legal_name: { ar: name, en: 'Student' }, birth_date: '2015-03-14', gender: 'female', nationality: 'SA', id_type: 'national_id', id_number: id, grade_id: school.grade, section_id: null, enrolled_on: today,
  guardians: [{ name: { ar: `ولي أمر ${name}` }, phone, relationship: 'father', is_financially_responsible: true, is_authorized_pickup: true, is_primary_contact: true }],
});
async function guardianTokens(form) { return http('POST', `${CORE}/connect/token`, { form: new URLSearchParams({ client_id: 'guardian-app', ...form }) }); }
async function enter(phone) {
  await http('POST', `${CORE}/auth/otp`, { body: { phone } });
  const code = await until('رمز ولي الأمر', async () => (await http('GET', `${CORE}/dev/messages?to=${encodeURIComponent(`+966${phone.slice(1)}`)}`)).find((m) => m.parameters?.code)?.parameters.code);
  return guardianTokens({ grant_type: 'urn:edu-erp:grant-type:otp', phone, code });
}

// ------------------------------------------------------------------ يوم من العمل
async function work() {
  for (const [key, school] of Object.entries(state.schools)) {
    const [head, cashier, nurse] = ['head', 'cashier', 'nurse'].map((r) => who(key, r));
    await cashier.call('POST', '/fees/till', { opening_float: 300 });
    const owing = Object.entries(guardians(school.id)).map(([id, money]) => [id, Number(money.split(' ')[0])]);
    await each(owing.filter((_, i) => i % 3 !== 0), ([id, amount], ) => pay(cashier, id, amount > 9000 ? 5000 : amount), 3);
    const students = (await head.call('GET', '/students?page=1&page_size=20')).items;
    await each(students.slice(0, 5), (s) => nurse.call('PUT', `/students/${s.id}/health`, { allergies: `حساسية ${s.legal_name.ar}`, conditions: null, medications: 'بخاخ', transport_safety_notes: null }));
    school.health = [students[0].id, `حساسية ${students[0].legal_name.ar}`];
    const issued = [];
    for (const s of students.slice(0, 6)) issued.push(await head.call('POST', '/documents', { student_id: s.id, kind: 'enrollment', visible_to_guardian: true }));
    school.documents = [];
    for (const d of issued) school.documents.push([d.id, sha(await opened(head, d.id))]);
    for (const section of (await head.call('GET', `/attendance/sections?date=${today}`)).sections) {
      const sheet = await head.call('GET', `/attendance/sections/${section.section_id}/days/${today}`);
      await head.call('PUT', `/attendance/sections/${section.section_id}/days/${today}`, { version: null, marks: sheet.students.map((s, i) => ({ student_id: s.student_id, status: i % 9 === 4 ? 'absent' : 'present', minutes_late: null })) });
    }
  }
  const { phones } = state.schools.najd;
  state.refresh = (await enter(phones[0])).refresh_token;
  console.log('   يوم من العمل في المدرستين: دفعات، وحضور، وشهادات، وسجلات صحية، وولي أمر داخل تطبيقه');
}

const opened = async (person, id) => Buffer.from(await (await fetch(`${SIS}/${(await person.call('GET', `/documents/${id}/link`)).path}`)).arrayBuffer());

// ------------------------------------------------------------------ النسخة
/** من لحظة رد الخدمة على أمين الصندوق إلى ظهور إيصاله في النسخة. */
async function lag() {
  const { najd } = state.schools;
  const cashier = who('najd', 'cashier');
  const guardian = Object.keys(guardians(najd.id))[0];
  const delays = [];
  for (let i = 0; i < 20; i++) {
    const receipt = await pay(cashier, guardian, 1);
    const from = performance.now();
    while (sql('sis', `SELECT count(*) FROM fees.payment WHERE receipt_number = '${receipt}' AND tenant_id = '${najd.id}'`, COPY_PORT) === '0') await sleep(5);
    delays.push(Math.round(performance.now() - from));
  }
  delays.sort((a, b) => a - b);
  console.log(`   تأخر النسخة في 20 دفعة: وسيطه ${delays[10]} مللي ثانية، وأبعده ${delays.at(-1)}`);
  state.lag = { median_ms: delays[10], max_ms: delays.at(-1) };
  check('كل إيصال في النسخة قبل 15 دقيقة بكثير', delays.at(-1) < 60_000);
}

const PRINTS = `SELECT n.nspname || '.' || c.relname, (xpath('/row/h/text()', query_to_xml(format('SELECT count(*) || '':'' || coalesce(md5(string_agg(md5(t::text), '''' ORDER BY md5(t::text))), '''') AS h FROM %I.%I t', n.nspname, c.relname), true, true, '')))[1]::text
  FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace WHERE c.relkind IN ('r', 'p') AND NOT c.relispartition AND n.nspname NOT LIKE 'pg\\_%' AND n.nspname <> 'information_schema' AND c.relname <> 'flyway_schema_history' ORDER BY 1`;
const prints = (db, port) => Object.fromEntries(sql(db, PRINTS, port).split('\n').map((l) => l.split('|')));
/** كل جدول في القاعدتين، عددًا وبصمة. المهام الدورية تكتب، فيُنتظر هدوء يتطابق فيه الطرفان. */
async function identical() {
  for (const db of ['core', 'sis']) {
    let different, tables;
    for (let i = 0; i < 30; i++) {
      const [a, b] = [prints(db), prints(db, COPY_PORT)];
      tables = Object.values(a).filter((v) => !v.startsWith('0:')).length;
      different = Object.keys({ ...a, ...b }).filter((t) => a[t] !== b[t]).map((t) => `${t} ${a[t]} ${b[t]}`);
      if (!different.length) break;
      await sleep(500);
    }
    check(`${db}: كل جدول في النسخة كالأصل (${tables} جدولًا فيها صفوف)`, !different.length, different.join('، '));
  }
}

/** نسخ إدارة الطلاب متوقف والنواة تُنسخ: ما يُعمل الآن في إدارة الطلاب يضيع، وما في النواة يبقى. */
async function cut() {
  const { najd } = state.schools;
  const [head, cashier] = [who('najd', 'head'), who('najd', 'cashier')];
  await head.token(); // واحدة بعد الأخرى: الدخول قد يقدّم الساعة دقيقة، فيفسد رمز من يدخل معه
  await cashier.token();
  state.before = Object.fromEntries(Object.entries(state.schools).map(([key, s]) => [key, guardians(s.id)]));
  state.receipts = sql('sis', `SELECT receipt_number FROM fees.payment WHERE tenant_id = '${najd.id}' ORDER BY 1`).split('\n');
  state.lost = [];
  const until8 = performance.now() + 8000;
  state.teacher = 'teacher@najd.test';
  await staff('najd', 'teacher', { name: 'معلمة العلوم', kind: 'teacher' }, () => head.token());
  await register(head, najd, 'طالبة الدقيقة الأخيرة', '0531999999', '1000000008');
  await until('وصول المعلمة إلى إدارة الطلاب', async () => (await head.call('GET', '/academic/teachers')).length === 1);
  state.lostDocument = (await head.call('POST', '/documents', { student_id: najd.health[0], kind: 'enrollment', visible_to_guardian: true })).number;
  while (performance.now() < until8) {
    state.lost.push([await pay(cashier, Object.keys(state.before.najd)[1], 10), real()]);
    await sleep(100);
  }
  console.log(`   والنسخ مقطوع: ${state.lost.length} دفعة، وطالبة، وشهادة، ومعلمة قبلت دعوتها`);
}

// ------------------------------------------------------------------ بعد الضياع
async function after() {
  const lostAt = Number(process.env.DRILL_LOST_AT);
  const { najd } = state.schools;
  const [head, cashier, nurse] = ['head', 'cashier', 'nurse'].map((r) => who('najd', r));

  for (const [key, school] of Object.entries(state.schools)) same(`${key}: رصيد كل ولي أمر كما كان عند آخر ما نُسخ`, guardians(school.id), state.before[key]);
  const kept = new Set(sql('sis', `SELECT receipt_number FROM fees.payment WHERE tenant_id = '${najd.id}'`).split('\n'));
  same('كل إيصال قبل الانقطاع موجود، وما بعده وحده ضاع', [state.receipts.every((r) => kept.has(r)), state.lost.filter(([r]) => kept.has(r)).length], [true, 0]);
  const gap = Math.round((lostAt - state.lost[0][1]) / 1000);

  // ولي أمر كان داخلًا: جلسته تتجدد بلا رمز جديد
  const guardian = await guardianTokens({ grant_type: 'refresh_token', refresh_token: state.refresh });
  const mine = await http('GET', `${SIS}/my/invoices`, { token: guardian.access_token });
  check('ولي الأمر ما زال داخل تطبيقه ويرى فواتيره', mine.items.length > 0);

  // موظفة تدخل بكلمة مرورها وتطبيق مصادقتها، ثم أول دفعة
  const receipt = await pay(cashier, Object.keys(state.before.najd)[1], 100);
  const back = Math.round((real() - lostAt) / 1000);
  check(`أول دفعة بعد ${back} ثانية من ضياع المنطقة`, back < 24 * 3600);
  same('رقمها قفز فوق كل ما قد يكون ضاع', receipt, 'RC-2026-010001');
  const again = await issue(head, najd.year, DUE[1]);
  const numbers = sql('sis', `SELECT min(number), count(*), count(DISTINCT number) FROM fees.invoice WHERE tenant_id = '${najd.id}' AND due_on = '${DUE[1]}'`).split('|');
  same('فواتير القسط الثاني بأرقام جديدة', numbers, ['FEE-2026-010001', String(again), String(again)]);
  await until('إبلاغ الهيئة بفواتير القسط الثاني', () => sql('sis', `SELECT count(*) FROM einvoice.zatca_document WHERE status = 'pending'`) === '0', 60);
  same('سلسلة الفواتير الإلكترونية متصلة عبر الضياع', sql('sis', `SELECT count(*) FROM einvoice.zatca_document d LEFT JOIN einvoice.zatca_document p ON p.tenant_id = d.tenant_id AND p.icv = d.icv - 1 WHERE d.icv > 1 AND p.invoice_hash IS DISTINCT FROM d.previous_hash`), '0');

  for (const [key, school] of Object.entries(state.schools)) {
    const person = who(key, 'head');
    const found = [];
    for (const [id] of school.documents) found.push([id, sha(await opened(person, id))]);
    same(`${key}: شهاداتها تُفتح كما صدرت`, found, school.documents);
  }
  same('السجل الصحي يُفك بمفتاحه', (await nurse.call('GET', `/students/${najd.health[0]}/health`)).allergies, najd.health[1]);

  // معلمة عرفتها النواة ولم تصل نسخة إدارة الطلاب: الحدث يُنشر ثانية
  await until('وصول المعلمة إلى إدارة الطلاب من الحدث المعاد نشره', async () => (await head.call('GET', '/academic/teachers')).length === 1);
  check('معلمة قبلت دعوتها والنسخ مقطوع ظهرت في المدرسة وحدها', true);
  // والطالبة التي ضاعت تُسجَّل ثانية، ووليّها هو نفسه
  await register(head, najd, 'طالبة الدقيقة الأخيرة', '0531999999', '1000000008');
  const father = await enter('0531999999');
  await until('الطالبة في تطبيق وليها', async () => (await http('GET', `${SIS}/my/children`, { token: father.access_token })).length === 1);
  same('ولي أمرها حساب واحد', sql('core', "SELECT count(DISTINCT person_id) FROM identity.person_identifier WHERE value_normalized = '+966531999999'"), '1');
  const reissued = (await head.call('POST', '/documents', { student_id: najd.health[0], kind: 'enrollment', visible_to_guardian: true })).number;
  check(`شهادة ضاعت برقم ${state.lostDocument}، وبديلها ${reissued}`, reissued === 'DOC-2026-010001');

  for (const key of Object.keys(state.schools)) {
    const { last } = await who(key, 'head').call('POST', '/fees/reconciliation');
    check(`${key}: المطابقة اليومية بلا فروق، والفجوة في الأرقام موثقة`, last.difference_count === 0, JSON.stringify(last.differences));
  }
  await until('نشر كل الأحداث', () => ['core', 'sis'].every((db) => sql(db, 'SELECT count(*) FROM platform.outbox WHERE published_at IS NULL') === '0'));
  check('كل الأحداث نُشرت على الوسيط الجديد', true);

  const summary = { lag_ms: state.lag, link_down_s: gap, lost_payments: state.lost.length, first_payment_after_s: back };
  writeFileSync(join(process.env.SEM_OUT, 'summary.json'), JSON.stringify(summary, null, 2));
  console.log(`\n   ضاع ما عُمل في ${gap} ثانية انقطع فيها النسخ (${state.lost.length} دفعة)، والعمل عاد بعد ${back} ثانية. الهدف: 15 دقيقة، و24 ساعة.`);
}

await { open, work, lag, same: identical, cut, after }[phase]();
Object.assign(state, { secrets, used });
writeFileSync(FILE, JSON.stringify(state, null, 1));
if (failed) { console.log(`\n${failed} فحوص فشلت`); process.exit(1); }
