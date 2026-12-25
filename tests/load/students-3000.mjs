// معيار المرحلة 1 من 1أ: البحث والتصفية في 3,000 طالب ضمن هدف القراءة (p95 ≤ 300 ms، docs/quality-targets-ar.md).
// على المنظومة المحلية: ينشئ مدرسة بهيكلها وشعبها، ويسجّل 3,000 طالب عبر الواجهة نفسها (كل تسجيل ينشئ ملفاته
// في النواة)، ثلثهم إخوة بولي أمر مشترك، ثم يوزعهم على الشعب تلقائيًا، ثم يقيس زمن البحث والتصفية.
//
//   node tests/load/students-3000.mjs        (CORE_URL وSIS_URL وMAILPIT_URL اختيارية)
import { createHmac, randomUUID } from 'node:crypto';
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { homedir } from 'node:os';
import { join } from 'node:path';

const CORE = process.env.CORE_URL ?? 'http://localhost:8081';
const SIS = process.env.SIS_URL ?? 'http://localhost:8082';
const MAILPIT = process.env.MAILPIT_URL ?? 'http://localhost:8025';
const COUNT = Number(process.env.STUDENTS ?? 3000);
const WORKERS = 8;
const STATE = join(homedir(), '.edu-erp-demo.json');
const state = existsSync(STATE) ? JSON.parse(readFileSync(STATE, 'utf8')) : {};
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

function totp(secret, at = Date.now()) {
  const alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';
  let bits = '';
  for (const c of secret.replace(/=+$/, '')) bits += alphabet.indexOf(c).toString(2).padStart(5, '0');
  const key = Buffer.from(bits.match(/.{8}/g).map((b) => parseInt(b, 2)));
  const counter = Buffer.alloc(8);
  counter.writeBigUInt64BE(BigInt(Math.floor(at / 30000)));
  const mac = createHmac('sha1', key).update(counter).digest();
  const offset = mac[mac.length - 1] & 0xf;
  return String((mac.readUInt32BE(offset) & 0x7fffffff) % 1_000_000).padStart(6, '0');
}
async function freshTotp(secret) {
  const key = `step:${secret}`;
  if (state[key] === Math.floor(Date.now() / 30000)) await sleep(30000 - (Date.now() % 30000) + 500);
  state[key] = Math.floor(Date.now() / 30000);
  writeFileSync(STATE, JSON.stringify(state));
  return totp(secret);
}

async function call(method, url, body, token, headers = {}) {
  const response = await fetch(url, {
    method,
    headers: { ...(body ? { 'Content-Type': 'application/json' } : {}), ...(token ? { Authorization: `Bearer ${token}` } : {}), ...headers },
    body: body ? JSON.stringify(body) : undefined,
  });
  const text = await response.text();
  if (!response.ok) throw new Error(`${method} ${url}: ${response.status} ${text}`);
  return text ? JSON.parse(text) : undefined;
}

async function signIn(login, password, clientId) {
  const step1 = await call('POST', `${CORE}/auth/password`, { login, password });
  let mfa = step1.mfa_token;
  if (step1.mfa === 'enroll') {
    const setup = await call('POST', `${CORE}/auth/mfa/totp/setup`, { mfa_token: mfa });
    state[login] = setup.secret;
    mfa = setup.mfa_token;
  }
  const response = await fetch(`${CORE}/connect/token`, {
    method: 'POST',
    body: new URLSearchParams({ grant_type: 'urn:edu-erp:grant-type:mfa', client_id: clientId, mfa_token: mfa, code: await freshTotp(state[login]) }),
  });
  return (await response.json()).access_token;
}

function nationalId(first = '1') {
  const base = `${first}${String(Math.floor(10_000_000 + Math.random() * 89_999_999))}`;
  for (let d = 0; d <= 9; d++) {
    const id = base + d;
    const sum = [...id].reverse().reduce((acc, ch, i) => {
      let n = Number(ch);
      if (i % 2 === 1) n = n * 2 > 9 ? n * 2 - 9 : n * 2;
      return acc + n;
    }, 0);
    if (sum % 10 === 0) return id;
  }
  throw new Error('unreachable');
}

const girls = ['ريم', 'لمى', 'سارة', 'نورة', 'جود', 'لين', 'هيا', 'رهف', 'دانة', 'شهد', 'غلا', 'مريم'];
const boys = ['سعد', 'فهد', 'عبدالله', 'محمد', 'خالد', 'تركي', 'يوسف', 'عمر', 'سلمان', 'نواف', 'ريان', 'فيصل'];
const fathers = ['عبدالله', 'محمد', 'سعد', 'إبراهيم', 'ناصر', 'سلطان', 'عبدالعزيز', 'حمد', 'ماجد', 'بندر'];
const families = ['القحطاني', 'العتيبي', 'الشمري', 'الدوسري', 'الزهراني', 'الغامدي', 'الحربي', 'المطيري', 'السبيعي', 'العنزي', 'الشهري', 'البقمي'];
const any = (list) => list[Math.floor(Math.random() * list.length)];
const percentile = (sorted, p) => sorted[Math.min(sorted.length - 1, Math.ceil((p / 100) * sorted.length) - 1)];

async function main() {
  const op = await signIn('ops@edu-erp.local', 'dev-only-operator', 'ops-console');
  const suffix = randomUUID().slice(0, 8);
  const school = await call('POST', `${CORE}/ops/schools`, {
    name: { ar: `مدرسة القياس ${suffix}` }, short_code: `load-${suffix}`, campuses: [{ code: 'main', name: { ar: 'الرئيسي' } }],
  }, op);
  await call('POST', `${CORE}/ops/schools/${school.tenant_id}/trial`, { plan: 'sis-complete', committed_quantity: COUNT }, op);
  // عقد مدرسة تجريبية بلا مقابل: قبله المدرسة في تجربتها، حتى 100 طالب
  await call('PUT', `${CORE}/ops/schools/${school.tenant_id}/billing-details`, { name: 'مدارس القياس للتعليم', vat_number: null, commercial_registration: '4030099999', street: 'شارع التحلية', building_number: '2210', district: 'الروضة', city: 'جدة', postal_zone: '23434' }, op);
  await call('POST', `${CORE}/ops/schools/${school.tenant_id}/contract`, { plan: 'sis-complete', students: COUNT, starts_on: new Date(Date.now() + 3 * 3600e3).toISOString().slice(0, 10), term_years: 1, installments: 1, assisted_setup: false, discount_kind: 'pilot' }, op);
  const email = `load.${suffix}@pilot.test`;
  await call('POST', `${CORE}/ops/schools/${school.tenant_id}/admins`, { email, display_name: { ar: 'مسؤول القياس' } }, op);
  let token;
  for (let i = 0; i < 30 && !token; i++) {
    const found = (await call('GET', `${MAILPIT}/api/v1/search?query=${encodeURIComponent(`to:"${email}"`)}`)).messages?.[0];
    if (found) token = (await call('GET', `${MAILPIT}/api/v1/message/${found.ID}`)).Text.match(/token=([\w.~%-]+)/)[1];
    else await sleep(1000);
  }
  await call('POST', `${CORE}/auth/invitations/accept`, { token: decodeURIComponent(token), password: 'load-admin-password' });
  const admin = await signIn(email, 'load-admin-password', 'staff-portal');

  for (let i = 0; i < 60 && (await call('GET', `${SIS}/start-guide`, undefined, admin)).trial; i++) await sleep(500); // العقد يصل إدارة الطلاب بحدث

  const structure = await call('POST', `${SIS}/academic/structure/template`, { stages: null }, admin);
  const year = await call('POST', `${SIS}/academic/years`, { code: '2026-2027', starts_on: '2026-08-23', ends_on: '2027-06-10' }, admin);
  await call('POST', `${SIS}/academic/years/${year.id}/status`, { status: 'open' }, admin);
  const grades = structure.stages.flatMap((s) => s.grades);
  const perGrade = Math.ceil(COUNT / grades.length);
  for (const g of grades) {
    for (let i = 0; i < Math.ceil(perGrade / 28) + 1; i++) {
      await call('POST', `${SIS}/academic/sections`, { grade_id: g.id, code: `${g.code}-${i + 1}`, capacity: 30, gender: 'mixed' }, admin);
    }
  }
  console.log(`مدرسة ${school.tenant_id}: ${grades.length} صفًا وشعبها`);

  // التسجيل: كل ثالث طالب أخ لطالب سابق (ولي الأمر نفسه بملفه)
  const guardians = [];
  let done = 0;
  const started = Date.now();
  const registrations = [];
  async function register(i) {
    const family = any(families);
    const sibling = i % 3 === 2 && guardians.length ? guardians[Math.floor(Math.random() * guardians.length)] : null;
    const male = Math.random() < 0.5;
    const saudi = Math.random() < 0.8;
    const t0 = performance.now();
    const created = await call('POST', `${SIS}/students`, {
      legal_name: { ar: `${any(male ? boys : girls)} ${any(fathers)} ${any(fathers)} ${sibling?.family ?? family}` },
      birth_date: `${2010 + Math.floor(Math.random() * 12)}-0${1 + Math.floor(Math.random() * 9)}-1${Math.floor(Math.random() * 9)}`,
      gender: male ? 'male' : 'female',
      nationality: saudi ? 'SA' : 'EG',
      id_type: saudi ? 'national_id' : 'iqama',
      id_number: nationalId(saudi ? '1' : '2'),
      grade_id: grades[i % grades.length].id,
      section_id: null,
      guardians: [
        sibling
          ? { profile_id: sibling.profileId, relationship: 'father', is_financially_responsible: true, is_authorized_pickup: true, is_primary_contact: true }
          : { name: { ar: `${any(fathers)} ${family}` }, phone: `+9665${String(Math.floor(10_000_000 + Math.random() * 89_999_999))}`, relationship: 'father', is_financially_responsible: true, is_authorized_pickup: true, is_primary_contact: true },
      ],
    }, admin, { 'Idempotency-Key': randomUUID() });
    registrations.push(performance.now() - t0);
    if (!sibling) guardians.push({ profileId: created.guardians[0].profile_id, family });
    if (++done % 500 === 0) console.log(`  ${done} طالب (${((Date.now() - started) / 1000).toFixed(0)} ث)`);
  }
  let next = 0;
  await Promise.all(Array.from({ length: WORKERS }, async () => {
    while (next < COUNT) await register(next++);
  }));
  registrations.sort((a, b) => a - b);
  console.log(`سُجّل ${COUNT} طالب في ${((Date.now() - started) / 1000).toFixed(0)} ثانية بـ ${WORKERS} تسجيلات متزامنة؛ زمن التسجيل p95 = ${percentile(registrations, 95).toFixed(0)} ms`);

  // التسجيل كما يجري في الشاشة: واحد بعد واحد
  registrations.length = 0;
  for (let i = 0; i < 100; i++) await register(COUNT + i);
  registrations.sort((a, b) => a - b);
  console.log(`100 تسجيل متتالٍ: p50 = ${percentile(registrations, 50).toFixed(0)} ms، p95 = ${percentile(registrations, 95).toFixed(0)} ms`);

  const placed = await call('POST', `${SIS}/placements/auto`, { grade_id: null }, admin);
  console.log(`التوزيع التلقائي: ${placed.placed} في شعبهم، وبقي ${placed.remaining}`);

  // القياس: بحث بالاسم وبجزء من الهوية وبرقم الطالب، وتصفية بالصف والجنسية والنواقص، وصفحات متقدمة
  const sample = (await call('GET', `${SIS}/students?page_size=200`, undefined, admin)).items;
  const queries = [
    () => `q=${encodeURIComponent(any(families))}`,
    () => `q=${encodeURIComponent(any(girls))}`,
    () => `q=${any(sample).student_number}`,
    () => `q=${any(sample).id_masked.slice(-4)}`,
    () => `grade_id=${any(grades).id}`,
    () => `grade_id=${any(grades).id}&q=${encodeURIComponent(any(families))}`,
    () => 'nationality=other',
    () => 'filter=no_financial_guardian',
    () => `page=${1 + Math.floor(Math.random() * 60)}&page_size=50`,
    () => '',
  ];
  const timings = [];
  for (let i = 0; i < 20; i++) await call('GET', `${SIS}/students?${queries[i % queries.length]()}`, undefined, admin); // إحماء
  for (let i = 0; i < 500; i++) {
    const t0 = performance.now();
    await call('GET', `${SIS}/students?${queries[i % queries.length]()}`, undefined, admin);
    timings.push(performance.now() - t0);
  }
  timings.sort((a, b) => a - b);
  const p50 = percentile(timings, 50);
  const p95 = percentile(timings, 95);
  console.log(`البحث والتصفية في ${COUNT} طالب، 500 طلب: p50 = ${p50.toFixed(1)} ms، p95 = ${p95.toFixed(1)} ms، الأقصى = ${timings.at(-1).toFixed(1)} ms`);
  console.log(p95 <= 300 ? 'ضمن هدف القراءة (300 ms).' : 'فوق هدف القراءة!');
  process.exit(p95 <= 300 ? 0 : 1);
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
