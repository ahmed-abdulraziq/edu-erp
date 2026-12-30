// ما يشترك فيه عرضا المرحلتين 2 و3 من الشريحة 1أ: الدخول، وانتظار البريد، ولقطات الشاشة، وملف مدرسة الاستيراد.
import { execFileSync } from 'node:child_process';
import { createHmac } from 'node:crypto';
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { homedir } from 'node:os';
import { join } from 'node:path';

export const COUNT = Number(process.env.STUDENTS ?? 3000);
export const WEB = process.env.WEB_URL ?? 'http://localhost:8080';
export const CORE = process.env.CORE_URL ?? 'http://localhost:8081';
export const SIS = process.env.SIS_URL ?? 'http://localhost:8082';
export const GUARDIAN = process.env.GUARDIAN_URL ?? 'http://localhost:8083';
export const MAILPIT = process.env.MAILPIT_URL ?? 'http://localhost:8025';
export const OPERATOR = { login: 'ops@edu-erp.local', password: 'dev-only-operator' }; // appsettings.Development.json
const STATE = join(homedir(), '.edu-erp-demo.json');

export const failed = [];
export const check = (label, ok, detail = '') => {
  console.log(`  ${ok ? '✓' : '✗'} ${label}${detail ? ` — ${detail}` : ''}`);
  if (!ok) failed.push(label);
};
export const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
export async function wait(probe, seconds, every = 1) {
  const until = Date.now() + seconds * 1000;
  for (;;) {
    const value = await probe().catch(() => undefined);
    if (value) return value;
    if (Date.now() > until) return undefined;
    await sleep(every * 1000);
  }
}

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
const state = existsSync(STATE) ? JSON.parse(readFileSync(STATE, 'utf8')) : {};
/** ما يتركه عرض لعرض بعده: مدرسة جاهزة بحساباتها. */
export const leave = (key, value) => ((state[key] = value), saveState());
export const left = (key) => state[key];
const saveState = () => writeFileSync(STATE, JSON.stringify(state));

// الرمز نفسه لا يُقبل مرتين، ولو بين تشغيلين متتاليين: الخطوة المستعملة تُحفظ مع السر
async function freshTotp(secret) {
  const key = `step:${secret}`;
  if (state[key] === Math.floor(Date.now() / 30000)) await sleep(30000 - (Date.now() % 30000) + 500);
  state[key] = Math.floor(Date.now() / 30000);
  saveState();
  return totp(secret);
}


/** رمز تطبيق المصادقة لحساب عُرض سرّه في الصفحة الآن، ويُحفظ لدخوله بعد ذلك. */
export const codeOf = (login, secret) => ((state[login] = secret), saveState(), freshTotp(secret));

let shots = '';
/** مجلد لقطات العرض تحت artifacts/. */
export const useShots = (name) => {
  shots = join(import.meta.dirname, '..', '..', '..', 'artifacts', name);
  mkdirSync(shots, { recursive: true });
  return shots;
};
export async function shot(page, name, fullPage = true) {
  await page.waitForTimeout(400);
  await page.screenshot({ path: join(shots, `${name}.png`), fullPage });
}

export async function json(url, init) {
  const response = await fetch(url, init);
  const text = await response.text();
  if (!response.ok) throw new Error(`${url}: ${response.status} ${text}`);
  return text ? JSON.parse(text) : undefined;
}
export const post = (url, body, token) =>
  json(url, { method: 'POST', headers: { 'Content-Type': 'application/json', ...(token ? { Authorization: `Bearer ${token}` } : {}) }, body: JSON.stringify(body) });

const partyOf = (name) => ({ name, vat_number: null, commercial_registration: '4030099999', street: 'شارع التحلية', building_number: '2210', district: 'الروضة', city: 'جدة', postal_zone: '23434' });
const live = (tenant) => execFileSync('docker', ['exec', 'edu-erp-postgres-1', 'psql', '-U', 'postgres', '-d', 'edu_sis', '-Atc', `SELECT 1 FROM lifecycle.trial WHERE tenant_id = '${tenant}' AND cleared_at IS NOT NULL`]).toString().trim() === '1';

/** عقد مدرسة تجريبية: السنة الأولى مجانية. قبله المدرسة في تجربتها: حتى 100 طالب، ولا مستند حقيقي ولا رسالة لولي أمر. */
export async function goLive(tenant, op, students = COUNT) {
  const at = `${CORE}/ops/schools/${tenant}`;
  await json(`${at}/billing-details`, { method: 'PUT', headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${op}` }, body: JSON.stringify(partyOf('مدارس العرض للتعليم')) });
  const today = new Date(Date.now() + 3 * 3600e3).toISOString().slice(0, 10);
  await post(`${at}/contract`, { plan: 'sis-complete', students, starts_on: today, term_years: 1, installments: 1, assisted_setup: false, discount_kind: 'pilot' }, op);
  await wait(async () => live(tenant), 30, 0.2);
}

/** الدخول بكلمة المرور ثم تطبيق المصادقة عبر الواجهة البرمجية (للتشغيل وحده). */
export async function apiSignIn(login, password, clientId) {
  const step1 = await post(`${CORE}/auth/password`, { login, password });
  let mfa = step1.mfa_token;
  if (step1.mfa === 'enroll') {
    const setup = await post(`${CORE}/auth/mfa/totp/setup`, { mfa_token: mfa });
    state[login] = setup.secret;
    saveState();
    mfa = setup.mfa_token;
  }
  const tokens = await json(`${CORE}/connect/token`, {
    method: 'POST',
    body: new URLSearchParams({ grant_type: 'urn:edu-erp:grant-type:mfa', client_id: clientId, mfa_token: mfa, code: await freshTotp(state[login]) }),
  });
  return tokens.access_token;
}

/** آخر رمز وصل بريدًا. */
export async function mailedCode(email) {
  const mail = await wait(async () => (await json(`${MAILPIT}/api/v1/search?query=${encodeURIComponent(`to:"${email}"`)}`)).messages?.[0], 30, 0.3);
  return (await json(`${MAILPIT}/api/v1/message/${mail.ID}`)).Text.match(/\b\d{6}\b/)[0];
}

export async function invitationLink(email) {
  const mail = await wait(async () => (await json(`${MAILPIT}/api/v1/search?query=${encodeURIComponent(`to:"${email}"`)}`)).messages?.[0], 30);
  const body = await json(`${MAILPIT}/api/v1/message/${mail.ID}`);
  const link = new URL(body.Text.match(/https?:\/\/\S+accept-invitation\?token=[\w.~%-]+/)[0]);
  return `${WEB}${link.pathname}${link.search}`; // الرابط على البوابة التي يعمل عليها العرض
}

/** قبول الدعوة في المتصفح ثم الدخول بكلمة المرور وتطبيق المصادقة. */
export async function acceptAndSignIn(page, email, password, prefix) {
  await page.goto(await invitationLink(email));
  await page.getByLabel(/^كلمة المرور الجديدة/).fill(password);
  await page.getByLabel(/^تأكيد كلمة المرور/).fill(password);
  await page.getByRole('button', { name: 'تعيين كلمة المرور' }).click();
  await page.getByText('حسابك جاهز').waitFor();
  await signIn(page, email, password, prefix);
}

/** الدخول بكلمة المرور ورمز تطبيق المصادقة، وتفعيله إن كانت أول مرة. */
export async function signIn(page, email, password, prefix) {
  await page.goto(`${WEB}/login`);
  await page.getByLabel(/البريد أو رقم الجوال/).fill(email);
  await page.getByLabel(/^كلمة المرور/).fill(password);
  await page.getByRole('button', { name: 'دخول' }).click();
  if (!state[email]) {
    const enroll = page.getByTestId('totp-secret');
    await enroll.waitFor();
    state[email] = (await enroll.textContent()).trim();
    saveState();
  }
  await page.getByLabel(/^(الرقم|Digit) 1$/).click();
  await page.keyboard.type(await freshTotp(state[email]));
  await page.getByTestId('school-name').waitFor();
  if (prefix) await shot(page, prefix);
}

const drawn = new Set();
/** ثمانية أرقام عشوائية لا تتكرر في التشغيل: في 3,000 طالب يتطابق عشوائيان مرة كل بضعة تشغيلات، والمنتج يرفض المكرر. */
function eightDigits() {
  for (;;) {
    const digits = String(Math.floor(10_000_000 + Math.random() * 89_999_999));
    if (!drawn.has(digits)) return drawn.add(digits) && digits;
  }
}

/** رقم هوية بقواعد الخادم: يبدأ بـ 1 للسعودي و2 للمقيم، ورقم تحقق Luhn. */
export function nationalId(first = '1') {
  const base = `${first}${eightDigits()}`;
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

/** اسم الحقل كما يُقرأ، مع نجمة الحقل المطلوب أو بدونها. */
export const field = (label) => new RegExp(`^${label}\\s*\\*?$`);

/** قائمة منسدلة: الحقل داخل نطاقه (صفحة أو نافذة)، والخيارات تُرسم على مستوى الصفحة. */
export async function pick(scope, label, option) {
  const page = typeof scope.page === 'function' ? scope.page() : scope;
  await scope.getByLabel(field(label)).first().click();
  await page.getByRole('option', { name: option, exact: true }).first().click();
}

const girls = ['ريم', 'لمى', 'سارة', 'نورة', 'جود', 'لين', 'هيا', 'رهف', 'دانة', 'شهد', 'غلا', 'مريم'];
const boys = ['سعد', 'فهد', 'عبدالله', 'محمد', 'خالد', 'تركي', 'يوسف', 'عمر', 'سلمان', 'نواف', 'ريان', 'فيصل'];
const fathers = ['عبدالله', 'محمد', 'سعد', 'إبراهيم', 'ناصر', 'سلطان', 'عبدالعزيز', 'حمد', 'ماجد', 'بندر'];
const families = ['القحطاني', 'العتيبي', 'الشمري', 'الدوسري', 'الزهراني', 'الغامدي', 'الحربي', 'المطيري', 'السبيعي', 'العنزي', 'الشهري', 'البقمي'];
const english = { girls: ['Reem', 'Lama', 'Sarah', 'Noura', 'Joud', 'Leen', 'Haya', 'Rahaf', 'Dana', 'Shahad', 'Ghala', 'Maryam'], boys: ['Saad', 'Fahad', 'Abdullah', 'Mohammed', 'Khalid', 'Turki', 'Yousef', 'Omar', 'Salman', 'Nawaf', 'Rayan', 'Faisal'], families: ['Alqahtani', 'Alotaibi', 'Alshammari', 'Aldosari', 'Alzahrani', 'Alghamdi', 'Alharbi', 'Almutairi', 'Alsubaie', 'Alanazi', 'Alshehri', 'Albuqami'] };
const at = (list, i) => list[i % list.length];
const pad = (n) => String(n).padStart(2, '0');

export const HEADERS = ['م', 'اسم الطالب', 'الاسم بالإنجليزية', 'السجل المدني', 'الجنسية', 'تاريخ الميلاد', 'الجنس', 'الصف الدراسي', 'الفصل', 'ولي الأمر', 'صلة القرابة', 'رقم الجوال', 'الحي', 'رقم الحافلة'];
export const COLUMN = { name: 1, id: 3, birth: 5, gender: 6, grade: 7, phone: 11 };

/** ملف المدرسة: 8 شعب لكل صف (أربع بنات وأربع بنين)، وكل ثالث طالب أخ لمن قبله، وخُمسهم مقيمون. */
export function schoolFile(grades) {
  const families_ = [];
  const rows = [];
  for (let i = 0; i < COUNT; i++) {
    const grade = grades[i % grades.length];
    const nth = Math.floor(i / grades.length);
    const male = nth % 2 === 1;
    const sibling = i % 3 === 2;
    if (!sibling) families_.push({ father: `${at(fathers, i * 7)} ${at(fathers, i * 3 + 1)}`, family: at(families, i * 5 + Math.floor(i / 12)), phone: `05${eightDigits()}`, saudi: i % 5 !== 0 });
    const f = sibling ? families_[families_.length - 2] ?? families_[0] : families_.at(-1);
    const year = 2019 - grade.order;
    // عشرة في المئة بتاريخ هجري كما في سجلات قديمة
    const birth = i % 10 === 4 ? new Intl.DateTimeFormat('en-u-ca-islamic-umalqura-nu-latn', { year: 'numeric', month: '2-digit', day: '2-digit' }).formatToParts(new Date(Date.UTC(year, i % 12, 1 + (i % 27), 9))) : null;
    const part = (type) => birth.find((p) => p.type === type).value;
    rows.push([
      String(i + 1), `${at(male ? boys : girls, i * 11 + nth)} ${f.father} ${f.family}`, i % 25 === 3 ? '' : `${at(male ? english.boys : english.girls, i * 11 + nth)} ${english.families[families.indexOf(f.family)]}`, nationalId(f.saudi ? '1' : '2'), f.saudi ? (male ? 'سعودي' : 'سعودية') : male ? 'مصري' : 'مصرية',
      birth ? `${part('year')}/${part('month')}/${part('day')}` : `${pad(1 + (i % 27))}/${pad(1 + (i % 12))}/${year}`, male ? 'ذكر' : 'أنثى',
      grade.name.ar, `${grade.code}-${(nth % 8) + 1}`, `${f.father} ${f.family}`, 'أب', f.phone, 'حي الملقا', String((i % 40) + 1),
    ]);
  }
  return rows;
}

export const tokenOf = (page) => page.evaluate(() => JSON.parse(sessionStorage.getItem('edu.session.staff')).accessToken);

/** آخر ما أُرسل إلى جوال، من قناة التطوير في النواة. */
export const messagesTo = (phone) => json(`${CORE}/dev/messages?to=${encodeURIComponent(`+966${phone.slice(1)}`)}`);

export async function switchLanguage(page) {
  const saved = page.waitForResponse((r) => r.url().endsWith('/auth/me/locale'));
  await page.getByTestId('language-switch').filter({ visible: true }).click();
  await saved;
}

async function semantics(page) {
  await page.locator('flt-semantics-placeholder').waitFor({ state: 'attached', timeout: 30000 });
  await page.evaluate(() => document.querySelector('flt-semantics-placeholder').click());
}

/** ولي الأمر يدخل التطبيق بجواله ورمز الرسالة. */
export async function guardianApp(browser, options, phone, onPage) {
  const page = await (await browser.newContext(options)).newPage();
  onPage?.(page);
  await page.goto(GUARDIAN);
  await semantics(page);
  const field = page.getByLabel(/رقم الجوال/);
  await field.waitFor({ timeout: 30000 });
  await field.click();
  await page.waitForTimeout(500);
  await page.keyboard.type(phone, { delay: 30 });
  const codes = async () => (await messagesTo(phone)).filter((m) => m.parameters?.code);
  const before = (await codes()).length; // رمز دخول سابق للجوال نفسه لا يصلح
  await page.getByRole('button', { name: 'إرسال الرمز' }).click();
  await page.getByText('أدخل رمز التحقق').waitFor();
  const code = await wait(async () => ((await codes()).length > before ? (await codes())[0].parameters.code : undefined), 15);
  await page.getByLabel(/^رمز التحقق/).fill(code);
  await page.getByRole('button', { name: 'تأكيد والدخول' }).click();
  await page.getByRole('tab', { name: /الفواتير/ }).waitFor({ timeout: 20000 });
  return page;
}

/** ضغطة في تطبيق ولي الأمر. بعد التمرير يخطئ المتصفح في موضع طبقة قارئ الشاشة، فيُضغط العنصر نفسه لا مكانه. */
export async function press(locator) {
  await locator.first().waitFor();
  await locator.first().dispatchEvent('click');
}
export const appBack = (app) => press(app.getByRole('button', { name: /رجوع|Back/ }));

/** من رئيسية تطبيق ولي الأمر: الإعدادات، ثم الإنجليزية، ثم عودة. */
export async function appInEnglish(app) {
  await press(app.getByRole('button', { name: /الإعدادات/ }));
  await press(app.getByRole('button', { name: 'English' }).or(app.getByRole('radio', { name: 'English' })).or(app.getByText('English')));
  await appBack(app);
  await app.getByRole('tab', { name: /Home/ }).waitFor();
}

/** الحضور لا يُسجَّل في إجازة، والتطبيق لا يعرض فيها حال اليوم: عرضه يحتاج يوم دراسة. */
export function needsSchoolDay() {
  const day = new Date(Date.now() + 3 * 3600e3).getUTCDay();
  if (day === 5 || day === 6) {
    console.error('هذا العرض لحضور اليوم، واليوم إجازة نهاية الأسبوع. شغّله من الأحد إلى الخميس.');
    process.exit(2);
  }
}
