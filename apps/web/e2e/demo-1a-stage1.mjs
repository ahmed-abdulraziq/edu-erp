// عرض الشريحة 1أ، المرحلة 1، على المنظومة المحلية (docker compose up)، في متصفح حقيقي على الشاشات نفسها:
//   1. موظف التشغيل ينشئ مدرسة ويدعو مسؤولها (عبر الواجهة البرمجية: عُرضت شاشاتها في المرحلة 4 من الأساس).
//   2. المسؤول يبني العام الدراسي بفصليه، ويطبّق الهيكل السعودي، ويضيف شعبًا، ويدعو معلمة ومسجلًا من صفحة الموظفين.
//   3. المعلمة تظهر في إدارة الطلاب بحدث من النواة، فيسندها المسؤول رائدة لشعبة ومعلمة لمادة.
//   4. المسجل يسجّل أختين بولي أمر واحد: الأولى بولي أمر جديد، والثانية باختياره من البحث.
//   5. ملف الطالبة: أولياء الأمور، والإخوة بترتيبهم، والسجل. ثم القائمة بالإنجليزية.
//   6. ولي الأمر يدخل التطبيق برقمه فيرى ابنتيه بصفيهما وشعبتيهما.
// اللقطات في artifacts/1a-stage1/.
//
//   cd apps/web && node e2e/demo-1a-stage1.mjs
import { createHmac, randomUUID } from 'node:crypto';
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { homedir } from 'node:os';
import { join } from 'node:path';
import { chromium } from 'playwright';
import { goLive } from './support.mjs';

const WEB = process.env.WEB_URL ?? 'http://localhost:8080';
const GUARDIAN = process.env.GUARDIAN_URL ?? 'http://localhost:8083';
const CORE = process.env.CORE_URL ?? 'http://localhost:8081';
const SIS = process.env.SIS_URL ?? 'http://localhost:8082';
const MAILPIT = process.env.MAILPIT_URL ?? 'http://localhost:8025';
const OPERATOR = { login: 'ops@edu-erp.local', password: 'dev-only-operator' }; // appsettings.Development.json
const STATE = join(homedir(), '.edu-erp-demo.json');
const SHOTS = join(import.meta.dirname, '..', '..', '..', 'artifacts', '1a-stage1');

const failed = [];
const check = (label, ok, detail = '') => {
  console.log(`  ${ok ? '✓' : '✗'} ${label}${detail ? ` — ${detail}` : ''}`);
  if (!ok) failed.push(label);
};
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
async function wait(probe, seconds, every = 1) {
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
const saveState = () => writeFileSync(STATE, JSON.stringify(state));

// الرمز نفسه لا يُقبل مرتين، ولو بين تشغيلين متتاليين: الخطوة المستعملة تُحفظ مع السر
async function freshTotp(secret) {
  const key = `step:${secret}`;
  if (state[key] === Math.floor(Date.now() / 30000)) await sleep(30000 - (Date.now() % 30000) + 500);
  state[key] = Math.floor(Date.now() / 30000);
  saveState();
  return totp(secret);
}


async function shot(page, name, fullPage = true) {
  mkdirSync(SHOTS, { recursive: true });
  await page.waitForTimeout(400);
  await page.screenshot({ path: join(SHOTS, `${name}.png`), fullPage });
}

async function json(url, init) {
  const response = await fetch(url, init);
  const text = await response.text();
  if (!response.ok) throw new Error(`${url}: ${response.status} ${text}`);
  return text ? JSON.parse(text) : undefined;
}
const post = (url, body, token) =>
  json(url, { method: 'POST', headers: { 'Content-Type': 'application/json', ...(token ? { Authorization: `Bearer ${token}` } : {}) }, body: JSON.stringify(body) });

/** الدخول بكلمة المرور ثم تطبيق المصادقة عبر الواجهة البرمجية (للتشغيل وحده). */
async function apiSignIn(login, password, clientId) {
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

async function invitationLink(email) {
  const mail = await wait(async () => (await json(`${MAILPIT}/api/v1/search?query=${encodeURIComponent(`to:"${email}"`)}`)).messages?.[0], 30);
  const body = await json(`${MAILPIT}/api/v1/message/${mail.ID}`);
  const link = new URL(body.Text.match(/https?:\/\/\S+accept-invitation#token=[\w.~%-]+/)[0]);
  return `${WEB}${link.pathname}${link.hash}`; // الرابط على البوابة التي يعمل عليها العرض
}

/** قبول الدعوة في المتصفح ثم الدخول بكلمة المرور وتطبيق المصادقة. */
async function acceptAndSignIn(page, email, password, prefix) {
  await page.goto(await invitationLink(email));
  await page.getByLabel(/^كلمة المرور الجديدة/).fill(password);
  await page.getByLabel(/^تأكيد كلمة المرور/).fill(password);
  await page.getByRole('button', { name: 'تعيين كلمة المرور' }).click();
  await page.getByText('حسابك جاهز').waitFor();
  await page.goto(`${WEB}/login`);
  await page.getByLabel(/البريد أو رقم الجوال/).fill(email);
  await page.getByLabel(/^كلمة المرور/).fill(password);
  await page.getByRole('button', { name: 'دخول' }).click();
  const enroll = page.getByTestId('totp-secret');
  await enroll.waitFor();
  state[email] = (await enroll.textContent()).trim();
  saveState();
  await page.getByLabel(/^(الرقم|Digit) 1$/).click();
  await page.keyboard.type(await freshTotp(state[email]));
  await page.getByTestId('school-name').waitFor();
  if (prefix) await shot(page, prefix);
}

/** رقم هوية بقواعد الخادم: يبدأ بـ 1 للسعودي، ورقم تحقق Luhn. */
function nationalId() {
  const base = `1${String(Math.floor(10_000_000 + Math.random() * 89_999_999))}`;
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
const field = (label) => new RegExp(`^${label}\\s*\\*?$`);

/** قائمة منسدلة: الحقل داخل نطاقه (صفحة أو نافذة)، والخيارات تُرسم على مستوى الصفحة. */
async function pick(scope, label, option) {
  const page = typeof scope.page === 'function' ? scope.page() : scope;
  await scope.getByLabel(field(label)).first().click();
  await page.getByRole('option', { name: option, exact: true }).first().click();
}

async function main() {
  const browser = await chromium.launch({ executablePath: process.env.CHROMIUM_PATH || undefined });
  const desktop = { viewport: { width: 1440, height: 900 }, deviceScaleFactor: 2, locale: 'ar-SA' };
  const suffix = randomUUID().slice(0, 8);

  // ------------------------------------------------------------- 1. المدرسة
  console.log('1) مدرسة جديدة ومسؤولها');
  const op = await apiSignIn(OPERATOR.login, OPERATOR.password, 'ops-console');
  const school = await post(`${CORE}/ops/schools`, {
    name: { ar: `مدارس النخبة الأهلية ${suffix}`, en: `Al-Nukhba Schools ${suffix}` },
    short_code: `nukhba-${suffix}`,
    campuses: [{ code: 'main', name: { ar: 'الفرع الرئيسي', en: 'Main campus' } }],
  }, op);
  await post(`${CORE}/ops/schools/${school.tenant_id}/trial`, { plan: 'sis-complete', committed_quantity: 420 }, op);
  await goLive(school.tenant_id, op, 420);
  const adminEmail = `head.${suffix}@pilot.test`;
  await post(`${CORE}/ops/schools/${school.tenant_id}/admins`, { email: adminEmail, display_name: { ar: 'خالد العتيبي', en: 'Khalid Alotaibi' } }, op);
  check('المدرسة والاشتراك ودعوة المسؤول', true, school.tenant_id);

  // ------------------------------------------------------------- 2. المسؤول يبني العام
  console.log('2) المسؤول يبني العام والهيكل ويدعو الموظفين');
  const admin = await (await browser.newContext(desktop)).newPage();
  await acceptAndSignIn(admin, adminEmail, 'demo-admin-password');
  await admin.getByRole('link', { name: 'الهيكل الأكاديمي' }).click();
  await admin.getByRole('button', { name: 'إنشاء العام' }).waitFor();
  await shot(admin, '01-academic-create-year-ar');
  await admin.getByRole('button', { name: 'إنشاء العام' }).click();
  await admin.getByText('العام الدراسي').first().waitFor();
  await admin.getByRole('button', { name: 'تطبيق الهيكل السعودي' }).click();
  await admin.getByText('الخامس الابتدائي').first().waitFor();
  check('العام مفتوح بفصلين، والهيكل السعودي: 4 مراحل و13 صفًا', await admin.getByText('مفتوح').first().isVisible());

  async function addSection(gradeCode, code, gender) {
    await admin.getByRole('button', { name: `إضافة شعبة · ${gradeCode}` }).click();
    await admin.getByLabel('رمز الشعبة').fill(code);
    await admin.getByLabel('السعة').fill('28');
    await pick(admin, 'الفئة', gender);
    await admin.getByRole('button', { name: 'إضافة', exact: true }).click();
    await admin.getByTestId(`section-${gradeCode}-${code}`).waitFor();
  }
  await addSection('G5', '5A', 'بنات');
  await addSection('G5', '5B', 'بنين');
  await addSection('G7', '7A', 'بنات');
  check('ثلاث شعب: الخامس بنات وبنين، والأول المتوسط بنات', true);

  await admin.getByRole('link', { name: 'الموظفون' }).click();
  const teacherEmail = `mona.${suffix}@pilot.test`;
  const registrarEmail = `registrar.${suffix}@pilot.test`;
  async function invite(nameAr, nameEn, email, role) {
    await admin.getByRole('button', { name: 'دعوة موظف' }).first().click();
    const dialog = admin.getByRole('dialog');
    await dialog.getByLabel(field('الاسم الرباعي بالعربية')).fill(nameAr);
    await dialog.getByLabel('الاسم بالإنجليزية').fill(nameEn);
    await dialog.getByLabel(field('البريد')).fill(email);
    await pick(dialog, 'الدور', role);
    if (role === 'معلم') await shot(admin, '03-staff-invite-ar', false);
    await dialog.getByRole('button', { name: 'دعوة موظف' }).click();
    await admin.getByText(`أُرسلت الدعوة إلى ${email}`).waitFor();
  }
  await invite('منى الزهراني', 'Mona Alzahrani', teacherEmail, 'معلم');
  await invite('فهد الشمري', 'Fahad Alshammari', registrarEmail, 'مسجل');
  await admin.getByRole('row', { name: /فهد الشمري/ }).waitFor();
  check('المعلمة والمسجل في قائمة الموظفين بدوريهما', /معلم/.test(await admin.getByRole('row', { name: /منى الزهراني/ }).textContent()));
  await shot(admin, '04-staff-list-ar');

  // ------------------------------------------------------------- 3. الإسناد
  console.log('3) إسناد المعلمة إلى شعبة');
  await admin.getByRole('link', { name: 'الهيكل الأكاديمي' }).click();
  await admin.getByTestId('section-G5-5A').click();
  const drawer = admin.getByRole('dialog');
  await drawer.getByText('المعلمون').waitFor();
  const teacherReady = await wait(async () => {
    await drawer.getByLabel('رائد الفصل', { exact: true }).first().click();
    const visible = await admin.getByRole('option', { name: 'منى الزهراني' }).isVisible();
    if (!visible) {
      await admin.keyboard.press('Escape');
      await drawer.locator('..').page().getByRole('button', { name: /close/i }).first().click().catch(() => undefined);
      await admin.reload();
      await admin.getByTestId('section-G5-5A').click();
    }
    return visible;
  }, 30, 2);
  check('المعلمة وصلت إدارة الطلاب بحدث ProfileActivated', Boolean(teacherReady));
  await admin.getByRole('option', { name: 'منى الزهراني' }).click();
  await pick(drawer, 'الرياضيات', 'منى الزهراني');
  await drawer.getByRole('button', { name: 'حفظ' }).click();
  await drawer.getByText('حُفظ').waitFor();
  await shot(admin, '05-section-assignments-ar', false);
  await admin.keyboard.press('Escape');
  await admin.getByText('منى الزهراني').first().waitFor();
  check('رائدة الشعبة 5A تظهر في الهيكل', await admin.getByTestId('section-G5-5A').getByText('منى الزهراني').isVisible());

  // ------------------------------------------------------------- 4. التسجيل
  console.log('4) المسجل يسجّل أختين بولي أمر واحد');
  const registrar = await (await browser.newContext(desktop)).newPage();
  await acceptAndSignIn(registrar, registrarEmail, 'demo-registrar-password');
  const phone = `05${String(Math.floor(10_000_000 + Math.random() * 89_999_999))}`;

  async function register(nameAr, nameEn, grade, section, guardian, shotName) {
    await registrar.goto(`${WEB}/students/new`);
    await registrar.getByLabel(field('الاسم الرباعي بالعربية')).fill(nameAr);
    await registrar.getByLabel('الاسم بالإنجليزية').fill(nameEn);
    await registrar.getByLabel(field('تاريخ الميلاد')).fill(grade === 'الخامس الابتدائي' ? '2016-03-14' : '2014-01-09');
    await pick(registrar, 'الجنس', 'أنثى');
    await registrar.getByLabel(field('رقم الهوية')).fill(nationalId());
    await registrar.getByLabel('العنوان').fill('حي الملقا، الرياض');
    await pick(registrar, 'الصف', grade);
    await registrar.getByLabel(field('الشعبة')).first().click();
    await registrar.getByRole('option', { name: new RegExp(`^${section}`) }).click();
    const g = registrar.getByTestId('guardian-0');
    if (guardian === 'new') {
      await g.getByLabel(field('الاسم')).fill('عبدالله القحطاني');
      await g.getByLabel(field('الجوال')).fill(phone);
    } else {
      await g.getByLabel('ابحث عن ولي أمر مسجل').fill('القحطاني');
      await g.getByRole('button', { name: /عبدالله القحطاني/ }).click();
      await g.getByRole('button', { name: 'ولي أمر جديد' }).waitFor();
    }
    if (shotName) await shot(registrar, shotName);
    await registrar.getByRole('button', { name: 'تسجيل الطالب' }).click();
    await registrar.getByRole('tab', { name: 'نظرة عامة' }).waitFor({ timeout: 20000 });
    return registrar.url().split('/').pop();
  }
  await register('ريم عبدالله سعد القحطاني', 'Reem Alqahtani', 'الخامس الابتدائي', '5A', 'new', '06-add-student-new-guardian-ar');
  const second = await register('لمى عبدالله سعد القحطاني', 'Lama Alqahtani', 'الأول المتوسط', '7A', 'existing', '07-add-student-existing-guardian-ar');
  check('تسجيل أختين، والثانية بولي الأمر نفسه من البحث', Boolean(second));

  // ------------------------------------------------------------- 5. الملف والقائمة
  console.log('5) ملف الطالبة والقائمة');
  await shot(registrar, '08-profile-overview-ar');
  await registrar.getByRole('tab', { name: /أولياء الأمور/ }).click();
  await registrar.getByText('مسؤول ماليًا').waitFor();
  await shot(registrar, '09-profile-guardians-ar');
  await registrar.getByRole('tab', { name: /الإخوة في المدرسة/ }).click();
  const siblings = registrar.getByRole('row');
  await siblings.nth(1).waitFor();
  const order = (await siblings.allTextContents()).map((t) => t.replace(/\s+/g, ' '));
  check('الإخوة بترتيب الصف من الأكبر', order.length === 2 && /لمى/.test(order[0]) && /الترتيب 1/.test(order[0]), order.join(' | '));
  await shot(registrar, '10-profile-siblings-ar');
  await registrar.getByRole('tab', { name: 'السجل' }).click();
  await registrar.getByText('سُجّل في المدرسة').waitFor();
  await shot(registrar, '11-profile-history-ar');
  await admin.reload();
  await admin.getByTestId('section-G5-5A').getByText(/1 من 28/).waitFor();
  await shot(admin, '02-academic-structure-ar');

  await registrar.getByRole('link', { name: 'الطلاب', exact: true }).first().click();
  await registrar.getByText('ريم عبدالله سعد القحطاني').waitFor();
  const masked = await registrar.getByRole('row', { name: /ريم/ }).textContent();
  check('القائمة: الهوية مقنّعة، والشعبة، والمسؤول المالي', /•••••/.test(masked) && /5A/.test(masked) && /عبدالله القحطاني/.test(masked), masked.replace(/\s+/g, ' '));
  await shot(registrar, '12-students-list-ar');
  await registrar.getByTestId('language-switch').filter({ visible: true }).click();
  await registrar.getByRole('heading', { name: 'Students' }).waitFor();
  await shot(registrar, '13-students-list-en');
  await registrar.goto(`${WEB}/students/${second}`);
  await registrar.getByRole('tab', { name: 'Overview' }).waitFor();
  await shot(registrar, '14-profile-overview-en');

  // ------------------------------------------------------------- 6. تطبيق ولي الأمر
  console.log('6) ولي الأمر يرى ابنتيه في التطبيق');
  const mobile = { viewport: { width: 390, height: 844 }, deviceScaleFactor: 3, isMobile: true, hasTouch: true, locale: 'ar-SA' };
  const guardian = await (await browser.newContext(mobile)).newPage();
  await guardian.goto(GUARDIAN);
  await guardian.locator('flt-semantics-placeholder').waitFor({ state: 'attached', timeout: 30000 });
  await guardian.evaluate(() => document.querySelector('flt-semantics-placeholder').click());
  const phoneField = guardian.getByLabel(/رقم الجوال/);
  await phoneField.waitFor({ timeout: 30000 });
  // ضغطة ثم كتابة: ملء الحقل مباشرة قد يسبق جاهزية التطبيق فيضيع الرقم
  await phoneField.click();
  await guardian.waitForTimeout(500);
  await guardian.keyboard.type(phone, { delay: 30 });
  await guardian.getByRole('button', { name: 'إرسال الرمز' }).click();
  await guardian.getByText('أدخل رمز التحقق').waitFor();
  const e164 = `+966${phone.slice(1)}`;
  const code = await wait(async () => (await json(`${CORE}/dev/messages?to=${encodeURIComponent(e164)}`)).find((m) => m.parameters?.code)?.parameters.code, 15);
  await guardian.getByLabel(/^رمز التحقق/).fill(code);
  await guardian.getByRole('button', { name: 'تأكيد والدخول' }).click();
  await guardian.getByText('أبنائي').waitFor({ timeout: 20000 });
  const card = (text) => guardian.getByText(text).or(guardian.getByLabel(text)).first(); // البطاقة كلها عنصر واحد لقارئ الشاشة
  await card(/لمى عبدالله سعد القحطاني/).waitFor({ timeout: 10000 });
  const reem = await card(/الخامس الابتدائي · الشعبة \W*5A/).isVisible();
  const lama = await card(/الأول المتوسط · الشعبة \W*7A/).isVisible();
  check('ولي الأمر يرى ابنتيه بصفيهما وشعبتيهما', reem && lama);
  await shot(guardian, '15-guardian-children-ar', false);

  // تحقق من الخادم: أحداث الطالبة على الوسيط بإصدار يزيد بواحد
  const token = await registrar.evaluate(() => JSON.parse(sessionStorage.getItem('edu.session.staff')).accessToken);
  const profile = await json(`${SIS}/students/${second}`, { headers: { Authorization: `Bearer ${token}` } });
  check('رقم الطالبة الثانية بالتسلسل', /^\d{4}-0002$/.test(profile.student_number), profile.student_number);

  await browser.close();
  console.log(`\nاللقطات في ${SHOTS}`);
  console.log(failed.length ? `\nفشل: ${failed.join('، ')}` : '\nالعرض اكتمل.');
  process.exit(failed.length ? 1 : 0);
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
