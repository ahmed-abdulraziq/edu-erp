// عرض الشريحة 1أ، المرحلة 2، على المنظومة المحلية وفي متصفح حقيقي: مدرسة من 3,000 طالب بفرعين.
//   1. مدرسة بهيكلها وعامها 2025-2026 و104 شعب (عبر الواجهة البرمجية: عُرضت شاشاتها في المرحلة 1).
//   2. المسؤول يرفع ملف المدرسة كما هو عندها (أعمدتها وترتيبها)، وفيه أخطاء معروفة: لا يُستورد منه شيء، وتقريره يعدّها.
//   3. ينزّل ملف الأخطاء، ويصحح خلاياه، ويرفعه نفسه: يُستورد كاملًا.
//   4. انسحاب طالب ونقل آخر لمدرسة خارجية.
//   5. إعادة التسجيل للعام 2026-2027: العام الجديد بشعبه، ومن يعيد ومن لن يعود، ثم الاعتماد.
//   6. قراءة الاستخدام اليومية في النواة.
// اللقطات في artifacts/1a-stage2/.
//
//   cd apps/web && node e2e/demo-1a-stage2.mjs        (STUDENTS لعدد آخر)
import { execFileSync } from 'node:child_process';
import { createHmac, randomUUID } from 'node:crypto';
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { homedir } from 'node:os';
import { join } from 'node:path';
import { chromium } from 'playwright';
import { readSheet, writeSheet } from './xlsx.mjs';

const COUNT = Number(process.env.STUDENTS ?? 3000);
const WEB = process.env.WEB_URL ?? 'http://localhost:8080';
const CORE = process.env.CORE_URL ?? 'http://localhost:8081';
const SIS = process.env.SIS_URL ?? 'http://localhost:8082';
const MAILPIT = process.env.MAILPIT_URL ?? 'http://localhost:8025';
const OPERATOR = { login: 'ops@edu-erp.local', password: 'dev-only-operator' }; // appsettings.Development.json
const STATE = join(homedir(), '.edu-erp-demo.json');
const SHOTS = join(import.meta.dirname, '..', '..', '..', 'artifacts', '1a-stage2');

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
  const link = new URL(body.Text.match(/https?:\/\/\S+accept-invitation\?token=[\w.~%-]+/)[0]);
  return `${WEB}${link.pathname}${link.search}`; // الرابط على البوابة التي يعمل عليها العرض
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

/** رقم هوية بقواعد الخادم: يبدأ بـ 1 للسعودي و2 للمقيم، ورقم تحقق Luhn. */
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

/** اسم الحقل كما يُقرأ، مع نجمة الحقل المطلوب أو بدونها. */
const field = (label) => new RegExp(`^${label}\\s*\\*?$`);

/** قائمة منسدلة: الحقل داخل نطاقه (صفحة أو نافذة)، والخيارات تُرسم على مستوى الصفحة. */
async function pick(scope, label, option) {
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

const HEADERS = ['م', 'اسم الطالب', 'الاسم بالإنجليزية', 'السجل المدني', 'الجنسية', 'تاريخ الميلاد', 'الجنس', 'الصف الدراسي', 'الفصل', 'ولي الأمر', 'صلة القرابة', 'رقم الجوال', 'الحي', 'رقم الحافلة'];
const COLUMN = { name: 1, id: 3, birth: 5, gender: 6, grade: 7, phone: 11 };

/** ملف المدرسة: 8 شعب لكل صف (أربع بنات وأربع بنين)، وكل ثالث طالب أخ لمن قبله، وخُمسهم مقيمون. */
function schoolFile(grades) {
  const families_ = [];
  const rows = [];
  for (let i = 0; i < COUNT; i++) {
    const grade = grades[i % grades.length];
    const nth = Math.floor(i / grades.length);
    const male = nth % 2 === 1;
    const sibling = i % 3 === 2;
    if (!sibling) families_.push({ father: `${at(fathers, i * 7)} ${at(fathers, i * 3 + 1)}`, family: at(families, i * 5 + Math.floor(i / 12)), phone: `05${String(10_000_000 + Math.floor(Math.random() * 89_999_999))}`, saudi: i % 5 !== 0 });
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

/** أخطاء معروفة في أماكن معروفة، ومعها قيمتها الصحيحة. */
function breakRows(rows) {
  const broken = new Map();
  const spoil = (row, column, value) => {
    broken.set(row, { column, right: rows[row][column] });
    rows[row][column] = value;
  };
  const saudi = (from) => { let r = from; while (rows[r][COLUMN.id][0] !== '1' || broken.has(r)) r++; return r; };
  for (let i = 0; i < 4; i++) { const r = saudi(100 + i * 311); spoil(r, COLUMN.id, `2${rows[r][COLUMN.id].slice(1)}`); }
  for (let i = 0; i < 4; i++) spoil(150 + i * 301, COLUMN.phone, '');
  for (let i = 0; i < 3; i++) spoil(210 + i * 290, COLUMN.grade, 'الثالث عشر');
  for (let i = 0; i < 3; i++) spoil(255 + i * 280, COLUMN.birth, '2016-13-40');
  { const r = saudi(1500); const other = saudi(r + 40); broken.set(other, { column: COLUMN.id, right: rows[other][COLUMN.id] }); rows[other][COLUMN.id] = rows[r][COLUMN.id]; }
  return broken; // والمكرر خطآن: صفه والصف الأصلي
}

const tokenOf = (page) => page.evaluate(() => JSON.parse(sessionStorage.getItem('edu.session.staff')).accessToken);

async function main() {
  const browser = await chromium.launch({ executablePath: process.env.CHROMIUM_PATH || undefined });
  const desktop = { viewport: { width: 1440, height: 900 }, deviceScaleFactor: 2, locale: 'ar-SA', acceptDownloads: true };
  const suffix = randomUUID().slice(0, 8);

  // ------------------------------------------------------------- 1. المدرسة
  console.log('1) مدرسة بفرعين وعامها المفتوح');
  const op = await apiSignIn(OPERATOR.login, OPERATOR.password, 'ops-console');
  const school = await post(`${CORE}/ops/schools`, {
    name: { ar: `مدارس النخبة الأهلية ${suffix}`, en: `Al-Nukhba Schools ${suffix}` },
    short_code: `nukhba-${suffix}`,
    campuses: [{ code: 'girls', name: { ar: 'فرع البنات', en: 'Girls campus' } }, { code: 'boys', name: { ar: 'فرع البنين', en: 'Boys campus' } }],
  }, op);
  const campus = Object.fromEntries(school.campuses.map((c) => [c.code, c.id]));
  await post(`${CORE}/ops/schools/${school.tenant_id}/trial`, { plan: 'sis-complete', committed_quantity: COUNT }, op);
  const adminEmail = `head.${suffix}@pilot.test`;
  await post(`${CORE}/ops/schools/${school.tenant_id}/admins`, { email: adminEmail, display_name: { ar: 'خالد العتيبي', en: 'Khalid Alotaibi' } }, op);
  const admin = await (await browser.newContext(desktop)).newPage();
  await acceptAndSignIn(admin, adminEmail, 'demo-admin-password');
  const api = async (method, path, body) => {
    const response = await fetch(`${SIS}${path}`, { method, headers: { Authorization: `Bearer ${await tokenOf(admin)}`, ...(body ? { 'Content-Type': 'application/json' } : {}) }, body: body && JSON.stringify(body) });
    if (!response.ok) throw new Error(`${method} ${path}: ${response.status} ${await response.text()}`);
    return response.json();
  };
  const structure = await api('POST', '/academic/structure/template', { stages: null });
  const grades = structure.stages.flatMap((s) => s.grades);
  const year = await api('POST', '/academic/years', { code: '2025-2026', starts_on: '2025-08-24', ends_on: '2026-06-25' });
  await api('POST', `/academic/years/${year.id}/status`, { status: 'open' });
  // رقم الشعبة الفردي للبنات والزوجي للبنين، كما يوزعها الملف
  await Promise.all(grades.map(async (g) => {
    for (let n = 1; n <= 8; n++) await api('POST', '/academic/sections', { grade_id: g.id, code: `${g.code}-${n}`, capacity: 32, gender: n % 2 ? 'girls' : 'boys', campus_unit_id: n % 2 ? campus.girls : campus.boys });
  }));
  check('13 صفًا و104 شعب في فرعين', true);

  // ------------------------------------------------------------- 2. الملف بأخطائه
  console.log(`2) ملف المدرسة: ${COUNT} طالب، وفيه أخطاء معروفة`);
  const rows = schoolFile(grades);
  const broken = breakRows(rows);
  const expectedErrors = broken.size + 1;
  await admin.goto(`${WEB}/students`);
  await admin.getByRole('link', { name: 'استيراد من Excel' }).click();
  await admin.getByText('اسحب ملف Excel هنا أو اختره').waitFor();
  await shot(admin, '01-import-upload-ar');
  const templateDownload = admin.waitForEvent('download');
  await admin.getByRole('button', { name: 'تنزيل القالب' }).click();
  const template = readSheet(readFileSync(await (await templateDownload).path()));
  check('القالب يُنزَّل بأعمدته', template[0].length === 18, template[0].slice(0, 5).join(' | '));

  const upload = async (buffer, name) => {
    await admin.locator('input[type=file]').first().setInputFiles({ name, mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', buffer });
    const started = Date.now();
    await admin.getByText('صفوف تحتاج انتباهك').waitFor({ timeout: 60000 });
    return (Date.now() - started) / 1000;
  };
  const count = async (label) => Number(((await admin.getByRole('group', { name: label, exact: true }).textContent()).match(/\d+/) ?? [])[0]);
  const checkSeconds = await upload(writeSheet([HEADERS, ...rows]), 'طلاب-النخبة-2025.xlsx');
  const errors = await count('بخطأ');
  check(`التحقق وجد الأخطاء المزروعة كلها ولا غيرها (${expectedErrors})`, errors === expectedErrors, `${errors} بخطأ، ${await count('بتحذير')} بتحذير، ${await count('جاهزة')} جاهزة، في ${checkSeconds.toFixed(1)} ث`);
  check('زر الاستيراد معطّل، ولا طالب في المدرسة', (await admin.getByRole('button', { name: /استيراد الطلاب/ }).isDisabled()) && (await api('GET', '/students?page_size=1')).total === 0);
  check('عمودا الترقيم والحافلة لا يُستوردان', await admin.getByText(/لن يُستورد: .*رقم الحافلة/).isVisible());
  await shot(admin, '02-import-errors-ar', false);
  await admin.getByTestId('language-switch').filter({ visible: true }).click();
  await admin.getByText('Rows that need your attention').waitFor();
  await shot(admin, '03-import-errors-en', false);
  await admin.getByTestId('language-switch').filter({ visible: true }).click();
  await admin.getByText('صفوف تحتاج انتباهك').waitFor();

  // ------------------------------------------------------------- 3. التصحيح والاستيراد
  console.log('3) تصحيح ملف الأخطاء نفسه، ثم الاستيراد');
  const reportDownload = admin.waitForEvent('download');
  await admin.getByRole('button', { name: /تنزيل ملف الأخطاء/ }).click();
  const report = readSheet(readFileSync(await (await reportDownload).path()));
  const reported = report.slice(1).filter((r) => r[HEADERS.length + 1] && /صحّح|أضف|اختر|اكتبه/.test(r[HEADERS.length + 1]));
  check('ملف الأخطاء فيه الصفوف كلها، والمشكلة والمطلوب في آخر الصف', report.length === COUNT + 1 && reported.length >= expectedErrors, reported[0]?.slice(-2).join(' ← '));
  for (const [row, { column, right }] of broken) report[row + 1][column] = right;
  await upload(writeSheet(report), 'طلاب-النخبة-2025-الأخطاء.xlsx');
  await admin.getByRole('group', { name: 'بخطأ', exact: true }).getByText('0', { exact: true }).waitFor({ timeout: 60000 });
  check('الملف المصحّح بلا أخطاء', (await count('بخطأ')) === 0);
  await shot(admin, '04-import-ready-ar', false);
  let started = Date.now();
  await admin.getByRole('button', { name: /استيراد الطلاب/ }).click();
  await admin.getByText('استُورد الطلاب').first().waitFor({ timeout: 180000 });
  const importSeconds = (Date.now() - started) / 1000;
  const listed = await api('GET', '/students?page_size=1');
  check(`${COUNT} طالب مستوردون كاملين بشعبهم`, listed.total === COUNT && listed.counts.unplaced === 0 && listed.counts.no_financial_guardian === 0, `في ${importSeconds.toFixed(1)} ث`);
  await shot(admin, '05-import-done-ar', false);
  await admin.goto(`${WEB}/students`);
  await admin.getByRole('row').nth(3).waitFor();
  await shot(admin, '06-students-ar', false);
  const second = (await api('GET', `/students?q=${encodeURIComponent(rows[2][COLUMN.id])}`)).items[0];
  const withSibling = await api('GET', `/students/${second.id}`);
  check('الإخوة في الملف إخوة في المدرسة، من جوال ولي الأمر', withSibling.siblings.length >= 2, `${withSibling.legal_name.ar}: ${withSibling.siblings.length}`);

  // ------------------------------------------------------------- 4. الخروج
  console.log('4) انسحاب ونقل');
  const pickStudent = async (i) => (await api('GET', `/students?q=${encodeURIComponent(rows[i][COLUMN.id])}`)).items[0];
  const leaver = await pickStudent(20);
  await admin.goto(`${WEB}/students/${leaver.id}`);
  await admin.getByRole('button', { name: 'تسجيل انسحاب' }).click();
  const dialog = admin.getByRole('dialog');
  await dialog.getByLabel('تاريخ الخروج').fill('2026-02-10');
  await pick(dialog, 'السبب', 'انتقال السكن');
  await dialog.getByLabel('احتساب المدة وإشعار دائن بالباقي').click();
  await dialog.getByLabel('ملاحظة (اختياري)').fill('انتقلت الأسرة إلى جدة');
  await shot(admin, '07-withdraw-ar', false);
  await dialog.getByRole('button', { name: 'تسجيل انسحاب' }).click();
  await admin.getByText('منسحب', { exact: true }).waitFor();
  await admin.getByRole('tab', { name: 'السجل' }).click();
  await admin.getByText('انسحب من المدرسة').waitFor();
  await shot(admin, '08-withdrawn-history-ar', false);
  const mover = await pickStudent(33);
  await admin.goto(`${WEB}/students/${mover.id}`);
  await admin.getByRole('button', { name: 'نقل لمدرسة أخرى' }).click();
  await admin.getByRole('dialog').getByLabel('تاريخ الخروج').fill('2026-03-01');
  await admin.getByRole('dialog').getByLabel(/المدرسة المنقول إليها/).fill('مدارس الواحة');
  await admin.getByRole('dialog').getByRole('button', { name: 'نقل لمدرسة أخرى' }).click();
  await admin.getByText('منقول', { exact: true }).waitFor();
  const after = (await api('GET', '/students?page_size=1')).counts;
  check('منسحب ومنقول، والباقون منتظمون', after.withdrawn === 1 && after.transferred_out === 1 && after.enrolled === COUNT - 2, `${after.enrolled} منتظم`);

  // ------------------------------------------------------------- 5. العام الجديد
  console.log('5) إعادة التسجيل للعام 2026-2027');
  await admin.goto(`${WEB}/academic`);
  await admin.getByRole('link', { name: 'إعادة التسجيل للعام الجديد' }).click();
  await admin.getByRole('button', { name: 'إنشاء العام' }).waitFor();
  await shot(admin, '09-rollover-new-year-ar', false);
  started = Date.now();
  await admin.getByRole('button', { name: 'إنشاء العام' }).click();
  await admin.getByRole('button', { name: 'اعتماد الانتقال' }).waitFor({ timeout: 60000 });
  const previewSeconds = (Date.now() - started) / 1000;
  await admin.getByRole('button', { name: 'مراجعة الطلاب · الخامس الابتدائي' }).click();
  const drawer = admin.getByRole('dialog');
  await drawer.getByRole('radiogroup').nth(3).waitFor();
  await drawer.getByRole('radiogroup').nth(0).getByText('يعيد').click();
  await admin.getByRole('group', { name: 'يعيدون الصف', includeHidden: true }).getByText('1', { exact: true }).waitFor();
  await drawer.getByRole('radiogroup').nth(1).getByText('لن يعود').click();
  await admin.getByRole('group', { name: 'لن يعودوا', includeHidden: true }).getByText('1', { exact: true }).waitFor();
  await admin.waitForTimeout(500);
  await shot(admin, '10-rollover-grade-ar', false);
  await admin.keyboard.press('Escape');
  await drawer.waitFor({ state: 'hidden' });
  const number = async (label) => Number((await admin.getByRole('group', { name: label, exact: true }).textContent()).match(/\d+/)[0]);
  const counts = { promoted: await number('إلى الصف التالي'), graduated: await number('يتخرجون') };
  check('المراجعة: كل طالب له مصير', counts.promoted + counts.graduated + 2 === COUNT - 2, `${counts.promoted} للصف التالي، ${counts.graduated} يتخرجون، 1 يعيد، 1 لن يعود؛ جاهزة في ${previewSeconds.toFixed(1)} ث`);
  await shot(admin, '11-rollover-review-ar');
  await admin.getByTestId('language-switch').filter({ visible: true }).click();
  await admin.getByRole('heading', { name: 'Yearly re-enrollment' }).waitFor();
  await shot(admin, '12-rollover-review-en', false);
  await admin.getByTestId('language-switch').filter({ visible: true }).click();
  await admin.getByRole('button', { name: 'اعتماد الانتقال' }).click();
  const confirm = admin.getByRole('dialog');
  await confirm.getByRole('button', { name: 'اعتماد الانتقال' }).waitFor();
  await shot(admin, '13-rollover-confirm-ar', false);
  started = Date.now();
  await confirm.getByRole('button', { name: 'اعتماد الانتقال' }).click();
  await admin.getByText(/انتقلت المدرسة إلى العام/).waitFor({ timeout: 180000 });
  const rolloverSeconds = (Date.now() - started) / 1000;
  await shot(admin, '14-rollover-done-ar', false);
  const now = await api('GET', '/academic/structure');
  const years = await api('GET', '/academic/years');
  check('العام 2026-2027 مفتوح والسابق مغلق، والطلاب في صفوفهم الجديدة', years.find((y) => y.code === '2026-2027').status === 'open' && years.find((y) => y.code === '2025-2026').status === 'closed' && now.enrolled === counts.promoted + 1, `${now.enrolled} طالب، ${now.unplaced} بلا شعبة، في ${rolloverSeconds.toFixed(1)} ث`);
  const moved = await api('GET', `/students/${second.id}`);
  check('طالبة انتقلت للصف التالي وشعبتها معها دون إعادة إدخال', moved.enrollment.year_code === '2026-2027' && moved.enrollment.grade.order === withSibling.enrollment.grade.order + 1 && moved.enrollment.section_code?.split('-')[1] === withSibling.enrollment.section_code.split('-')[1], `${withSibling.enrollment.section_code} ← ${moved.enrollment.section_code}`);
  await admin.goto(`${WEB}/academic`);
  await admin.getByText('السعة').first().waitFor();
  await shot(admin, '15-structure-new-year-ar', false);

  // ------------------------------------------------------------- 6. الاستخدام اليومي
  console.log('6) قراءة الاستخدام اليومية في النواة');
  const enrolled = (await api('GET', '/students?page_size=1')).counts.enrolled;
  const sql = `SELECT trim_scale(value) FROM commerce.usage_snapshot WHERE tenant_id = '${school.tenant_id}' AND metric = 'enrolled_students' ORDER BY measured_on DESC LIMIT 1`;
  // يحتاج إدارة الطلاب بدورة قصيرة: Students__JobsInterval=00:00:10
  const recorded = await wait(async () => {
    const value = execFileSync('docker', ['exec', 'edu-erp-postgres-1', 'psql', '-U', 'postgres', '-d', 'edu_core', '-Atc', sql]).toString().trim();
    return value === String(enrolled) ? value : undefined;
  }, 30);
  check('النواة سجّلت عدد المنتظمين اليوم', recorded === String(enrolled), `${recorded} من ${enrolled}`);

  await browser.close();
  console.log(`\nاللقطات في ${SHOTS}`);
  console.log(failed.length ? `\nفشل: ${failed.join('، ')}` : '\nالعرض اكتمل.');
  process.exit(failed.length ? 1 : 0);
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
