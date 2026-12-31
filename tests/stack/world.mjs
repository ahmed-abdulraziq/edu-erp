// ما يشترك فيه من يشغّل المنظومة بساعتها المتحركة (stack.sh): الساعة، والدخول، والدعوات، والواجهات، والقاعدة.
import { execFileSync } from 'node:child_process';
import { createHmac } from 'node:crypto';
import { closeSync, openSync, readSync, writeSync } from 'node:fs';
import { writeSheet } from '../../apps/web/e2e/xlsx.mjs';

export const CORE = `http://localhost:${process.env.SEM_CORE_PORT}`;
export const SIS = `http://localhost:${process.env.SEM_SIS_PORT}`;
export const MAIL = `http://localhost:${process.env.SEM_MAIL_PORT}`;
const XLSX = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
export const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

export let today = '2026-08-16';
export const setToday = (day) => { today = day; };
/** يقدّم ساعة المنظومة كلها إلى وقت بتوقيت الرياض. لا ترجع أبدًا. */
export async function clockTo(day, time) {
  const ahead = Math.ceil((Date.parse(`${day}T${time.length === 5 ? `${time}:00` : time}+03:00`) - Date.now()) / 1000);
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
export const pg = (db, sql, port = process.env.SEM_PG_PORT) => execFileSync('psql', ['-X', '-h', 'localhost', '-p', port, '-U', 'postgres', '-d', db, '-At', '-v', 'ON_ERROR_STOP=1', '-c', sql],
  { env: { PATH: process.env.PATH, PGPASSWORD: 'postgres' }, stdio: ['ignore', 'pipe', 'pipe'] }).toString().trim();
export const sis = (sql) => pg('edu_sis', sql);
export async function until(what, probe, seconds = 30) {
  const limit = performance.now() + seconds * 1000;
  for (;;) {
    const value = await probe();
    if (value) return value;
    if (performance.now() > limit) throw new Error(`${today}: ${what} لم يحدث خلال ${seconds} ث`);
    await sleep(60);
  }
}
/** بالتوازي بحد، فيبقى الحمل كمدرسة لا كاختبار حمل. */
export async function each(items, run, width = 8) {
  const queue = [...items];
  await Promise.all(Array.from({ length: width }, async () => {
    while (queue.length) await run(queue.shift());
  }));
}

// ------------------------------------------------------------- الدخول والواجهات
/** أسرار المصادقة وآخر خطوة استُعملت، لمن يكمل بها في عملية أخرى. */
export const secrets = {};
export const used = {};
function totp(secret) {
  const alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';
  const bits = [...secret.replace(/=+$/, '')].map((c) => alphabet.indexOf(c).toString(2).padStart(5, '0')).join('');
  const counter = Buffer.alloc(8);
  counter.writeBigUInt64BE(BigInt(Math.floor(Date.now() / 30000)));
  const mac = createHmac('sha1', Buffer.from(bits.match(/.{8}/g).map((b) => parseInt(b, 2)))).update(counter).digest();
  return String((mac.readUInt32BE(mac.at(-1) & 0xf) & 0x7fffffff) % 1_000_000).padStart(6, '0');
}
/** كل طلب من بيت أو مكتب غير الآخر، كما في الحقيقة: حدود الصفحات العامة بالعنوان. */
const from = () => `10.30.${Math.floor(Math.random() * 256)}.${1 + Math.floor(Math.random() * 254)}`;
export async function http(method, url, { body, form, token, raw } = {}) {
  const response = await fetch(url, {
    method, redirect: 'manual',
    headers: { 'X-Forwarded-For': from(), ...(body ? { 'Content-Type': 'application/json' } : {}), ...(token ? { Authorization: `Bearer ${token}` } : {}) },
    body: form ?? (body ? JSON.stringify(body) : undefined),
  });
  if (raw) return response;
  const text = await response.text();
  if (!response.ok) throw new Error(`${today} ${method} ${url}: ${response.status} ${text.slice(0, 500)}`);
  return text ? JSON.parse(text) : undefined;
}
export async function signIn(login, password, clientId = 'staff-portal') {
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
export class Person {
  constructor(login, password, client = 'staff-portal') { Object.assign(this, { login, password, client, until: 0 }); }
  async token() {
    if (Date.now() > this.until) {
      this.signing ??= signIn(this.login, this.password, this.client).then((t) => { this.value = t; this.until = Date.now() + 8 * 60_000; }).finally(() => { this.signing = null; });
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
/** من فريقنا، يعمل على لوحتنا. */
export class Operator extends Person {
  constructor(login, password) { super(login, password, 'ops-console'); }
  async ops(method, path, body) { return http(method, `${CORE}/ops${path}`, { body, token: await this.token() }); }
}
export async function hire(email, password, invite) {
  await invite();
  const mail = await until(`دعوة ${email}`, async () => (await http('GET', `${MAIL}/api/v1/search?query=${encodeURIComponent(`to:"${email}"`)}`)).messages?.[0]);
  const { Text } = await http('GET', `${MAIL}/api/v1/message/${mail.ID}`);
  await http('POST', `${CORE}/auth/invitations/accept`, { body: { token: decodeURIComponent(Text.match(/accept-invitation#token=([\w.~%-]+)/)[1]), password } });
  return new Person(email, password);
}

/** عقد مدرسة تجريبية: السنة الأولى مجانية. قبله المدرسة في تجربتها: حتى 100 طالب، ولا مستند حقيقي ولا رسالة لولي أمر. */
export async function goLive(tenant, operator, students) {
  await http('PUT', `${CORE}/ops/schools/${tenant}/billing-details`, { body: { name: 'مدارس القياس للتعليم', vat_number: null, commercial_registration: '4030099999', street: 'شارع التحلية', building_number: '2210', district: 'الروضة', city: 'جدة', postal_zone: '23434' }, token: operator });
  await http('POST', `${CORE}/ops/schools/${tenant}/contract`, { body: { plan: 'sis-complete', students, starts_on: today, term_years: 1, installments: 1, assisted_setup: false, discount_kind: 'pilot' }, token: operator });
  await cleared(tenant);
}
/** العقد يصل إدارة الطلاب بحدث، وعنده تُحذف مستندات التجربة. */
export const cleared = (tenant) => until('وصول العقد إلى إدارة الطلاب', () => sis(`SELECT count(*) FROM lifecycle.trial WHERE tenant_id = '${tenant}' AND cleared_at IS NOT NULL`) === '1');
