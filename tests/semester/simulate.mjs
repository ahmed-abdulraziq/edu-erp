// يعيش الفصل يومًا بيوم على الخدمات الحقيقية (يشغّله run.sh)، ويقارنها كل يوم بالدفتر المستقل.
// كل يوم: الساعة 2 صباحًا المطابقة اليومية، ثم 9 صباحًا الإصدار والتذكيرات الآلية، ثم ما يفعله الناس: حضور، ودفع، وتسجيل، وخروج.
import { execFileSync } from 'node:child_process';
import { createHmac, randomUUID } from 'node:crypto';
import { closeSync, openSync, readSync, writeFileSync, writeSync } from 'node:fs';
import { join } from 'node:path';
import { readSheet, writeSheet } from '../../apps/web/e2e/xlsx.mjs';
import { addDays, Ledger, PLANS, riyals } from './ledger.mjs';
import { Families, idNumber, random as seeded } from './school.mjs';

const CORE = `http://localhost:${process.env.SEM_CORE_PORT}`;
const SIS = `http://localhost:${process.env.SEM_SIS_PORT}`;
const MAIL = `http://localhost:${process.env.SEM_MAIL_PORT}`;
const OUT = process.env.SEM_OUT;
const TERM = { from: '2026-08-23', to: '2027-01-07' };
const UNTIL = process.env.UNTIL ?? TERM.to;
const RESTORE_DAY = '2027-01-03'; // يوم إصدار القسط الثاني
const NO_SCHOOL = new Set(['2026-09-23', ...[...Array(5).keys()].map((i) => addDays('2026-11-22', i))]); // اليوم الوطني، وإجازة الخريف
const XLSX = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const started = performance.now();

// ------------------------------------------------------------- الفحوص والساعة
const failed = [];
let checks = 0;
const check = (label, ok, detail = '') => {
  checks++;
  if (!ok) failed.push(`${label}: ${detail}`);
  return ok;
};
const say = (text) => console.log(`${today}  ${text}`);
const same = (label, product, ledger) => check(label, JSON.stringify(product) === JSON.stringify(ledger), `المنتج ${JSON.stringify(product)}، والدفتر ${JSON.stringify(ledger)}`);

let today = '2026-08-16';
/** يقدّم ساعة المنظومة كلها إلى وقت بتوقيت الرياض. لا ترجع أبدًا. */
async function clockTo(day, time) {
  const ahead = Math.ceil((Date.parse(`${day}T${time}:00+03:00`) - Date.now()) / 1000);
  if (ahead > 0) {
    const now = Buffer.alloc(8);
    const file = openSync(process.env.SEM_CLOCK, 'r+');
    readSync(file, now, 0, 8, 0);
    now.writeBigInt64LE(now.readBigInt64LE() + BigInt(ahead));
    writeSync(file, now, 0, 8, 0); // في مكانه: كل برنامج يرى الملف نفسه في ذاكرته
    closeSync(file);
  }
  today = day;
}
const pg = (db, sql, port = process.env.SEM_PG_PORT) => execFileSync('psql', ['-X', '-h', 'localhost', '-p', port, '-U', 'postgres', '-d', db, '-At', '-v', 'ON_ERROR_STOP=1', '-c', sql],
  { env: { PATH: process.env.PATH, PGPASSWORD: 'postgres' }, stdio: ['ignore', 'pipe', 'pipe'] }).toString().trim();
const sis = (sql) => pg('edu_sis', sql);
async function until(what, probe, seconds = 30) {
  const limit = performance.now() + seconds * 1000;
  for (;;) {
    const value = await probe();
    if (value) return value;
    if (performance.now() > limit) throw new Error(`${today}: ${what} لم يحدث خلال ${seconds} ث`);
    await sleep(60);
  }
}
/** بالتوازي بحد، فيبقى الحمل كمدرسة لا كاختبار حمل. */
async function each(items, run, width = 8) {
  const queue = [...items];
  await Promise.all(Array.from({ length: width }, async () => {
    while (queue.length) await run(queue.shift());
  }));
}

// ------------------------------------------------------------- الدخول والواجهات
const secrets = {};
const used = {};
function totp(secret) {
  const alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';
  const bits = [...secret.replace(/=+$/, '')].map((c) => alphabet.indexOf(c).toString(2).padStart(5, '0')).join('');
  const counter = Buffer.alloc(8);
  counter.writeBigUInt64BE(BigInt(Math.floor(Date.now() / 30000)));
  const mac = createHmac('sha1', Buffer.from(bits.match(/.{8}/g).map((b) => parseInt(b, 2)))).update(counter).digest();
  return String((mac.readUInt32BE(mac.at(-1) & 0xf) & 0x7fffffff) % 1_000_000).padStart(6, '0');
}
async function http(method, url, { body, form, token, raw } = {}) {
  const response = await fetch(url, {
    method, redirect: 'manual',
    headers: { ...(body ? { 'Content-Type': 'application/json' } : {}), ...(token ? { Authorization: `Bearer ${token}` } : {}) },
    body: form ?? (body ? JSON.stringify(body) : undefined),
  });
  if (raw) return response;
  const text = await response.text();
  if (!response.ok) throw new Error(`${today} ${method} ${url}: ${response.status} ${text.slice(0, 500)}`);
  return text ? JSON.parse(text) : undefined;
}
async function signIn(login, password, clientId = 'staff-portal') {
  const step1 = await http('POST', `${CORE}/auth/password`, { body: { login, password } });
  let mfa = step1.mfa_token;
  if (step1.mfa === 'enroll') {
    const setup = await http('POST', `${CORE}/auth/mfa/totp/setup`, { body: { mfa_token: mfa } });
    [secrets[login], mfa] = [setup.secret, setup.mfa_token];
  }
  if (used[login] === Math.floor(Date.now() / 30000)) await clockTo(today, new Date(Date.now() + 3 * 3600_000 + 60_000).toISOString().slice(11, 16));
  used[login] = Math.floor(Date.now() / 30000);
  const form = new URLSearchParams({ grant_type: 'urn:edu-erp:grant-type:mfa', client_id: clientId, mfa_token: mfa, code: totp(secrets[login]) });
  return (await http('POST', `${CORE}/connect/token`, { form })).access_token;
}
/** موظف يدخل حين يحتاج: رمزه عشر دقائق، والساعة تقفز. */
class Person {
  constructor(login, password) { Object.assign(this, { login, password, until: 0 }); }
  async token() {
    if (Date.now() > this.until) {
      this.signing ??= signIn(this.login, this.password).then((t) => { this.value = t; this.until = Date.now() + 8 * 60_000; }).finally(() => { this.signing = null; });
      await this.signing;
    }
    return this.value;
  }
  async call(method, path, body) { return http(method, `${SIS}${path}`, { body, token: await this.token() }); }
  async upload(path, rows, fields = {}) {
    const form = new FormData();
    form.append('file', new Blob([writeSheet(rows)], { type: XLSX }), 'file.xlsx');
    for (const [k, v] of Object.entries(fields)) form.append(k, v);
    return http('POST', `${SIS}${path}`, { form, token: await this.token() });
  }
}
async function hire(email, password, invite) {
  await invite();
  const mail = await until(`دعوة ${email}`, async () => (await http('GET', `${MAIL}/api/v1/search?query=${encodeURIComponent(`to:"${email}"`)}`)).messages?.[0]);
  const { Text } = await http('GET', `${MAIL}/api/v1/message/${mail.ID}`);
  await http('POST', `${CORE}/auth/invitations/accept`, { body: { token: decodeURIComponent(Text.match(/accept-invitation\?token=([\w.~%-]+)/)[1]), password } });
  return new Person(email, password);
}

// ------------------------------------------------------------- المدرسة
const GRADE_FEES = (g) => (g === 0 ? { tuition: 12_350.55, books: 400, activities: 612.35, uniform: 350 } : g <= 6 ? { tuition: 15_275.25, books: 512.5, activities: 800, uniform: 400 }
  : g <= 9 ? { tuition: 18_333.33, books: 650, activities: 925.75, uniform: 450 } : { tuition: 21_499.99, books: 800, activities: 1_000, uniform: 450 });

class School {
  constructor({ key, name, families, prefix, seed, policy, cap }) {
    Object.assign(this, { key, name, policy, cap, prefix });
    this.people = new Families(seed, prefix);
    this.random = this.people.random;
    this.families = Array.from({ length: families }, () => this.people.family());
    this.ledger = new Ledger({ fees: Object.fromEntries([...Array(13).keys()].map((g) => [g, GRADE_FEES(g)])), cap, policy, startsOn: TERM.from, months: 10 });
    this.agenda = new Map(); // يوم ← ما سيحدث فيه
    this.attendance = { sheets: 0, present: 0, absent: 0, late: 0, excused: 0 };
    this.tills = [];
    this.online = 0;
  }

  plan(day, run) { this.agenda.set(day, [...(this.agenda.get(day) ?? []), run]); }
  get tenant() { return this.id; }

  /** أسبوع التجهيز: كل شيء من ملفات Excel، كما في دليل تجهيز المدرسة. */
  async open(operator) {
    const created = await http('POST', `${CORE}/ops/schools`, { body: { name: this.name, short_code: this.key, campuses: [{ code: 'main', name: { ar: 'المبنى الرئيسي', en: 'Main' } }] }, token: operator });
    this.id = created.tenant_id;
    await http('POST', `${CORE}/ops/schools/${this.id}/trial`, { body: { plan: 'sis-complete', committed_quantity: 500 }, token: operator });
    const mail = (role) => `${role}@${this.key}.test`;
    this.admin = await hire(mail('head'), 'semester-head-password', () => http('POST', `${CORE}/ops/schools/${this.id}/admins`, { body: { email: mail('head'), display_name: { ar: 'مديرة المدرسة', en: 'Head' } }, token: operator }));
    this.cashier = await hire(mail('cashier'), 'semester-cashier-password', async () => http('POST', `${CORE}/staff/invitations`, { body: { email: mail('cashier'), display_name: { ar: 'أمين الصندوق', en: 'Cashier' }, role: 'cashier' }, token: await this.admin.token() }));
    const admin = this.admin;
    await until('وصول المدرسة إلى إدارة الطلاب', async () => { try { return (await admin.call('GET', '/fees/settings')).configured; } catch { return false; } });

    const structure = await admin.call('POST', '/academic/structure/template', { stages: null });
    this.grades = structure.stages.flatMap((s) => s.grades).sort((a, b) => a.order - b.order);
    this.year = await admin.call('POST', '/academic/years', { code: '2026-2027', starts_on: TERM.from, ends_on: '2027-06-24', terms: [{ code: 'T1', starts_on: TERM.from, ends_on: TERM.to }, { code: 'T2', starts_on: '2027-01-17', ends_on: '2027-06-24' }] });
    await admin.call('POST', `/academic/years/${this.year.id}/status`, { status: 'open' });

    // الطلاب من ملف المدرسة، وفيه خطأ واحد معروف وشعب لا وجود لها بعد
    const children = this.families.flatMap((f) => f.children);
    const section = (c) => `${this.grades[c.grade].code}-${c.male ? 'ب' : 'أ'}`;
    const file = (wrong) => [['اسم الطالب', 'رقم الهوية', 'الجنسية', 'تاريخ الميلاد', 'الجنس', 'الصف', 'الفصل', 'ولي الأمر', 'القرابة', 'الجوال'],
      ...children.map((c, i) => [c.name, wrong && i === 5 ? '1234567890' : c.id, c.saudi ? 'سعودي' : 'مصري', c.birth, c.male ? 'ذكر' : 'أنثى', this.grades[c.grade].name.ar, section(c), c.guardian, 'أب', `0${c.phone.slice(1)}`])];
    const bad = await admin.upload('/imports/students', file(true));
    check('الملف بخطأ معروف يُرفض بسببه', bad.issues.some((i) => i.code === 'invalid_id_number'), JSON.stringify(bad.issues.slice(0, 2)));
    let good = await admin.upload('/imports/students', file(false));
    this.sectionCount = new Set(children.map(section)).size;
    same('الشعب الناقصة في الملف', good.missing_sections.length, this.sectionCount);
    good = await admin.call('POST', `/imports/students/${good.id}/sections`, { capacity: 30 });
    same('الملف سليم بعد إنشاء الشعب', good.errors, 0);
    if (good.errors) console.log(JSON.stringify(good.issues.slice(0, 2)), good.missing_sections.slice(0, 3));
    await admin.call('POST', `/imports/students/${good.id}/commit`, {});
    for (const c of children) this.ledger.enroll({ ...c });
    await this.learnIds();

    // الرسوم والفوترة والبوابة
    const setup = await admin.call('GET', `/fees/years/${this.year.id}/setup`);
    await admin.call('PUT', `/fees/years/${this.year.id}/setup`, {
      ...setup, approve: true, options: { ...setup.options, discount_cap_percent: this.cap, withdrawal_policy: this.policy },
      grades: this.grades.map((g) => ({ grade_id: g.id, amounts: Object.entries(GRADE_FEES(g.order)).map(([item_code, amount]) => ({ item_code, amount })) })),
    });
    await admin.call('PUT', '/einvoice/seller', { registration_name: this.name.ar, vat_number: '399999999900003', commercial_registration: '1010010000', street: 'طريق الملك فهد', building_number: '1234', district: 'العليا', city: 'الرياض', postal_zone: '12211' });
    const plans = (await admin.call('GET', `/fees/years/${this.year.id}/setup`)).plans;
    await each([...this.ledger.students.values()].filter((s) => s.plan !== 'termly'), (s) => admin.call('PUT', `/students/${s.id}/fees/plan`, { plan_id: plans.find((p) => p.code === s.plan).id }));

    await admin.call('PUT', '/fees/gateway', { secret_key: `sk_test_${this.key}_semester_simulation` });

    // خصومات ممنوحة: التفوق يُجمع مع الإخوة، والموظفون والمنحة يُقارنان بهما
    const list = [...this.ledger.students.values()];
    await each(list.filter((_, i) => i % 23 === 4), (s) => this.grant(s, 'merit'));
    await each(list.filter((_, i) => i % 41 === 7), (s) => this.grant(s, 'staff'));
    await each(list.filter((_, i) => i % 97 === 11), (s) => this.grant(s, 'scholarship', 40));

    // أرصدة النظام السابق
    const owing = this.families.filter((_, i) => i % 8 === 3).map((f, i) => [f, 750 + i * 312.45]);
    const balances = [['رقم الهوية', 'الاسم', 'الرصيد'], ...owing.map(([f, amount]) => [f.children[0].id, f.children[0].name, amount.toFixed(2)])];
    const reply = await admin.upload('/fees/opening-balances/check', balances);
    same('فحص الأرصدة الافتتاحية', [reply.issues.length, reply.ready.length], [0, owing.length]);
    await admin.upload('/fees/opening-balances', balances, { due_on: '2026-10-01' });
    await this.invoicesArrived(owing.map(([f, amount]) => this.ledger.opening(f.phone, Number(amount.toFixed(2)), '2026-10-01', today)));
    say(`${this.name.ar}: ${children.length} طالبًا لـ ${this.families.length} أسرة في ${this.sectionCount} شعبة من ملفها، و${owing.length} رصيدًا افتتاحيًا`);
  }

  async learnIds() {
    const all = [];
    for (let page = 1; ; page++) {
      const part = await this.admin.call('GET', `/students?page=${page}&page_size=100`);
      all.push(...part.items);
      if (!part.items.length || all.length >= part.total) break;
    }
    for (const s of all) {
      const mine = this.ledger.students.get(s.legal_name.ar);
      if (!mine) continue;
      Object.assign(mine, { id: s.id, section: s.section_id, guardianId: s.financial_guardian?.profile_id ?? mine.guardianId });
      if (mine.guardianId) this.ledger.account(mine.phone).id = mine.guardianId;
    }
  }

  async grant(student, code, value = null) {
    await this.admin.call('POST', `/students/${student.id}/fees/discounts`, { type_code: code, value });
    student.grants[code] = value ?? true;
  }

  // ----------------------------------------------------------- ما يفعله الناس
  /** فواتير صدرت: تُطابق واحدة واحدة، ثم يقرر كل ولي أمر متى وكيف يدفع. */
  async invoicesArrived(issued) {
    if (!issued.length) return;
    const listed = [];
    for (let page = 1; ; page++) {
      const part = await this.admin.call('GET', `/fees/invoices?year_id=${this.year.id}&page=${page}&page_size=200`);
      listed.push(...part.items);
      if (!part.items.length || listed.length >= part.total) break;
    }
    const known = new Set(this.ledger.invoices.map((i) => i.id).filter(Boolean));
    const fresh = listed.filter((i) => !known.has(i.id));
    for (const invoice of issued) {
      const names = [...new Set(invoice.lines.map((l) => l.student))];
      const match = fresh.find((i) => !i.taken && i.due_on === invoice.dueOn && i.is_final === (invoice.kind === 'final') && i.is_opening_balance === (invoice.kind === 'opening')
        && (invoice.kind === 'opening' ? Math.round(i.total * 100) === invoice.total : i.students.length === names.length && i.students.every((s) => names.includes(s.ar))));
      if (!check('لكل فاتورة في الدفتر فاتورة في المنتج', match, `${names} ${invoice.dueOn} ${riyals(invoice.total)}`)) continue;
      match.taken = true;
      Object.assign(invoice, { id: match.id, number: match.number });
      same(`إجمالي ${match.number}`, Math.round(match.total * 100), invoice.total);
      this.decide(invoice);
    }
    same('لا فاتورة زائدة', fresh.filter((i) => !i.taken).map((i) => i.number), []);
  }

  decide(invoice) {
    const r = this.random;
    const day = (from, to) => this.schoolDay(addDays(invoice.dueOn, r.int(from, to)));
    const soon = (d) => (d <= today ? this.schoolDay(addDays(today, 1)) : d);
    const roll = invoice.kind === 'opening' ? 0.4 + r() * 0.6 : r(); // لا رسالة صدور للرصيد الافتتاحي
    if (today === RESTORE_DAY && roll < 0.4) this.plan(today, () => (roll < 0.2 ? this.payOnline(invoice) : this.payAtTill(invoice, 1))); // يوم مزدحم قبل الاستعادة
    else if (roll < 0.38) this.plan(soon(addDays(invoice.dueOn, r.int(-12, 2))), () => this.payOnline(invoice, r.chance(0.12)));
    else if (roll < 0.62) this.plan(soon(day(-8, 1)), () => this.payAtTill(invoice, 1));
    else if (roll < 0.76) {
      this.plan(soon(day(-2, 0)), () => this.payAtTill(invoice, 0.5));
      this.plan(soon(day(18, 40)), () => this.payAtTill(invoice, 1));
    } else if (roll < 0.86) this.plan(soon(day(8, 35)), () => (r.chance(0.5) && invoice.kind !== 'opening' ? this.payOnline(invoice) : this.payAtTill(invoice, 1)));
    else if (roll < 0.94) this.plan(soon(day(-5, 0)), () => this.payAtTill(invoice, 'over'));
    // والباقي لا يدفع
  }

  schoolDay(day) {
    let d = day;
    while ([5, 6].includes(new Date(`${d}T00:00:00Z`).getUTCDay())) d = addDays(d, 1);
    return d;
  }

  /** من رابط الرسالة بلا دخول: صفحة البوابة، ثم إشعارها، ثم الإيصال. */
  async payOnline(invoice, failsFirst = false) {
    const left = Ledger.open(invoice);
    if (left < 100) return;
    const messages = await http('GET', `${CORE}/dev/messages?to=${encodeURIComponent(`+966${invoice.phone.slice(1)}`)}`);
    const link = messages.find((m) => m.parameters.number === invoice.number && m.parameters.link)?.parameters.link;
    if (!check('رابط الدفع وصل في رسالة الفاتورة', link, invoice.number)) return;
    const token = link.split('/pay/')[1];
    const pay = async (outcome) => {
      const { url } = await http('POST', `${SIS}/pay/${token}/checkout`);
      await http('POST', url, { form: new URLSearchParams({ method: 'mada', outcome }), raw: true });
    };
    if (failsFirst) await pay('failed');
    await pay('paid');
    const page = await until('تسجيل الدفعة الإلكترونية', async () => { const p = await http('POST', `${SIS}/pay/${token}/refresh`); return p.outstanding === 0 && p; });
    check('الفاتورة سُددت من الرابط', page.outstanding === 0);
    this.ledger.pay(invoice.phone, left, 'online', today, invoice);
    this.online++;
  }

  async payAtTill(invoice, share) {
    const left = Ledger.open(invoice);
    if (left <= 0) return;
    const amount = share === 'over' ? Math.ceil(left / 100_000) * 100_000 + 50_000 : share === 1 ? left : Math.round(left * share);
    const method = this.random.pick(['cash', 'mada', 'mada', 'bank_transfer']);
    const chosen = this.random.chance(0.5) ? invoice : undefined; // وإلا فالأقدم أولًا
    await this.openTill();
    await this.cashier.call('POST', '/fees/payments', { request_id: randomUUID(), guardian_id: this.ledger.account(invoice.phone).id, amount: riyals(amount), method, invoice_id: chosen?.id ?? null, reference: method === 'bank_transfer' ? `TR${invoice.number}` : null });
    this.ledger.pay(invoice.phone, amount, method, today, chosen);
    if (method === 'cash') this.till.cash += amount;
  }

  async openTill() {
    this.till ??= { cash: 0, opened: this.cashier.call('POST', '/fees/till', { opening_float: 300 }) };
    await this.till.opened;
  }

  async closeTill() {
    if (!this.till) return;
    const { open } = await this.cashier.call('GET', '/fees/till');
    same('النقد المتوقع في الخزينة', Math.round(open.expected_cash * 100), 30_000 + this.till.cash);
    const short = this.tills.length % 17 === 9 ? 5 : 0; // عجز خمسة ريالات بملاحظة، كما يحدث
    await this.cashier.call('POST', '/fees/till/close', { counted_cash: riyals(30_000 + this.till.cash) - short, note: short ? 'نقص خمسة ريالات في العد' : null });
    this.tills.push(this.till.cash);
    this.till = null;
  }

  async register(guardian, child, enrolledOn = today) {
    const g = this.grades[child.grade];
    const existing = this.ledger.account(guardian.phone).id;
    const structure = await this.admin.call('GET', '/academic/structure');
    const section = structure.stages.flatMap((s) => s.grades).find((x) => x.id === g.id).sections.find((s) => s.gender === (child.male ? 'boys' : 'girls') && s.enrolled < s.capacity);
    const person = existing ? { profile_id: existing } : { name: { ar: guardian.name }, phone: `0${guardian.phone.slice(1)}` };
    await this.admin.call('POST', '/students', {
      legal_name: { ar: child.name, en: 'Student' }, birth_date: child.birth, gender: child.male ? 'male' : 'female', nationality: child.saudi ? 'SA' : 'EG', id_type: child.saudi ? 'national_id' : 'iqama', id_number: child.id,
      grade_id: g.id, section_id: section?.id ?? null, enrolled_on: enrolledOn, guardians: [{ ...person, relationship: 'father', is_financially_responsible: true, is_authorized_pickup: true, is_primary_contact: true }],
    });
    this.ledger.enroll({ ...child, plan: 'termly' });
    await this.learnIds();
    this.rosters = null;
    say(`${this.name.ar}: تسجيل ${child.name} ${existing ? '(أخ لمسجَّلين)' : ''}`);
    return this.ledger.students.get(child.name);
  }

  /** من التحق بعد موعد قسط يصدر له بطلب المالية، ويستحق يوم صدوره. */
  async issueLate(dueOn) {
    const url = `/fees/years/${this.year.id}/issuing`;
    const preview = await this.admin.call('GET', `${url}/preview?due_on=${dueOn}`);
    const mine = this.ledger.issue(dueOn, today);
    same('معاينة الإصدار المتأخر', [preview.invoices, Math.round(preview.total * 100)], [mine.length, mine.reduce((s, i) => s + i.total, 0)]);
    await this.admin.call('POST', url, { due_on: dueOn, invoices: preview.invoices, total: preview.total });
    await this.invoicesArrived(mine);
  }

  async leave(student, { on = today, policy, transfer } = {}) {
    if (!student || student.left) return;
    const body = { effective_date: on, fee_policy: policy ?? null };
    await this.admin.call('POST', `/students/${student.id}/${transfer ? 'transfer' : 'withdrawal'}`, transfer ? { ...body, destination_name: 'مدارس الأفق' } : { ...body, reason_code: 'relocation', note: null });
    const before = this.ledger.invoices.length;
    this.ledger.leave(student, on, today, policy);
    student.transferred = !!transfer;
    this.rosters = null;
    const final = this.ledger.invoices.filter((i) => !i.id && i.kind === 'final');
    await this.invoicesArrived(final);
    say(`${this.name.ar}: ${transfer ? 'نقل' : 'انسحاب'} ${student.name}${this.ledger.invoices.length > before ? ' بفاتورة ختامية' : ''}`);
    await this.compareGuardian(student.phone);
  }

  /** أول طالب بخطة وحال: لاختيار حالات خروج مختلفة. */
  find(test) { return [...this.ledger.students.values()].find((s) => !s.left && !s.chosen && test(s, this.ledger.account(s.phone)) && (s.chosen = true)); }

  async correct() {
    const invoice = this.ledger.invoices.find((i) => i.kind === 'installment' && i.id && Ledger.open(i) > 60_000 && !i.credited);
    const { lines } = await this.admin.call('GET', `/fees/invoices/${invoice.id}`);
    const line = invoice.lines.find((l) => l.item === 'tuition' && l.student === invoice.lines[0].student);
    const theirs = lines.find((l) => l.item.ar === 'الرسوم الدراسية' && Math.round((l.amount - l.discount) * 100) === line.net);
    const amount = 33_333;
    await this.admin.call('POST', `/fees/invoices/${invoice.id}/credit-notes`, { request_id: randomUUID(), reason_code: 'correction', note: 'خطأ في الاحتساب', lines: [{ invoice_line_id: theirs.id, amount: riyals(amount) }], release: false });
    this.ledger.credit(invoice, [[line, amount]]);
    this.ledger.settle(this.ledger.account(invoice.phone));
    say(`${this.name.ar}: إشعار دائن بتصحيح على ${invoice.number}`);
    await this.compareGuardian(invoice.phone);
  }

  async refund() {
    const account = [...this.ledger.guardians.values()].find((g) => g.free > 0);
    if (!account) return;
    await this.admin.call('POST', `/fees/accounts/${account.id}/refunds`, { request_id: randomUUID(), amount: riyals(account.free), refunded_on: today, note: 'تحويل بنكي' });
    say(`${this.name.ar}: رد رصيد ${riyals(account.free)} ر.س`);
    this.ledger.refund(account.phone, account.free);
    await this.compareGuardian(account.phone);
  }

  // ----------------------------------------------------------- الحضور
  async attend() {
    if (NO_SCHOOL.has(today) || today < TERM.from) return;
    if (!this.rosters) {
      this.rosters = (await this.admin.call('GET', `/attendance/sections?date=${today}`)).sections.map((x) => x.section_id);
    }
    const totals = this.attendance;
    await each(this.rosters, async (section) => {
      const sheet = await this.admin.call('GET', `/attendance/sections/${section}/days/${today}`);
      if (!sheet.students.length) return;
      const random = seeded(Number(today.replaceAll('-', '')) + this.rosters.indexOf(section)); // الشعب تُسجَّل معًا، والنتيجة نفسها كل مرة
      const marks = sheet.students.map((s) => {
        const roll = random();
        const status = roll < 0.04 ? 'absent' : roll < 0.07 ? 'late' : roll < 0.08 ? 'excused' : 'present';
        return { student_id: s.student_id, status, minutes_late: status === 'late' ? random.int(3, 40) : null };
      });
      const saved = await this.admin.call('PUT', `/attendance/sections/${section}/days/${today}`, { version: null, marks });
      const absent = marks.find((m) => m.status === 'absent');
      if (absent && random.chance(0.1)) { // وصل بعد الحصة الأولى
        Object.assign(absent, { status: 'late', minutes_late: 45 });
        await this.admin.call('PUT', `/attendance/sections/${section}/days/${today}`, { version: saved.version, marks });
        this.corrected = (this.corrected ?? 0) + 1;
      }
      totals.sheets++;
      for (const m of marks) totals[m.status]++;
    }, 6);
  }

  // ----------------------------------------------------------- المقارنة بالدفتر
  async compareGuardian(phone) {
    const account = this.ledger.account(phone);
    const theirs = await this.admin.call('GET', `/fees/accounts/${account.id}`);
    same(`حساب ${phone} (${this.key})`, [Math.round(theirs.outstanding * 100), Math.round(theirs.credit * 100)], [this.ledger.outstanding(phone), account.free]);
    return theirs;
  }

  /** نتيجة المطابقة الليلية: بلا فرق، وإجمالياها كإجماليي الدفتر بعد عمل أمس. */
  async reconciled() {
    await until('المطابقة الليلية', () => sis(`SELECT count(*) FROM fees.reconciliation WHERE tenant_id = '${this.id}' AND local_day = '${today}' AND trigger = 'schedule'`) !== '0');
    const [differences, outstanding, credit] = sis(`SELECT differences, round(outstanding * 100), round(credit * 100) FROM fees.reconciliation WHERE tenant_id = '${this.id}' AND local_day = '${today}' ORDER BY started_at LIMIT 1`).split('|').map(Number);
    if (differences) console.log(sis(`SELECT d.* FROM fees.reconciliation_difference d WHERE d.tenant_id = '${this.id}' LIMIT 5`));
    same(`مطابقة ${today} (${this.key})`, { differences, outstanding, credit }, { differences: 0, ...this.ledger.totals() });
  }

  async closeTerm() {
    const ledger = this.ledger;
    const admin = this.admin;
    say(`إقفال الفصل: ${this.name.ar}`);
    await this.closeTill();
    const manual = await admin.call('POST', '/fees/reconciliation');
    same('مطابقة يوم الإقفال', manual.difference_count ?? manual.last?.difference_count, 0);

    // كل ولي أمر: حسابه وكشفه
    await each(ledger.guardians.values(), async (g) => {
      await this.compareGuardian(g.phone);
      const statement = await admin.call('GET', `/reports/statement/${g.id}?from=2026-08-01&to=${today}`);
      same(`كشف حساب ${g.phone}`, Math.round(statement.closing_balance * 100), ledger.outstanding(g.phone) - g.free);
    });

    // التقارير
    for (const slot of [1, 2]) {
      const report = await admin.call('GET', `/reports/collection?installment=${slot}`);
      const mine = ledger.invoices.filter((i) => i.firstSeq === slot);
      const sum = (f) => mine.reduce((s, i) => s + f(i), 0);
      same(`تقرير تحصيل القسط ${slot}`, [report.totals.invoices, Math.round(report.totals.billed * 100), Math.round(report.totals.collected * 100)], [mine.length, sum((i) => i.total - i.credited), sum((i) => i.paid)]);
    }
    const arrears = await admin.call('GET', '/reports/arrears?page_size=200');
    const late = ledger.arrears(today);
    same('تقرير المتأخرات', [arrears.guardians, Math.round(arrears.overdue * 100), ...Object.values(arrears.aging).map((v) => Math.round(v * 100))], [late.guardians, late.overdue, ...Object.values(late.aging)]);
    const excel = readSheet(Buffer.from(await (await http('GET', `${SIS}/reports/arrears/excel?locale=ar`, { token: await admin.token(), raw: true })).arrayBuffer()));
    check('المتأخرات في ملف Excel بالإجمالي نفسه', excel.some((row) => row.some((c) => Math.round(Number(c) * 100) === late.overdue)), String(riyals(late.overdue)));
    await each(ledger.days, async ([day, methods]) => {
      const report = await admin.call('GET', `/reports/cash?date=${day}`);
      const theirs = Object.fromEntries(report.methods.filter((m) => m.receipts && m.method !== 'online').map((m) => [m.method, [m.receipts, Math.round(m.amount * 100)]]));
      const total = Object.values(methods).reduce((s, m) => [s[0] + m.receipts, s[1] + m.amount], [0, 0]);
      same(`التحصيل اليومي ${day}`, [report.receipts, Math.round(report.total * 100), Math.round(report.online_total * 100)], [...total, methods.online?.amount ?? 0]);
      if (methods.cash) same(`نقد ${day}`, theirs.cash, [methods.cash.receipts, methods.cash.amount]);
    });
    const students = [...ledger.students.values()];
    const heads = (await admin.call('GET', '/reports/students')).totals;
    same('أعداد الطلاب', [heads.enrolled, heads.male, heads.saudi, heads.withdrawn, heads.transferred],
      [students.filter((s) => !s.left).length, students.filter((s) => !s.left && s.male).length, students.filter((s) => !s.left && s.saudi).length, students.filter((s) => s.left && !s.transferred).length, students.filter((s) => s.transferred).length]);
    const attendance = (await admin.call('GET', `/reports/attendance?from=${TERM.from}&to=${today}`)).totals;
    const kinds = ['sheets', 'present', 'absent', 'late', 'excused'];
    same('تقرير الحضور', kinds.map((k) => attendance[k]), kinds.map((k) => this.attendance[k]));

    // المستندات: ترقيم بلا فجوة، وسلسلة فاتورة كاملة مبلَّغة، ورسائل كل حدث
    const numbers = (table, column, where = 'true') => sis(`SELECT count(*), coalesce(max(right(${column}, 6)::int), 0) FROM ${table} WHERE tenant_id = '${this.id}' AND ${where}`).split('|').map(Number);
    const payments = [...ledger.days.values()].flatMap((d) => Object.values(d)).reduce((s, m) => s + m.receipts, 0);
    same('الفواتير بلا فجوة', numbers('fees.invoice', 'number', "status = 'issued'"), [ledger.invoices.length, ledger.invoices.length]);
    same('الإيصالات بلا فجوة', numbers('fees.payment', 'receipt_number', "status = 'succeeded'"), [payments, payments]);
    same('الإشعارات الدائنة بلا فجوة', numbers('fees.credit_note', 'number'), [ledger.creditNotes.length, ledger.creditNotes.length]);
    const taxable = ledger.invoices.filter((i) => i.kind !== 'opening').length + ledger.creditNotes.length;
    await until('إبلاغ الهيئة بكل المستندات', () => sis(`SELECT count(*) FROM einvoice.zatca_document WHERE tenant_id = '${this.id}' AND status = 'pending'`) === '0');
    same('سلسلة فاتورة', sis(`SELECT count(*), max(icv), count(*) FILTER (WHERE status = 'reported'), count(DISTINCT uuid) FROM einvoice.zatca_document WHERE tenant_id = '${this.id}'`).split('|').map(Number), Array(4).fill(taxable));
    const templates = Object.fromEntries(sis(`SELECT template_code, count(*) FROM fees.guardian_message WHERE tenant_id = '${this.id}' GROUP BY 1`).split('\n').map((l) => [l.split('|')[0], Number(l.split('|')[1])]));
    same('التذكيرات', Object.keys(ledger.reminders).map((t) => templates[t] ?? 0), Object.values(ledger.reminders));
    same('رسائل الفواتير والإيصالات', [templates['fees.invoice_issued'], templates['fees.receipt']], [ledger.invoices.filter((i) => i.kind !== 'opening').length, payments]);
    same('لا رسالة عالقة', sis(`SELECT (SELECT count(*) FROM fees.guardian_message WHERE tenant_id = '${this.id}' AND status NOT IN ('sent', 'skipped')) + (SELECT count(*) FROM attendance.notice WHERE tenant_id = '${this.id}' AND status NOT IN ('sent', 'skipped'))`), '0');
    const t = ledger.totals();
    const billed = ledger.invoices.reduce((s, i) => s + i.total, 0);
    const summary = {
      school: this.name.ar, students: students.length, guardians: ledger.guardians.size, invoices: ledger.invoices.length, billed: riyals(billed), credit_notes: ledger.creditNotes.length, credited: riyals(ledger.creditNotes.reduce((s, n) => s + n.total, 0)),
      payments, online: this.online, collected: riyals([...ledger.guardians.values()].reduce((s, g) => s + g.paid, 0)), outstanding: riyals(t.outstanding), credit: riyals(t.credit), left: students.filter((s) => s.left).length,
      tills: this.tills.length, attendance: this.attendance, reminders: ledger.reminders, messages: templates,
    };
    console.log(`    ${JSON.stringify(summary)}`);
    return summary;
  }
}

// ------------------------------------------------------------- الفصل
async function main() {
  const operator = await signIn('ops@edu-erp.local', 'dev-only-operator', 'ops-console');
  const big = new School({ key: 'nukhba', name: { ar: 'مدارس النخبة', en: 'Al-Nukhba Schools' }, families: 165, prefix: '11', seed: 2026, policy: 'prorate_credit', cap: 18 });
  const small = new School({ key: 'riyada', name: { ar: 'مدرسة الريادة', en: 'Al-Riyada School' }, families: 32, prefix: '22', seed: 7, policy: 'cancel_unissued', cap: 30 });
  const schools = [big, small];
  for (const s of schools) await s.open(operator);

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
  small.plan('2026-10-05', async () => { const f = small.people.family(1); await small.register(f, f.children[0]); await small.issueLate('2026-09-15'); });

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
  small.plan('2026-09-29', () => small.leave(small.find((s) => s.plan === 'termly' && billed(s))));
  small.plan('2026-11-29', () => small.leave(small.find((s) => s.plan === 'monthly' && billed(s))));
  small.plan('2026-12-15', () => small.leave(small.find((s) => billed(s)), { policy: 'prorate_credit' }));

  big.plan('2026-10-14', () => big.correct());
  big.plan('2026-10-28', () => big.refund());
  big.plan('2026-11-01', () => big.grant(big.find((s) => !s.grants.merit), 'merit')); // يسري على القسط التالي وحده
  big.plan('2026-12-02', () => big.correct());

  const spent = {};
  let mark = performance.now();
  const lap = (phase) => { const now = performance.now(); spent[phase] = (spent[phase] ?? 0) + now - mark; mark = now; };
  for (today = addDays(today, 1); today <= UNTIL; ) {
    const day = today;
    mark = performance.now();
    await clockTo(day, '02:01');
    for (const s of schools) await s.reconciled();
    lap('night');
    if (day === RESTORE_DAY) (await import('./restore.mjs')).backup({ pg, say });
    await clockTo(day, '09:01');
    for (const s of schools) {
      await until('الإصدار والتذكير الآليان', () => sis(`SELECT count(*) FROM fees.settings WHERE tenant_id = '${s.id}' AND reminded_on = '${day}' ${Ledger.inLead(day).length ? `AND auto_issued_on = '${day}'` : ''}`) === '1');
    }
    lap('morning');
    for (const s of schools) {
      const due = s.ledger.remind(day);
      const issued = s.ledger.autoIssue(day);
      if (issued.length) say(`${s.name.ar}: صدر آليًا ${issued.length} فاتورة${due ? `، و${due} تذكيرًا` : ''}`);
      await s.invoicesArrived(issued);
      const weekday = new Date(`${day}T00:00:00Z`).getUTCDay();
      lap('invoices');
      if (weekday < 5) await s.attend();
      lap('attendance');
      if (issued.length) await until('رسائل الفواتير', () => sis(`SELECT count(*) FROM fees.guardian_message WHERE tenant_id = '${s.id}' AND status = 'waiting'`) === '0');
      const events = s.agenda.get(day) ?? [];
      for (const run of events) await run();
      await s.closeTill();
      lap('people');
    }
    if (day === RESTORE_DAY) await (await import('./restore.mjs')).drill({ pg, sis, say, check, same, until, each, big, small, sleep });
    if (day === addDays(RESTORE_DAY, 1)) (await import('./restore.mjs')).refused({ say, same, big });
    if (day.endsWith('-01')) say(`${checks} فحصًا حتى الآن، والفروق ${failed.length}، في ${((performance.now() - started) / 1000).toFixed(0)} ث`);
    if (failed.length > 20) break;
    if (process.env.LAPS && day.endsWith('-10')) console.log(Object.entries(spent).map(([k, v]) => `${k} ${(v / 1000).toFixed(0)}s`).join(', '));
    if (day === UNTIL) break;
    today = addDays(day, 1);
  }

  const summaries = [];
  if (UNTIL === TERM.to) {
    for (const s of schools) summaries.push(await s.closeTerm());
    const waiting = () => [sis('SELECT count(*) FROM platform.outbox WHERE published_at IS NULL'), pg('edu_core', 'SELECT count(*) FROM platform.outbox WHERE published_at IS NULL')];
    await until('نشر كل الأحداث', () => waiting().every((n) => n === '0')).catch(() => {});
    same('لا حدث لم يُنشر', waiting(), ['0', '0']);
    const dead = execFileSync('docker', ['exec', 'edu-sem-mq', 'rabbitmqctl', '-q', 'list_queues', 'name', 'messages']).toString().split('\n').filter((l) => /dlq|dead/i.test(l) && !/\t0$/.test(l));
    same('لا حدث في طابور الرسائل الفاشلة', dead, []);
  }
  console.log(Object.entries(spent).map(([k, v]) => `${k} ${(v / 1000).toFixed(0)}s`).join(', '));
  const seconds = Math.round((performance.now() - started) / 1000);
  writeFileSync(join(OUT, 'summary.json'), JSON.stringify({ from: '2026-08-16', to: UNTIL, checks, differences: failed.length, seconds, schools: summaries }, null, 1));
  console.log(failed.length ? `\nفروق (${failed.length} من ${checks} فحصًا):\n${failed.slice(0, 30).join('\n')}` : `\nالفصل اكتمل بلا فرق: ${checks} فحصًا في ${seconds} ث.`);
  process.exit(failed.length ? 1 : 0);
}

main().catch((e) => {
  console.error(e);
  for (const f of failed.slice(0, 20)) console.error(f);
  process.exit(1);
});
