// عرض المرحلة 4 على المنظومة المحلية (docker compose up)، في متصفح حقيقي على الشاشات نفسها:
//   1. موظف التشغيل يدخل لوحة التشغيل بالتحقق المتعدد، وينشئ مدرسة بفرعين واشتراكًا تجريبيًا ويدعو مسؤولها.
//   2. المسؤول يفتح الدعوة من بريده (mailpit)، ويعيّن كلمة المرور والتحقق المتعدد، ويرى البوابة بالعربية
//      من اليمين، ثم يبدّل إلى الإنجليزية من اليسار.
//   3. ولي أمر تجريبي يدخل تطبيق الجوال (نسخة المتصفح) برقمه ورمز OTP من المحوّل الوهمي.
//   4. طلب من البوابة يظهر تتبعًا واحدًا حتى القاعدة، موسومًا بالمستأجر.
// لقطات الشاشة بالعربية والإنجليزية في artifacts/stage4/. سر تطبيق المصادقة لموظف التشغيل في ~/.edu-erp-demo.json
// (يشاركه عرضا المرحلتين 2 و3).
//
//   cd apps/web && npx playwright install chromium && npm run demo
import { createHmac, randomUUID } from 'node:crypto';
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { homedir } from 'node:os';
import { join } from 'node:path';
import { chromium } from 'playwright';

const WEB = process.env.WEB_URL ?? 'http://localhost:8080';
const GUARDIAN = process.env.GUARDIAN_URL ?? 'http://localhost:8083';
const CORE = process.env.CORE_URL ?? 'http://localhost:8081';
const SIS = process.env.SIS_URL ?? 'http://localhost:8082';
const MAILPIT = process.env.MAILPIT_URL ?? 'http://localhost:8025';
const GRAFANA = process.env.GRAFANA_URL ?? 'http://localhost:3000';
const OPERATOR = { login: 'ops@edu-erp.local', password: 'dev-only-operator' }; // appsettings.Development.json
const STATE = join(homedir(), '.edu-erp-demo.json');
const SHOTS = join(import.meta.dirname, '..', '..', '..', 'artifacts', 'stage4');
const GUARDIAN_ENABLED = process.env.SKIP_GUARDIAN !== '1';

const failed = [];
const check = (label, ok, detail = '') => {
  console.log(`  ${ok ? '✓' : '✗'} ${label}${detail ? ` — ${detail}` : ''}`);
  if (!ok) failed.push(label);
};
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
async function wait(label, probe, seconds, every = 1) {
  const until = Date.now() + seconds * 1000;
  for (;;) {
    const value = await probe().catch(() => undefined);
    if (value) return value;
    if (Date.now() > until) return undefined;
    await sleep(every * 1000);
  }
}

// ------------------------------------------------------------- TOTP (RFC 6238)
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

// الرمز نفسه لا يُقبل مرتين (منع إعادة الاستخدام): ننتظر الخطوة التالية إن استُعمل رمز هذه الخطوة
const usedSteps = new Map();
async function freshTotp(secret) {
  const step = Math.floor(Date.now() / 30000);
  if (usedSteps.get(secret) === step) await sleep(30000 - (Date.now() % 30000) + 500);
  usedSteps.set(secret, Math.floor(Date.now() / 30000));
  return totp(secret);
}

const state = existsSync(STATE) ? JSON.parse(readFileSync(STATE, 'utf8')) : {};
const saveState = () => writeFileSync(STATE, JSON.stringify(state));

async function shot(page, name, fullPage = true) {
  mkdirSync(SHOTS, { recursive: true });
  await page.waitForTimeout(300);
  await page.screenshot({ path: join(SHOTS, `${name}.png`), fullPage });
}

async function typeCode(page, code) {
  await page.getByLabel(/^(الرقم|Digit) 1$/).click();
  await page.keyboard.type(code);
}

/** الدخول بكلمة المرور ثم تطبيق المصادقة (يُسجَّل في أول دخول ويُحفظ سره). */
async function signIn(page, path, login, password, prefix) {
  await page.goto(`${WEB}${path}`);
  await page.getByLabel(/البريد أو رقم الجوال/).fill(login);
  await page.getByLabel(/^كلمة المرور/).fill(password);
  await shot(page, `${prefix}-1-login-ar`);
  await page.getByRole('button', { name: 'دخول' }).click();
  const enroll = page.getByTestId('totp-secret');
  const verify = page.getByText('رمز تطبيق المصادقة');
  await enroll.or(verify).first().waitFor();
  if (await enroll.isVisible()) {
    state[login] = (await enroll.textContent()).trim();
    saveState();
    await shot(page, `${prefix}-2-mfa-enroll-ar`);
  } else if (!state[login]) {
    throw new Error(`${login} has an authenticator but its secret is not in ${STATE}; reset the stack (docker compose down -v)`);
  }
  await typeCode(page, await freshTotp(state[login]));
}

async function json(url, init) {
  const response = await fetch(url, init);
  if (!response.ok) throw new Error(`${url}: ${response.status}`);
  return response.json();
}

const grafana = (path) => json(`${GRAFANA}${path}`, { headers: { Authorization: `Basic ${Buffer.from('admin:admin').toString('base64')}` } });

async function main() {
  const started = Date.now();
  const browser = await chromium.launch({ executablePath: process.env.CHROMIUM_PATH || undefined });
  const desktop = { viewport: { width: 1440, height: 900 }, deviceScaleFactor: 2, locale: 'ar-SA' };

  // ------------------------------------------------------------- 1. لوحة التشغيل
  console.log('1) موظف التشغيل ينشئ مدرسة من اللوحة');
  const ops = await (await browser.newContext(desktop)).newPage();
  await signIn(ops, '/ops/login', OPERATOR.login, OPERATOR.password, 'ops');
  await ops.getByTestId('operator-name').waitFor();
  check('الدخول إلى لوحة التشغيل بالتحقق المتعدد', ops.url().endsWith('/ops'));

  const suffix = randomUUID().slice(0, 8);
  const adminEmail = `head.${suffix}@pilot.test`;
  await ops.getByRole('link', { name: 'إنشاء مدرسة' }).click();
  await ops.getByRole('textbox', { name: 'الاسم بالعربية' }).first().fill(`مدرسة العرض ${suffix}`);
  await ops.getByRole('textbox', { name: 'الاسم بالإنجليزية' }).first().fill(`Demo School ${suffix}`);
  await ops.getByLabel('الرمز المختصر').fill(`demo-${suffix}`);
  const campuses = [['main', 'الفرع الرئيسي · حي الشاطئ', 'Main campus'], ['girls', 'فرع البنات', 'Girls campus']];
  for (const [i, [code, ar, en]] of campuses.entries()) {
    if (i > 0) await ops.getByRole('button', { name: 'إضافة فرع' }).click();
    const campus = ops.locator('fieldset').nth(1).locator('.mantine-Paper-root').nth(i);
    await campus.getByRole('textbox', { name: 'الاسم بالعربية' }).fill(ar);
    await campus.getByRole('textbox', { name: 'الاسم بالإنجليزية' }).fill(en);
    await campus.getByLabel('رمز الفرع').fill(code);
  }
  await ops.getByLabel('الاسم · الاسم بالعربية').fill('مدير المدرسة');
  await ops.getByLabel('الاسم · الاسم بالإنجليزية').fill('School Head');
  await ops.getByLabel('البريد').fill(adminEmail);
  await ops.getByLabel('الطلاب المتوقعون').fill('420');
  await shot(ops, 'ops-3-create-school-ar');
  await ops.getByRole('button', { name: 'إنشاء المدرسة وإرسال الدعوة' }).click();
  await ops.getByTestId('create-done').waitFor({ timeout: 30000 });
  await shot(ops, 'ops-4-created-ar');
  check('المدرسة والفرعان والاشتراك التجريبي والدعوة', true);

  await ops.getByRole('link', { name: 'المدارس' }).click();
  const row = ops.getByRole('row', { name: new RegExp(`مدرسة العرض ${suffix}`) });
  await row.waitFor();
  check('المدرسة في القائمة', /2 فروع/.test(await row.textContent()) && /المتكاملة/.test(await row.textContent()), (await row.textContent()).replace(/\s+/g, ' '));
  await shot(ops, 'ops-5-schools-ar');
  await ops.getByTestId('language-switch').click();
  await ops.getByRole('heading', { name: 'Pilot schools' }).waitFor();
  await shot(ops, 'ops-6-schools-en');

  // ------------------------------------------------------------- 2. مسؤول المدرسة
  console.log('2) المسؤول يقبل الدعوة ويدخل البوابة');
  const mail = await wait(
    'mail',
    async () => (await json(`${MAILPIT}/api/v1/search?query=${encodeURIComponent(`to:"${adminEmail}"`)}`)).messages?.[0],
    30,
  );
  check('الدعوة وصلت بالبريد', Boolean(mail), mail?.Subject);
  const body = await json(`${MAILPIT}/api/v1/message/${mail.ID}`);
  const link = body.Text.match(/https?:\/\/\S+accept-invitation#token=[\w.~%-]+/)?.[0]?.replace(/^https?:\/\/[^/]+/, WEB); // على البوابة التي يعمل عليها العرض
  check('رابط الدعوة إلى البوابة', Boolean(link), link?.replace(/token=.*/, 'token=…'));

  const admin = await (await browser.newContext(desktop)).newPage();
  await admin.goto(link);
  await admin.getByLabel(/^كلمة المرور الجديدة/).fill('demo-admin-password');
  await admin.getByLabel(/^تأكيد كلمة المرور/).fill('demo-admin-password');
  await shot(admin, 'admin-1-accept-invitation-ar');
  await admin.getByRole('button', { name: 'تعيين كلمة المرور' }).click();
  await admin.getByText('حسابك جاهز').waitFor();
  check('قبول الدعوة وتعيين كلمة المرور', true);

  await signIn(admin, '/login', adminEmail, 'demo-admin-password', 'admin');
  await admin.getByTestId('school-name').waitFor();
  const dir = await admin.evaluate(() => [document.documentElement.dir, document.documentElement.lang]);
  check('البوابة بالعربية من اليمين', dir[0] === 'rtl' && dir[1] === 'ar', `${await admin.getByTestId('school-name').textContent()}`);
  let settings;
  for (let i = 0; i < 15 && !settings?.currency; i++) {
    const token = await admin.evaluate(() => JSON.parse(sessionStorage.getItem('edu.session.staff')).accessToken);
    const response = await fetch(`${SIS}/fees/settings`, { headers: { Authorization: `Bearer ${token}` } });
    settings = response.ok ? await response.json() : undefined;
    if (!settings?.currency) await new Promise((r) => setTimeout(r, 1000));
  }
  check('إعدادات الرسوم جُهّزت من حدث النواة', settings?.currency === 'SAR');
  await shot(admin, 'admin-3-home-ar');

  await admin.getByTestId('language-switch').filter({ visible: true }).click();
  await admin.getByRole('link', { name: 'Home' }).waitFor();
  const dirEn = await admin.evaluate(() => [document.documentElement.dir, document.documentElement.lang]);
  check('التبديل إلى الإنجليزية من اليسار', dirEn[0] === 'ltr' && dirEn[1] === 'en', await admin.getByTestId('today').textContent());
  await shot(admin, 'admin-4-home-en');
  await admin.getByRole('link', { name: 'Fee setup' }).click();
  await admin.getByText('Add a school year in the academic structure first.').waitFor();
  await shot(admin, 'admin-5-fees-en');

  const token = await admin.evaluate(() => JSON.parse(sessionStorage.getItem('edu.session.staff')).accessToken);
  const me = await json(`${CORE}/auth/me`, { headers: { Authorization: `Bearer ${token}` } });
  check('لغة المسؤول حُفظت في حسابه (لغة رسائله)', me.locale === 'en');
  const tenant = me.profile.tenant_id;

  // ------------------------------------------------------------- 3. ولي الأمر
  if (GUARDIAN_ENABLED) {
    console.log('3) ولي الأمر يدخل التطبيق برقمه ورمز OTP');
    const phone = `+9665${String(Math.floor(10_000_000 + Math.random() * 89_999_999))}`;
    const service = await json(`${CORE}/connect/token`, {
      method: 'POST',
      body: new URLSearchParams({ grant_type: 'client_credentials', client_id: 'sis-service', client_secret: 'dev-only-sis-secret', scope: 'core.profiles.write' }),
    });
    await json(`${CORE}/tenants/${tenant}/profiles/resolve`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${service.access_token}`, 'Content-Type': 'application/json', 'Idempotency-Key': randomUUID() },
      body: JSON.stringify({ kind: 'guardian', display_name: { ar: 'عبدالله القحطاني', en: 'Abdullah Alqahtani' }, identifiers: [{ kind: 'phone', value: phone }], invite: true }),
    });
    const mobile = { viewport: { width: 390, height: 844 }, deviceScaleFactor: 3, isMobile: true, hasTouch: true, locale: 'ar-SA' };
    const guardian = await (await browser.newContext(mobile)).newPage();
    await guardian.goto(GUARDIAN);
    // Flutter في المتصفح يبني شجرة الوصول عند طلبها، كما يفعل قارئ الشاشة
    await guardian.locator('flt-semantics-placeholder').waitFor({ state: 'attached', timeout: 30000 });
    await guardian.evaluate(() => document.querySelector('flt-semantics-placeholder').click());
    const phoneField = guardian.getByLabel(/رقم الجوال/);
    await phoneField.waitFor({ timeout: 30000 });
    // ضغطة ثم كتابة: ملء الحقل مباشرة قد يسبق جاهزية التطبيق فيضيع الرقم
    await phoneField.click();
    await guardian.waitForTimeout(500);
    await guardian.keyboard.type(`0${phone.slice(4)}`, { delay: 30 });
    await shot(guardian, 'guardian-1-phone-ar', false); // Flutter يرسم الشاشة كلها في لوحة واحدة
    await guardian.getByRole('button', { name: 'إرسال الرمز' }).click();
    await guardian.getByText('أدخل رمز التحقق').waitFor();
    const code = await wait('otp', async () => {
      const messages = await json(`${CORE}/dev/messages?to=${encodeURIComponent(phone)}`);
      return messages.find((m) => m.parameters?.code)?.parameters.code;
    }, 15);
    check('رمز OTP من المحوّل الوهمي', Boolean(code));
    await guardian.getByLabel(/^رمز التحقق/).fill(code);
    await shot(guardian, 'guardian-2-otp-ar', false); // Flutter يرسم الشاشة كلها في لوحة واحدة
    await guardian.getByRole('button', { name: 'تأكيد والدخول' }).click();
    await guardian.getByText('أبنائي').waitFor({ timeout: 20000 });
    check('ولي الأمر في الرئيسية', await guardian.getByText('عبدالله القحطاني').isVisible(), 'عبدالله القحطاني');
    check('اسم مدرسته', await guardian.getByText(`مدرسة العرض ${suffix}`).isVisible());
    await shot(guardian, 'guardian-3-home-ar', false); // Flutter يرسم الشاشة كلها في لوحة واحدة
    await guardian.getByRole('tab', { name: /الإعدادات/ }).or(guardian.getByRole('button', { name: /الإعدادات/ })).first().click();
    await guardian.getByText('English', { exact: true }).click();
    await guardian.getByRole('heading', { name: 'Settings' }).waitFor();
    await shot(guardian, 'guardian-4-settings-en', false); // Flutter يرسم الشاشة كلها في لوحة واحدة
    await guardian.getByRole('tab', { name: /Home/ }).or(guardian.getByRole('button', { name: /Home/ })).first().click();
    await guardian.getByText('My children').waitFor();
    check('الإنجليزية من اليسار', await guardian.getByText('Abdullah Alqahtani').isVisible());
    await shot(guardian, 'guardian-5-home-en', false); // Flutter يرسم الشاشة كلها في لوحة واحدة
    check('تبديل لغة التطبيق دون إعادة تشغيل', true);
  }

  // ------------------------------------------------------------- 4. التتبع
  console.log('4) طلب البوابة في تتبع واحد حتى القاعدة');
  const window = `&start=${Math.floor(started / 1000) - 60}&end=${Math.floor(Date.now() / 1000) + 600}`;
  const query = encodeURIComponent(`{ resource.service.name = "web-portal" && span.edu.tenant_id = "${tenant}" && name = "GET /fees/settings" }`);
  const traces = await wait('tempo', async () => (await grafana(`/api/datasources/proxy/uid/tempo/api/search?q=${query}&limit=5${window}`)).traces?.length ? (await grafana(`/api/datasources/proxy/uid/tempo/api/search?q=${query}&limit=5${window}`)).traces : undefined, 40, 2);
  if (!traces) {
    check('التتبع من المتصفح في Tempo', false);
  } else {
    const traceId = traces[0].traceID;
    const spans = [];
    for (const batch of (await grafana(`/api/datasources/proxy/uid/tempo/api/traces/${traceId}`)).batches) {
      const service = batch.resource.attributes.find((a) => a.key === 'service.name').value.stringValue;
      for (const scope of batch.scopeSpans) {
        for (const span of scope.spans) {
          const attrs = Object.fromEntries(span.attributes?.map((a) => [a.key, Object.values(a.value)[0]]) ?? []);
          spans.push({ start: BigInt(span.startTimeUnixNano), service, kind: span.kind.replace('SPAN_KIND_', '').toLowerCase(), name: span.name, attrs });
        }
      }
    }
    spans.sort((a, b) => (a.start < b.start ? -1 : 1));
    const services = [...new Set(spans.map((s) => s.service))].sort();
    const db = spans.find((s) => s.attrs['db.system.name'] === 'postgresql' || s.attrs['db.system'] === 'postgresql');
    check('من المتصفح إلى القاعدة في تتبع واحد', services.includes('web-portal') && services.includes('sis-api') && Boolean(db), `${traceId}: ${spans.length} span في ${services.join(', ')}`);
    check('موسوم بالمستأجر في كل الطبقات', spans.filter((s) => s.kind !== 'internal').every((s) => !s.attrs['edu.tenant_id'] || s.attrs['edu.tenant_id'] === tenant) && spans.some((s) => s.service === 'sis-api' && s.attrs['edu.tenant_id'] === tenant));
    const text = JSON.stringify(spans.map((s) => s.attrs));
    check('بلا بيانات شخصية في التتبع', !text.includes(adminEmail) && !/\+9665\d{8}/.test(text));
    const t0 = spans[0].start;
    for (const s of spans) console.log(`     ${(Number(s.start - t0) / 1e6).toFixed(1).padStart(7)}ms  ${s.service.padEnd(10)} ${s.kind.padEnd(8)} ${s.name}`);
    console.log(`     في Grafana: Explore > Tempo > ${traceId}  (${GRAFANA})`);
  }

  await browser.close();
  console.log(`\nاللقطات في ${SHOTS}`);
  console.log(failed.length ? `\nفشل: ${failed.join('، ')}` : '\nالعرض اكتمل.');
  process.exit(failed.length ? 1 : 0);
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
