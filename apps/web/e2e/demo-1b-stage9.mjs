// عرض الشريحة 1ب، المرحلة 9، على المنظومة المحلية وفي متصفح حقيقي: ما تحتاجه المدرسة وفريقنا بعد الإطلاق.
//   1. الجلسات: ولي أمر وموظفة يريان أجهزتهما، ويُخرجان غيرها، فلا تتجدد جلسته.
//   2. سجل التدقيق: من اطّلع على ملف طالبة، وتصدير البحث نفسه إلى Excel.
//   3. طلبات البيانات: تصحيح ونسخة وحذف، من التطبيق إلى شاشة المدرسة، بموعد 15 يومًا.
//   4. صفحة الحالة: خدمة منفصلة تفحص الرحلات الثلاث، وتعلن العطل وحدها، وتغلقه وحدها.
// اللقطات في artifacts/1b-stage9/. وفقدان المنطقة له تمرينه: scripts/region-loss-drill.sh.
//
//   cd apps/web && node e2e/demo-1b-stage9.mjs
import { execFileSync, spawn } from 'node:child_process';
import { randomUUID } from 'node:crypto';
import { mkdtempSync } from 'node:fs';
import { createServer } from 'node:http';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { chromium } from 'playwright';
import { FEES, GUARDIAN_NAME, psql, ROOT } from './school-fees.mjs';
import { acceptAndSignIn, apiSignIn, check, COLUMN, CORE, failed, goLive, GUARDIAN, guardianApp, HEADERS, json, left, messagesTo, nationalId, OPERATOR, post, press, schoolFile, shot, SIS, signIn, sleep, tokenOf, useShots, wait, WEB } from './support.mjs';
import { writeSheet } from './xlsx.mjs';

const SHOTS = useShots('1b-stage9');
const SIZE = 120;
const PASSWORD = 'demo-admin-password';
const STATUS = 'http://127.0.0.1:8099';
const IPHONE = 'Mozilla/5.0 (iPhone; CPU iPhone OS 18_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.5 Mobile/15E148 Safari/604.1';

let onFailure;
const watch = (page) => (onFailure = () => shot(page, 'failed', false));
const running = [];

/** دخول ولي الأمر من جهاز آخر، بلا متصفح. */
async function otherPhone(phone) {
  const codes = async () => (await messagesTo(phone)).filter((m) => m.parameters?.code);
  const before = (await codes()).length;
  await post(`${CORE}/auth/otp`, { phone: `+966${phone.slice(1)}` });
  const code = await wait(async () => ((await codes()).length > before ? (await codes())[0].parameters.code : undefined), 15, 0.3);
  const response = await fetch(`${CORE}/connect/token`, {
    method: 'POST', headers: { 'User-Agent': IPHONE },
    body: new URLSearchParams({ grant_type: 'urn:edu-erp:grant-type:otp', client_id: 'guardian-app', phone: `+966${phone.slice(1)}`, code }),
  });
  return response.json();
}
const renews = async (client, token) => (await fetch(`${CORE}/connect/token`, { method: 'POST', body: new URLSearchParams({ grant_type: 'refresh_token', client_id: client, refresh_token: token }) })).ok;
const refreshOf = (page) => page.evaluate(() => JSON.parse(sessionStorage.getItem('edu.session.staff')).refreshToken);

async function main() {
  const browser = await chromium.launch({ executablePath: process.env.CHROMIUM_PATH || undefined });
  const desktop = { viewport: { width: 1440, height: 900 }, deviceScaleFactor: 2, locale: 'ar-SA', timezoneId: 'Asia/Riyadh', acceptDownloads: true };
  const phone = { viewport: { width: 390, height: 844 }, deviceScaleFactor: 3, isMobile: true, hasTouch: true, locale: 'ar-SA', timezoneId: 'Asia/Riyadh' };
  const suffix = randomUUID().slice(0, 8);

  // ------------------------------------------------------------- المدرسة
  const op = await apiSignIn(OPERATOR.login, OPERATOR.password, 'ops-console');
  const school = await post(`${CORE}/ops/schools`, { name: { ar: 'مدرسة الأفق الأهلية', en: 'Al-Ofuq School' }, short_code: `ready-${suffix}`, campuses: [{ code: 'main', name: { ar: 'المبنى الرئيسي', en: 'Main' } }] }, op);
  const tenant = school.tenant_id;
  await post(`${CORE}/ops/schools/${tenant}/trial`, { plan: 'sis-complete', committed_quantity: SIZE }, op);
  await goLive(tenant, op, SIZE);
  const email = `ready.${suffix}@pilot.test`;
  await post(`${CORE}/ops/schools/${tenant}/admins`, { email, display_name: { ar: 'هند السبيعي', en: 'Hind Alsubaie' } }, op);
  const admin = await (await browser.newContext(desktop)).newPage();
  admin.setDefaultTimeout(20_000);
  const atAdmin = () => watch(admin);
  atAdmin();
  await acceptAndSignIn(admin, email, PASSWORD);
  const api = async (method, path, body) => {
    const response = await fetch(`${SIS}${path}`, { method, headers: { Authorization: `Bearer ${await tokenOf(admin)}`, ...(body ? { 'Content-Type': 'application/json' } : {}) }, body: body && JSON.stringify(body) });
    if (!response.ok) throw new Error(`${method} ${path}: ${response.status} ${await response.text()}`);
    return response.json();
  };
  const structure = await api('POST', '/academic/structure/template', { stages: null });
  const grades = structure.stages.flatMap((s) => s.grades);
  const year = await api('POST', '/academic/years', { code: '2026-2027', starts_on: '2026-08-23', ends_on: '2027-06-24' });
  await api('POST', `/academic/years/${year.id}/status`, { status: 'open' });
  const rows = schoolFile(grades).slice(0, SIZE);
  for (const code of new Set(rows.map((r) => r[COLUMN.grade + 1]))) {
    await api('POST', '/academic/sections', { grade_id: grades.find((g) => code.startsWith(`${g.code}-`)).id, code, capacity: 32, gender: 'mixed', campus_unit_id: school.campuses[0].id });
  }
  const families = Map.groupBy(rows, (r) => r[COLUMN.phone]);
  const [asks, leaves] = rows.filter((r) => families.get(r[COLUMN.phone]).length === 1);
  Object.assign(asks, { [COLUMN.name]: 'ليان منى العمري', [GUARDIAN_NAME]: 'منى العمري' });
  Object.assign(leaves, { [COLUMN.name]: 'سيف عبدالله القحطاني', [GUARDIAN_NAME]: 'عبدالله القحطاني' });
  await admin.goto(`${WEB}/students/import`);
  await admin.locator('input[type=file]').first().setInputFiles({ name: 'طلاب.xlsx', mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', buffer: writeSheet([HEADERS, ...rows]) });
  await admin.getByRole('button', { name: /استيراد الطلاب/ }).click({ timeout: 60_000 });
  await admin.getByText('استُورد الطلاب').first().waitFor({ timeout: 60_000 });
  const find = async (row) => (await api('GET', `/students?q=${encodeURIComponent(row[COLUMN.id])}`)).items[0];
  const [girl, boy] = [await find(asks), await find(leaves)];
  const today = new Date(Date.now() + 3 * 3600e3).toISOString().slice(0, 10);
  await api('POST', `/students/${boy.id}/withdrawal`, { effective_date: today, reason_code: 'relocation' });
  const teacherEmail = `ready.t.${suffix}@pilot.test`;
  await post(`${CORE}/staff/invitations`, { email: teacherEmail, display_name: { ar: 'أمل الغامدي', en: 'Amal Alghamdi' }, role: 'teacher', kind: 'teacher' }, await tokenOf(admin));
  const teacher = await (await browser.newContext(desktop)).newPage();
  watch(teacher);
  await acceptAndSignIn(teacher, teacherEmail, PASSWORD);
  const teacherSignedIn = Date.now();

  // ------------------------------------------------------------- 1. الجلسات
  console.log('1) الأجهزة التي دخلت بحسابي');
  const app = await guardianApp(browser, phone, asks[COLUMN.phone], watch);
  const lost = await otherPhone(asks[COLUMN.phone]);
  await press(app.getByRole('button', { name: /الإعدادات/ }));
  await press(app.getByRole('button', { name: /الأجهزة التي دخلت بحسابك/ }));
  const out = app.getByRole('button', { name: 'أخرجه' });
  await out.first().waitFor();
  await app.waitForTimeout(600);
  await shot(app, '01-app-devices-ar', false);
  const before = await renews('guardian-app', lost.refresh_token);
  await press(out);
  await app.waitForTimeout(700);
  await press(out.last());
  const gone = await wait(async () => (await out.count()) === 0, 15, 0.3);
  check('ولية الأمر أخرجت جوالها الضائع من التطبيق، فلا تتجدد جلسته', before && gone && !(await renews('guardian-app', lost.refresh_token)));

  atAdmin();
  const second = await (await browser.newContext({ ...desktop, viewport: { width: 1100, height: 800 } })).newPage();
  await signIn(second, email, PASSWORD);
  const forgotten = await refreshOf(second);
  await admin.goto(`${WEB}/devices`);
  await admin.getByTestId('other-device').first().waitFor();
  await shot(admin, '02-devices-ar');
  await admin.getByRole('button', { name: 'أخرج كل الأجهزة الأخرى' }).click();
  await admin.getByRole('dialog').getByRole('button', { name: 'أخرج كل الأجهزة الأخرى' }).click();
  await wait(async () => (await admin.getByTestId('other-device').count()) === 0, 15, 0.3);
  await admin.getByTestId('this-device').waitFor();
  check('والمديرة أخرجت كل أجهزتها الأخرى، وبقيت في جهازها', !(await renews('staff-portal', forgotten)) && (await admin.getByTestId('this-device').count()) === 1);

  // ------------------------------------------------------------- 2. سجل التدقيق
  console.log('2) من فعل ماذا');
  await admin.goto(`${WEB}/students/${girl.id}`);
  await admin.getByRole('link', { name: 'من اطّلع على ملفه' }).click();
  await admin.getByTestId('audit-total').waitFor();
  const total = async () => Number((await admin.getByTestId('audit-total').textContent()).replace(/\D/g, ''));
  // السطر يصل السجل بعد القراءة بلحظة: من سبقه يضغط «ابحث» ثانية
  const seen = await wait(async () => {
    if ((await total()) > 0) return total();
    await admin.getByRole('button', { name: 'ابحث' }).click();
    await admin.getByTestId('audit-total').waitFor();
    return false;
  }, 20, 0.7);
  await shot(admin, '03-audit-student-ar');
  check('من اطّلع على ملف الطالبة: بالاسم والوقت والجهة', seen > 0 && (await admin.getByRole('row').filter({ hasText: 'هند السبيعي' }).count()) > 0, `السطور: ${seen}`);
  await admin.goto(`${WEB}/audit`);
  await wait(async () => (await total()) > 0, 20, 0.5);
  const rowsShown = await total();
  const [download] = await Promise.all([admin.waitForEvent('download'), admin.getByRole('button', { name: /Excel/ }).click()]);
  const file = join(SHOTS, 'audit.xlsx');
  await download.saveAs(file);
  const exported = execFileSync('unzip', ['-p', file, 'xl/worksheets/sheet1.xml'], { maxBuffer: 1 << 26 }).toString().split('<row ').length - 1;
  check('والبحث نفسه في ملف Excel', exported >= rowsShown && exported <= rowsShown + 5, `السطور: ${rowsShown}`);

  // ------------------------------------------------------------- 3. طلبات البيانات
  console.log('3) حق ولي الأمر في بياناته');
  watch(app);
  const askFor = async (page, kind, fill) => {
    await press(page.getByRole('button', { name: kind }));
    await page.waitForTimeout(700);
    await fill?.();
    await press(page.getByRole('button', { name: 'أرسل الطلب' }));
    await page.waitForTimeout(1200);
  };
  await app.reload();
  await guardianReady(app);
  await press(app.getByRole('button', { name: /الإعدادات/ }));
  await press(app.getByRole('button', { name: /بياناتي عند المدرسة/ }));
  await app.getByText('طلباتي').waitFor();
  const right = nationalId(asks[COLUMN.id][0]);
  await askFor(app, /تصحيح بيان/, async () => {
    await press(app.getByRole('button', { name: 'رقم الهوية' }));
    await app.getByLabel(/القيمة الصحيحة/).last().click();
    await app.waitForTimeout(400);
    await app.keyboard.type(right, { delay: 20 });
    await shot(app, '04-app-correction-ar', false);
  });
  await askFor(app, /نسخة من البيانات/);
  const requests = async (closed = false) => (await api('GET', `/data-requests?closed=${closed}`)).items;
  const open = await wait(async () => (await requests()).length === 2 && requests(), 15, 0.5);
  const due = new Date(new Date(`${today}T00:00:00Z`).getTime() + 15 * 86_400_000).toISOString().slice(0, 10);
  check('طلبان من التطبيق وصلا إلى المدرسة، وموعدهما بعد 15 يومًا', open?.every((r) => r.due_on === due), due);

  const leaver = await guardianApp(browser, phone, leaves[COLUMN.phone], watch);
  await press(leaver.getByRole('button', { name: /الإعدادات/ }));
  await press(leaver.getByRole('button', { name: /بياناتي عند المدرسة/ }));
  await leaver.getByText('طلباتي').waitFor();
  await askFor(leaver, /حذف البيانات/, () => shot(leaver, '05-app-erase-ar', false));

  atAdmin();
  const openRequest = async (text) => {
    await admin.goto(`${WEB}/data-requests`);
    await admin.getByTestId('data-late').waitFor();
    await admin.locator('tbody tr').filter({ hasText: text }).first().getByRole('link').first().click();
  };
  await wait(async () => (await requests()).length === 3, 15, 0.5);
  await admin.goto(`${WEB}/data-requests`);
  await admin.locator('tbody tr').nth(2).waitFor();
  await shot(admin, '06-requests-ar');
  await openRequest('تصحيح');
  await admin.getByRole('button', { name: 'وافق وصحّح' }).waitFor();
  await shot(admin, '07-correction-ar');
  await admin.getByRole('button', { name: 'وافق وصحّح' }).click();
  const fixed = await wait(async () => (await api('GET', `/students/${girl.id}`)).id_number === right, 15, 0.5);
  check('التصحيح: وافقت المدرسة بعد مراجعة الأصل، فتغيّر رقم الهوية في ملف الطالبة', fixed);
  await openRequest('نسخة');
  await admin.getByRole('button', { name: 'جهّز النسخة وأرسلها' }).click();
  await admin.getByText(/النسخة متاحة حتى/).waitFor({ timeout: 30_000 });
  await app.reload();
  await guardianReady(app);
  await press(app.getByRole('button', { name: /الإعدادات/ }));
  await press(app.getByRole('button', { name: /بياناتي عند المدرسة/ }));
  await app.getByRole('button', { name: 'نزّلها' }).waitFor();
  await app.waitForTimeout(500);
  await shot(app, '08-app-copy-ready-ar', false);
  check('النسخة: ملف جاهز لصاحبته في التطبيق', (await app.getByRole('button', { name: 'نزّلها' }).count()) === 1);
  atAdmin();
  await openRequest('حذف');
  await admin.getByTestId('erasure').waitFor();
  await admin.getByRole('radio', { name: /يُحذف أيضًا/ }).check({ force: true });
  const confirm = admin.getByLabel('للتأكيد، اكتب رقم الطلب');
  await confirm.fill(await confirm.getAttribute('placeholder'));
  await shot(admin, '09-erasure-ar');
  await admin.getByRole('button', { name: 'احذف البيانات نهائيًا' }).click();
  const done = await wait(async () => (await requests()).length === 0 && (await requests(true)).every((r) => r.status === 'done'), 90, 1);
  const father = `+966${leaves[COLUMN.phone].slice(1)}`;
  const traces = [psql(`SELECT count(*) FROM student.student WHERE tenant_id = '${tenant}' AND (id_number = '${leaves[COLUMN.id]}' OR legal_name::text LIKE '%سيف عبدالله القحطاني%')`),
    psql(`SELECT count(*) FROM identity.person_identifier WHERE value_normalized = '${father}'`, 'edu_core'), psql(`SELECT count(*) FROM notify.message WHERE recipient_hint LIKE '%${father.slice(-9)}%'`, 'edu_core')];
  check('الحذف: طالب غادر، فلا اسمه ولا هويته ولا جوال ولي أمره في القاعدتين', done && traces.every((n) => n === '0'), `آثار باقية: ${traces.join('، ')}`);

  // ------------------------------------------------------------- 4. صفحة الحالة
  console.log('4) صفحة الحالة تعمل حين تقع المنصة');
  const setup = await api('GET', `/fees/years/${year.id}/setup`);
  const codes = setup.items.map((i) => i.code);
  await api('PUT', `/fees/years/${year.id}/setup`, {
    ...setup, approve: true, grades: structure.stages.flatMap((s, i) => s.grades.map((g) => ({ grade_id: g.id, amounts: codes.slice(0, 4).map((item_code, j) => ({ item_code, amount: FEES[i][j] })) }))),
  });
  await api('PUT', '/einvoice/seller', { registration_name: 'مدرسة الأفق الأهلية', vat_number: '399999999900003', commercial_registration: '1010010000', street: 'طريق الملك فهد', building_number: '2322', district: 'العليا', city: 'الرياض', postal_zone: '23333' });
  await api('PUT', '/fees/gateway', { secret_key: `sk_test_${randomUUID().replaceAll('-', '')}` });
  const [first] = (await api('GET', `/fees/years/${year.id}/setup`)).plans.flatMap((p) => p.installments.map((i) => i.due_on)).sort().filter((d) => d >= '2026-09-01');
  const preview = await api('GET', `/fees/years/${year.id}/issuing/preview?due_on=${first}`);
  await api('POST', `/fees/years/${year.id}/issuing`, { due_on: first, invoices: preview.invoices, total: preview.total });
  const staff = await wait(async () => (await api('GET', '/academic/teachers'))[0], 20);
  const section = (await api('GET', '/academic/structure')).stages.flatMap((s) => s.grades).flatMap((g) => g.sections).find((s) => s.enrolled > 1);
  await api('PUT', `/academic/sections/${section.id}/assignments`, { assignments: [{ teacher_profile_id: staff.profile_id ?? staff.id, is_homeroom: true }] });

  // ما بين خدمة الحالة وإدارة الطلاب، ليقع العطل بأمرنا والمنظومة المحلية تعمل
  let down = false;
  const wire = createServer(async (request, response) => {
    const chunks = [];
    for await (const c of request) chunks.push(c);
    if (down) return response.writeHead(503).end();
    const { host, connection, 'content-length': _, 'transfer-encoding': __, ...headers } = request.headers;
    const answer = await fetch(`${SIS}${request.url}`, { method: request.method, headers, body: chunks.length ? Buffer.concat(chunks) : undefined });
    response.writeHead(answer.status, { 'content-type': answer.headers.get('content-type') ?? 'text/plain' }).end(Buffer.from(await answer.arrayBuffer()));
  });
  await new Promise((r) => wire.listen(0, '127.0.0.1', r));
  const env = {
    ...process.env, ASPNETCORE_URLS: STATUS, Status__Directory: mkdtempSync(join(tmpdir(), 'edu-status-')), Status__Every: '00:00:03', Status__Core: `${CORE}/`, Status__Sis: `http://127.0.0.1:${wire.address().port}/`,
    Status__Portal: `${WEB}/`, Status__Guardian: `${GUARDIAN}/`, Status__TeacherEmail: teacherEmail, Status__TeacherPassword: PASSWORD, Status__TeacherTotpSecret: left(teacherEmail),
  };
  const service = (...args) => spawn('dotnet', ['run', '--project', join(ROOT, 'services/status/src/EduErp.Status'), '-c', 'Release', '--no-launch-profile', '--', ...args], { env, detached: true, stdio: ['pipe', 'ignore', 'inherit'] });
  const codesOf = async () => (await messagesTo(asks[COLUMN.phone])).filter((m) => m.parameters?.code);
  const sent = (await codesOf()).length;
  const enroll = service('enroll', `+966${asks[COLUMN.phone].slice(1)}`);
  enroll.stdin.end(`${await wait(async () => ((await codesOf()).length > sent ? (await codesOf())[0].parameters.code : undefined), 90, 0.5)}\n`);
  await new Promise((r) => enroll.on('exit', r));
  await sleep(Math.max(0, 31_000 - (Date.now() - teacherSignedIn))); // رمز المصادقة لا يُقبل مرتين
  running.push(service());
  const board = () => json(`${STATUS}/status.json`);
  const all = (ok) => async () => (await board()).parts.every((p) => p.ok === ok || p.part === 'signin');
  const healthy = await wait(async () => (await board()).parts.every((p) => p.ok) && board(), 60, 0.5);
  check('الأجزاء الأربعة تعمل: دخل الفحص وحفظ حضورًا وفتح صفحة دفع، ولم يدفع', healthy && psql(`SELECT count(*) FROM fees.payment WHERE tenant_id = '${tenant}'`) === '0');
  const status = await (await browser.newContext({ ...desktop, viewport: { width: 1000, height: 900 } })).newPage();
  watch(status);
  await status.goto(STATUS);
  await shot(status, '10-status-ok-ar');
  down = true;
  const fell = Date.now();
  const announced = await wait(async () => (await board()).open_incidents > 0 && all(false)(), 40, 0.3);
  check('إدارة الطلاب توقفت: الصفحة أعلنت العطل وحدها بعد فحصين، والدخول باقٍ يعمل', announced && (await board()).parts.find((p) => p.part === 'signin').ok, `${((Date.now() - fell) / 1000).toFixed(0)} ث، والفحص هنا كل 3 ثوانٍ بدل دقيقة`);
  await status.goto(STATUS);
  await shot(status, '11-status-down-ar');
  await status.goto(`${STATUS}/en`);
  await shot(status, '12-status-down-en');
  down = false;
  const closed = await wait(async () => (await board()).open_incidents === 0, 60, 0.5);
  check('وعادت، فأُغلق العطل وحده بعد خمسة فحوص ناجحة', closed);
  wire.close();

  await browser.close();
  console.log(`\nاللقطات في ${SHOTS}\ntenant ${tenant}`);
  console.log(failed.length ? `\nفشل: ${failed.join('، ')}` : '\nكل الفحوص نجحت.');
  stop();
  process.exit(failed.length ? 1 : 0);
}

/** بعد تحديث الصفحة: التطبيق يستعيد جلسته، وتُفتح طبقة قارئ الشاشة من جديد. */
async function guardianReady(app) {
  await app.locator('flt-semantics-placeholder').waitFor({ state: 'attached', timeout: 30_000 });
  await app.evaluate(() => document.querySelector('flt-semantics-placeholder').click());
  await app.getByRole('tab', { name: /الفواتير/ }).waitFor({ timeout: 30_000 });
}

// «dotnet run» يشغّل الخدمة ابنًا له: يُوقفان معًا
const stop = () => running.forEach((p) => { try { process.kill(-p.pid); } catch { /* توقفت */ } });

main().catch(async (e) => {
  console.error(e);
  await onFailure?.().catch(() => {});
  stop();
  process.exit(1);
});
