// معيار الخروج من الشريحة 1أ (docs/phase1a-build-plan-ar.md، القسم 1) في عرض واحد: مدرسة من 3,000 طالب من أول ملف Excel
// حتى إقفال اليوم. كل رقم مالي يُقارن بحساب مستقل من ملف المدرسة ومما دفعه هذا العرض، لا من الخدمة.
//   1. التجهيز من Excel   2. إصدار القسط   3. الدفع الإلكتروني   4. الخزينة   5. الانسحاب بالسياستين   6. الحضور   7. التقارير
//   8. محاكاة العام، وفيها الفصل الأول، اختبار قائم بذاته (tests/year/run.sh)، وتُقرأ هنا نتيجة آخر تشغيل كامل.
// اللقطات في artifacts/1a-exit/. وفواتير المدرسة كلها موقعةً في artifacts/einvoice/school/ لأداة الهيئة:
//
//   cd apps/web && npm run demo:1a-exit               (STUDENTS لعدد آخر، وSKIP_SDK=1 بلا أداة الهيئة)
//   scripts/zatca-validate-school.sh                  (كل الفواتير، لا العينة)
import { execFileSync } from 'node:child_process';
import { randomUUID } from 'node:crypto';
import { existsSync, mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { chromium } from 'playwright';
import { breakRows, expected, FEES, forOfficialTool, GUARDIAN_NAME, NATIONALITY, psql, ROOT } from './school-fees.mjs';
import { acceptAndSignIn, apiSignIn, check, COLUMN, CORE, COUNT, failed, goLive, guardianApp, HEADERS, messagesTo, OPERATOR, pick, post, press, schoolFile, shot, SIS, switchLanguage, tokenOf, useShots, wait, WEB } from './support.mjs';
import { readSheet, writeSheet } from './xlsx.mjs';

const SHOTS = useShots('1a-exit');
const SECTION = COLUMN.grade + 1;
const DUE = '2026-09-15';
const LEFT_ON = '2026-09-10';
const today = new Intl.DateTimeFormat('en-CA', { timeZone: 'Asia/Riyadh' }).format(new Date());
const money = (n) => (Number.isInteger(n) ? n.toLocaleString('en') : n.toLocaleString('en', { minimumFractionDigits: 2, maximumFractionDigits: 2 }));
const cents = (n) => Math.round(Number(n) * 100);
const seconds = (from) => (Date.now() - from) / 1000;
const xlsx = (buffer, name) => ({ name, mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', buffer });

/** شعبة من 40 طالبة، وثلاث أسر معروفة كل طالب فيها وحيد أبيه: ريم تدفع أسرتها من التطبيق، وعمر ينسحب بالتناسب، وسعد بالسياسة الأخرى. */
function shape(rows, grade) {
  const target = `${grade.code}-1`;
  const inGrade = rows.filter((r) => r[COLUMN.grade] === grade.name.ar);
  const missing = 40 - inGrade.filter((r) => r[SECTION] === target).length;
  inGrade.filter((r) => ['3', '5', '7'].some((n) => r[SECTION] === `${grade.code}-${n}`)).slice(0, missing).forEach((r) => (r[SECTION] = target));
  const phones = Map.groupBy(rows, (r) => r[COLUMN.phone]);
  const single = inGrade.filter((r) => phones.get(r[COLUMN.phone]).length === 1 && r[NATIONALITY].startsWith('سعودي'));
  const reem = single.find((r) => r[SECTION] === target);
  const [omar, saad] = single.filter((r) => r[COLUMN.gender] === 'ذكر');
  const names = [[reem, 'ريم', 'Reem Alqahtani', 'عبدالله سعد القحطاني'], [omar, 'عمر', 'Omar Alotaibi', 'خالد ناصر العتيبي'], [saad, 'سعد', 'Saad Alharbi', 'ماجد فهد الحربي']];
  return names.map(([row, name, latin, father]) => {
    row[COLUMN.name] = `${name} ${father}`;
    row[COLUMN.name + 1] = latin;
    row[GUARDIAN_NAME] = father;
    return { name: row[COLUMN.name], phone: row[COLUMN.phone], guardian: father };
  });
}

let onFailure;
const watch = (page) => (onFailure = () => shot(page, 'failed', false));

async function main() {
  const browser = await chromium.launch({ executablePath: process.env.CHROMIUM_PATH || undefined });
  const desktop = { viewport: { width: 1440, height: 900 }, deviceScaleFactor: 2, locale: 'ar-SA', timezoneId: 'Asia/Riyadh', acceptDownloads: true };
  const phone = { viewport: { width: 390, height: 844 }, deviceScaleFactor: 3, isMobile: true, hasTouch: true, locale: 'ar-SA', timezoneId: 'Asia/Riyadh' };
  const suffix = randomUUID().slice(0, 8);

  // ------------------------------------------------------------- 1. التجهيز
  console.log(`1) التجهيز من ملفات Excel: مدرسة جديدة من ${COUNT} طالب`);
  const op = await apiSignIn(OPERATOR.login, OPERATOR.password, 'ops-console');
  const school = await post(`${CORE}/ops/schools`, {
    name: { ar: `مدارس النخبة الأهلية ${suffix}`, en: `Al-Nukhba Schools ${suffix}` }, short_code: `nukhba-${suffix}`,
    campuses: [{ code: 'girls', name: { ar: 'فرع البنات', en: 'Girls campus' } }, { code: 'boys', name: { ar: 'فرع البنين', en: 'Boys campus' } }],
  }, op);
  await post(`${CORE}/ops/schools/${school.tenant_id}/trial`, { plan: 'sis-complete', committed_quantity: COUNT }, op);
  await goLive(school.tenant_id, op, COUNT);
  const adminEmail = `head.${suffix}@pilot.test`;
  await post(`${CORE}/ops/schools/${school.tenant_id}/admins`, { email: adminEmail, display_name: { ar: 'منى الشهري', en: 'Mona Alshehri' } }, op);
  const admin = await (await browser.newContext(desktop)).newPage();
  watch(admin);
  await acceptAndSignIn(admin, adminEmail, 'demo-admin-password');
  const as = (page) => async (method, path, body, raw) => {
    const response = await fetch(`${SIS}${path}`, { method, headers: { Authorization: `Bearer ${await tokenOf(page)}`, ...(body ? { 'Content-Type': 'application/json' } : {}) }, body: body && JSON.stringify(body) });
    if (!response.ok) throw new Error(`${method} ${path}: ${response.status} ${await response.text()}`);
    return raw ? Buffer.from(await response.arrayBuffer()) : response.json();
  };
  const api = as(admin);
  const structure = await api('POST', '/academic/structure/template', { stages: null });
  const grades = structure.stages.flatMap((s) => s.grades);
  const year = await api('POST', '/academic/years', { code: '2026-2027', starts_on: '2026-08-23', ends_on: '2027-06-24', terms: [
    { code: 'T1', starts_on: '2026-08-23', ends_on: '2027-01-07' }, { code: 'T2', starts_on: '2027-01-17', ends_on: '2027-06-24' },
  ] });
  await api('POST', `/academic/years/${year.id}/status`, { status: 'open' });

  const rows = schoolFile(grades);
  const fifth = grades.find((g) => g.code === 'G5');
  const [reem, omar, saad] = shape(rows, fifth);
  const broken = breakRows(rows);
  const upload = async (buffer, name) => {
    await admin.locator('input[type=file]').first().setInputFiles(xlsx(buffer, name));
    await admin.getByText('صفوف تحتاج انتباهك').waitFor({ timeout: 60000 });
  };
  const count = async (label) => Number(((await admin.getByRole('group', { name: label, exact: true }).textContent()).match(/\d+/) ?? [])[0]);
  await admin.goto(`${WEB}/students/import`);
  await upload(writeSheet([HEADERS, ...rows]), 'طلاب-النخبة.xlsx');
  // الهيكل من الملف نفسه: شعبه ليست في المدرسة بعد، فتُراجع بأعدادها وتُنشأ دفعة واحدة
  const createSections = admin.getByRole('button', { name: /إنشاء الشعب/ });
  await createSections.scrollIntoViewIfNeeded();
  await shot(admin, '01-import-sections-ar', false);
  await createSections.click();
  await createSections.waitFor({ state: 'detached', timeout: 60000 });
  await admin.getByText('صفوف تحتاج انتباهك').waitFor();
  const expectedErrors = broken.size + 1; // الهوية المكررة خطأ في صفّيها
  const errors = await count('بخطأ');
  check(`تقرير الأخطاء وجد المزروع كله ولا غيره (${expectedErrors})`, errors === expectedErrors && (await api('GET', '/students?page_size=1')).total === 0, `${errors} صفًا بخطأ، ولم يُستورد شيء`);
  await shot(admin, '02-import-errors-ar', false);
  const reportDownload = admin.waitForEvent('download');
  await admin.getByRole('button', { name: /تنزيل ملف الأخطاء/ }).click();
  const report = readSheet(readFileSync(await (await reportDownload).path()));
  for (const [row, { column, right }] of broken) {
    report[row + 1][column] = right;
    rows[row][column] = right;
  }
  await upload(writeSheet(report), 'طلاب-النخبة-مصحح.xlsx');
  await admin.getByRole('group', { name: 'بخطأ', exact: true }).getByText('0', { exact: true }).waitFor({ timeout: 60000 });
  const started = Date.now();
  await admin.getByRole('button', { name: /استيراد الطلاب/ }).click({ timeout: 60000 });
  await admin.getByText('استُورد الطلاب').first().waitFor({ timeout: 180000 });
  const listed = await api('GET', '/students?page_size=1');
  const made = (await api('GET', '/attendance/sections')).sections.length;
  check('الملف المصحَّح استُورد كاملًا، وشعبه أُنشئت منه', listed.total === COUNT && listed.counts.unplaced === 0 && listed.counts.no_financial_guardian === 0 && made === new Set(rows.map((r) => r[SECTION])).size, `${money(COUNT)} طالب في ${seconds(started).toFixed(1)} ث، و${made} شعبة`);
  await shot(admin, '03-import-done-ar', false);

  const setup = await api('GET', `/fees/years/${year.id}/setup`);
  const codes = setup.items.map((i) => i.code);
  await api('PUT', `/fees/years/${year.id}/setup`, {
    ...setup, approve: true, options: { ...setup.options, withdrawal_policy: 'prorate_credit' },
    grades: structure.stages.flatMap((s, i) => s.grades.map((g) => ({ grade_id: g.id, amounts: codes.slice(0, 4).map((item_code, j) => ({ item_code, amount: FEES[i][j] })) }))),
  });
  await api('PUT', '/einvoice/seller', { registration_name: 'شركة النخبة للتعليم الأهلي', vat_number: '399999999900003', commercial_registration: '1010010000', street: 'طريق الملك فهد', building_number: '2322', district: 'الملقا', city: 'الرياض', postal_zone: '13521' });
  await api('PUT', '/fees/gateway', { secret_key: `sk_test_${randomUUID().replaceAll('-', '')}` });

  await admin.goto(`${WEB}/students/import/balances`);
  const balanceDownload = admin.waitForEvent('download');
  await admin.getByRole('button', { name: 'تنزيل القالب' }).click();
  const templateFile = readFileSync(await (await balanceDownload).path());
  const template = readSheet(templateFile);
  const balanceColumn = template[0].findIndex((h) => /الرصيد/.test(h));
  const known = [reem, omar, saad].map((f) => f.name);
  const owing = template.slice(1).filter((r) => !r.some((v) => known.includes(v))).filter((_, i) => i % 70 === 0).slice(0, 40);
  owing.forEach((r, i) => { r[balanceColumn] = String(1000 + i * 125.5); });
  const opening = owing.reduce((sum, r) => sum + cents(r[balanceColumn]), 0);
  await admin.locator('input[type=file]').first().setInputFiles(xlsx(writeSheet(template), 'الأرصدة.xlsx'));
  await admin.getByText('مراجعة', { exact: true }).waitFor();
  await shot(admin, '04-opening-balances-ar', false);
  await admin.getByRole('button', { name: /إصدار الفواتير الافتتاحية/ }).click();
  await admin.getByText(/صدرت الفواتير الافتتاحية/).waitFor();
  const openingRun = (await api('GET', `/fees/years/${year.id}/issuing`)).runs.find((r) => r.kind === 'opening_balance');
  check('الأرصدة الافتتاحية من ملفها، بلا إبلاغ للهيئة', cents(openingRun.total) === opening && openingRun.reported === 0, `${openingRun.invoice_count} فاتورة بإجمالي ${money(opening / 100)} ر.س`);

  // رصيد دائن من النظام السابق: دفعة منقولة بمرجعها قبل أول إصدار، فتُخصم من القسط (docs/runbooks/pilot-school-ar.md)
  const phones = Map.groupBy(rows, (r) => r[COLUMN.phone]);
  const carried = rows.find((r, i) => i > 500 && phones.get(r[COLUMN.phone]).length === 1 && !known.includes(r[COLUMN.name]) && !owing.some((o) => o.includes(r[COLUMN.name])));
  const carriedStudent = (await api('GET', `/students?q=${encodeURIComponent(carried[COLUMN.id])}`)).items[0];
  const carriedId = (await api('GET', `/students/${carriedStudent.id}`)).guardians.find((g) => g.is_financially_responsible).profile_id;
  await api('POST', '/fees/till', { opening_float: 0 });
  await admin.goto(`${WEB}/collect?guardian=${carriedId}`);
  await admin.getByLabel(/^المبلغ/).fill('750');
  await admin.getByRole('button', { name: /تحويل بنكي/ }).click();
  await admin.getByLabel(/^رقم التحويل/).fill('رصيد منقول من النظام السابق');
  await shot(admin, '04-carried-credit-ar');
  await admin.getByRole('button', { name: 'تسجيل الدفعة وإصدار الإيصال' }).click();
  await admin.getByTestId('receipt-number').waitFor();
  const ledger = [{ method: 'bank_transfer', amount: 75000 }]; // كل ما سجّله هذا العرض من دفعات، بالهللة

  // ------------------------------------------------------------- 2. إصدار القسط
  console.log('2) إصدار القسط الأول');
  const stageOf = (row) => structure.stages.findIndex((s) => s.grades.some((g) => g.name.ar === row[COLUMN.grade]));
  const want = expected(rows, grades, stageOf);
  await admin.goto(`${WEB}/invoices`);
  await admin.getByRole('combobox', { name: 'القسط', exact: true }).click();
  await admin.getByRole('option', { name: /القسط 1 ·/ }).click();
  await admin.getByText('معاينة إصدار القسط 1').waitFor();
  await admin.getByRole('button', { name: /إصدار الفواتير الآن/ }).click({ timeout: 60000 });
  const issuing = Date.now();
  await admin.getByRole('dialog').getByRole('button', { name: 'نعم، أصدِرها' }).click();
  await admin.getByText(/صدرت الفواتير: /).waitFor({ timeout: 300000 });
  const took = seconds(issuing);
  const run = (await api('GET', `/fees/years/${year.id}/issuing`)).runs.find((r) => r.kind !== 'opening_balance');
  check(`قسط ${money(COUNT)} طالب في أقل من 5 دقائق`, took < 300, `${money(run.invoice_count)} فاتورة في ${took.toFixed(1)} ث`);
  check('بخصوماته وضريبته كما يقولها حساب مستقل من ملف المدرسة، بالهللة', run.invoice_count === want.invoices && cents(run.total) === cents(want.total), `${money(want.subtotal)} − خصم ${money(want.discount)} + ضريبة ${money(want.tax)} = ${money(want.total)} ر.س`);
  await shot(admin, '05-issued-ar');
  const carriedAccount = await api('GET', `/fees/accounts/${carriedId}`);
  check('والرصيد الدائن المنقول خُصم من قسطه', carriedAccount.credit === 0 && cents(carriedAccount.outstanding) === cents(want.byPhone.get(carried[COLUMN.phone])) - 75000, `المتبقي ${money(carriedAccount.outstanding)} ر.س`);

  // فواتير المدرسة كلها كما وُقّعت، بترتيب سلسلتها
  const documents = psql(`SELECT icv, coalesce(invoice_id, credit_note_id), invoice_hash FROM einvoice.zatca_document WHERE tenant_id = '${school.tenant_id}' ORDER BY icv`).split('\n').map((l) => l.split('|'));
  const all = join(ROOT, 'artifacts', 'einvoice', 'school');
  rmSync(all, { recursive: true, force: true });
  mkdirSync(all, { recursive: true });
  const queue = [...documents];
  await Promise.all(Array.from({ length: 8 }, async () => {
    for (let d; (d = queue.shift()); ) writeFileSync(join(all, `${d[0].padStart(6, '0')}.xml`), await api('GET', `/einvoice/documents/${d[1]}/xml`, undefined, true));
  }));
  writeFileSync(join(all, 'hashes.txt'), documents.map((d) => `${d[0].padStart(6, '0')} ${d[2]}`).join('\n') + '\n');
  check('كل فاتورة في سلسلة الهيئة بلا فجوة', documents.length === want.invoices && documents.every((d, i) => Number(d[0]) === i + 1), `${money(documents.length)} مستندًا`);
  if (process.env.SKIP_SDK !== '1') {
    const sample = [0, Math.floor(documents.length / 2), documents.length - 1].map((i) => documents[i]);
    const dirs = sample.map(([icv]) => forOfficialTool(`exit-${icv}`, readFileSync(join(all, `${icv.padStart(6, '0')}.xml`)).toString(), Number(icv), school.tenant_id));
    if (sample[0][0] === '1') rmSync(join(dirs[0], 'pih.txt'), { force: true }); // أول السلسلة
    let output;
    try {
      output = execFileSync('bash', [join(ROOT, 'scripts', 'zatca-validate.sh'), ...dirs], { encoding: 'utf8' });
    } catch (e) {
      output = `FAILED\n${e.stdout}\n${e.stderr}`;
    }
    const passed = output.match(/GLOBAL VALIDATION RESULT = PASSED|validation result : PASSED/g)?.length ?? 0;
    check('أداة الهيئة الرسمية تقبل أول السلسلة وأوسطها وآخرها بلا خطأ ولا تحذير', !output.includes('FAILED') && passed >= sample.length, 'والفواتير كلها في scripts/zatca-validate-school.sh');
    if (output.includes('FAILED')) console.log(output);
  }

  // ------------------------------------------------------------- 3. الدفع الإلكتروني
  console.log('3) الدفع من التطبيق ومن رابط الرسالة');
  await wait(async () => psql(`SELECT count(*) FROM fees.guardian_message WHERE tenant_id = '${school.tenant_id}' AND status = 'waiting'`) === '0', 240);
  const account = async (name) => {
    const student = (await api('GET', `/students?q=${encodeURIComponent(name)}`)).items[0];
    return { student, id: (await api('GET', `/students/${student.id}`)).guardians.find((g) => g.is_financially_responsible).profile_id };
  };
  const reemHome = await account(reem.name);
  const app = await guardianApp(browser, phone, reem.phone, watch);
  await app.getByRole('button', { name: 'عرض الفاتورة والدفع' }).click();
  const pay = app.getByRole('button', { name: /^ادفع/ });
  await pay.waitFor();
  await shot(app, '06-guardian-invoice-ar', false);
  await app.mouse.move(195, 600);
  await app.mouse.wheel(0, 300);
  await app.waitForTimeout(400);
  const [gateway] = await Promise.all([app.context().waitForEvent('page'), press(pay)]);
  await gateway.getByText('بوابة تجريبية للتطوير').waitFor();
  await gateway.locator('button[value=paid], button:not(.no)').first().click();
  const reemPaid = await wait(async () => (await api('GET', `/fees/accounts/${reemHome.id}`)).payments[0], 60, 0.5);
  check('ولي الأمر دفع فاتورته من التطبيق', cents(reemPaid.amount) === cents(want.byPhone.get(reem.phone)), `${money(reemPaid.amount)} ر.س، الإيصال ${reemPaid.receipt_number}`);
  ledger.push({ method: 'online', amount: cents(reemPaid.amount) });
  await gateway.close().catch(() => {});

  const linked = rows.find((r) => r[NATIONALITY].startsWith('سعودي') && r !== carried && ![reem, omar, saad].some((f) => f.phone === r[COLUMN.phone]) && !owing.some((o) => o.includes(r[COLUMN.name])));
  const sms = await wait(async () => (await messagesTo(linked[COLUMN.phone])).find((m) => m.parameters?.link)?.parameters, 30);
  const page = await (await browser.newContext(phone)).newPage();
  watch(page);
  await page.goto(sms.link);
  await page.getByRole('button', { name: /^ادفع/ }).click();
  await page.getByText('بوابة تجريبية للتطوير').waitFor();
  await page.locator('button[value=paid], button:not(.no)').first().click();
  await page.getByText(/سُددت الفاتورة/).waitFor({ timeout: 60000 });
  await shot(page, '07-pay-link-done-ar', false);
  const linkPaid = cents(want.byPhone.get(linked[COLUMN.phone]));
  ledger.push({ method: 'online', amount: linkPaid });
  check('وآخر من رابط الرسالة بلا دخول', Number(psql(`SELECT count(*) FROM fees.payment WHERE tenant_id = '${school.tenant_id}' AND checkout_id IS NOT NULL AND amount = ${linkPaid / 100}`)) >= 1, `${money(linkPaid / 100)} ر.س`);

  // ------------------------------------------------------------- 4. الخزينة
  console.log('4) التحصيل النقدي وإقفال اليوم');
  const cashierEmail = `cashier.${suffix}@pilot.test`;
  await post(`${CORE}/staff/invitations`, { email: cashierEmail, display_name: { ar: 'فهد الشمري', en: 'Fahad Alshammari' }, role: 'cashier' }, await tokenOf(admin));
  const cashier = await (await browser.newContext(desktop)).newPage();
  watch(cashier);
  await acceptAndSignIn(cashier, cashierEmail, 'demo-cashier-password');
  await cashier.getByRole('link', { name: 'التحصيل والخزينة' }).click();
  await cashier.getByLabel(/^عهدة الفتح/).fill('500');
  await cashier.getByRole('button', { name: 'فتح الخزينة' }).click();
  await cashier.getByText(/مفتوحة منذ/).first().waitFor();
  const collect = as(cashier);
  const invoices = (await api('GET', `/fees/invoices?year_id=${year.id}&page_size=100`)).items;
  // من عليه رصيد افتتاحي وقسط يدفع مبلغًا بلا اختيار فاتورة: الأقدم أولًا
  const oldest = psql(`SELECT o.guardian_profile_id, o.id, o.total FROM fees.invoice o JOIN fees.invoice i ON i.guardian_profile_id = o.guardian_profile_id AND i.tenant_id = o.tenant_id AND NOT i.is_opening_balance WHERE o.tenant_id = '${school.tenant_id}' AND o.is_opening_balance ORDER BY o.number LIMIT 1`).split('|');
  await cashier.goto(`${WEB}/collect?guardian=${oldest[0]}`);
  await cashier.getByTestId('due-now').waitFor();
  const mixed = Number(oldest[2]) + 500;
  await collect('POST', '/fees/payments', { request_id: randomUUID(), guardian_id: oldest[0], amount: mixed, method: 'cash', invoice_id: null, reference: null });
  ledger.push({ method: 'cash', amount: cents(mixed) });
  const split = (await collect('GET', `/fees/accounts/${oldest[0]}`)).payments[0].allocations;
  check('الدفعة سددت أقدم فاتورة أولًا، والباقي على التي بعدها', split.length === 2 && split.some((a) => a.invoice_id === oldest[1] && cents(a.amount) === cents(oldest[2])) && split.some((a) => cents(a.amount) === 50000), `${money(mixed)} = ${money(Number(oldest[2]))} + 500`);
  const busy = new Set([oldest[0], reemHome.id]);
  const special = await Promise.all([omar, saad].map((f) => account(f.name)));
  special.forEach((s) => busy.add(s.id));
  const others = invoices.filter((i) => !i.is_opening_balance && i.outstanding === i.total).slice(0, 30);
  const details = await Promise.all(others.map((i) => api('GET', `/fees/invoices/${i.id}`)));
  const settled = details.filter((d) => !busy.has(d.guardian_id));
  const burst = Date.now();
  const many = await Promise.all(settled.map((d, n) => collect('POST', '/fees/payments', { request_id: randomUUID(), guardian_id: d.guardian_id, amount: n % 3 ? d.outstanding : 1000 + n, method: n % 2 ? 'mada' : 'cash', invoice_id: d.id, reference: null })));
  many.forEach((p) => ledger.push({ method: p.method, amount: cents(p.amount) }));
  // أسرة عمر تسدد قبل انسحابه، وأسرة سعد لم تدفع
  const omarBill = (await api('GET', `/fees/accounts/${special[0].id}`)).invoices[0];
  await collect('POST', '/fees/payments', { request_id: randomUUID(), guardian_id: special[0].id, amount: omarBill.outstanding, method: 'mada', invoice_id: omarBill.id, reference: null });
  ledger.push({ method: 'mada', amount: cents(omarBill.outstanding) });
  const receipts = psql(`SELECT receipt_number FROM fees.payment WHERE tenant_id = '${school.tenant_id}' ORDER BY receipt_number`).split('\n').map((r) => Number(r.split('-').at(-1)));
  check('أرقام الإيصالات كلها متتالية بلا فجوة', receipts.length === ledger.length && receipts.every((n, i) => n === i + 1), `${receipts.length} إيصالًا، منها ${many.length} متزامنة في ${seconds(burst).toFixed(1)} ث`);

  await cashier.goto(`${WEB}/collect`);
  await cashier.getByRole('button', { name: 'إقفال اليومية ومطابقة النقد' }).click();
  const cash = 50000 + ledger.filter((p) => p.method === 'cash').reduce((s, p) => s + p.amount, 0);
  const closing = cashier.getByRole('dialog');
  await closing.getByLabel(/^النقد المعدود/).fill(String(cash / 100));
  await closing.getByText('مطابق', { exact: true }).waitFor();
  await shot(cashier, '08-till-close-ar', false);
  await closing.getByRole('button', { name: 'إقفال الخزينة' }).click();
  await cashier.getByText('خزينتك مغلقة').waitFor();
  check('الخزينة أُقفلت، والنقد المعدود من حساب مستقل مطابق', true, `${money(cash / 100)} ر.س مع العهدة`);

  // ------------------------------------------------------------- 5. الانسحاب بالسياستين
  console.log('5) انسحاب في منتصف العام بالسياستين');
  watch(admin);
  const [tuition, books, activities, uniform] = FEES[stageOf(rows.find((r) => r[COLUMN.name] === omar.name))].map((x) => x * 100);
  // شهر من عشرة على كل بند: المفوتر في القسط الأول 40% من الدراسية والأنشطة، والكتب والزي كاملة
  const credit = Math.round(tuition * 0.3) + Math.round(books * 0.9 * 1.15) + Math.round(activities * 0.3 * 1.15) + Math.round(uniform * 0.9 * 1.15);
  await admin.goto(`${WEB}/students/${special[0].student.id}`);
  await admin.getByRole('link', { name: 'تسجيل انسحاب' }).click();
  await admin.getByLabel('تاريخ الخروج').fill(LEFT_ON);
  await pick(admin, 'السبب', 'انتقال السكن');
  const confirm = admin.getByRole('button', { name: 'تأكيد الانسحاب وإصدار الإشعار' });
  await confirm.waitFor();
  await shot(admin, '09-withdraw-prorate-ar');
  await confirm.click();
  await admin.getByText(/وصدر الإشعار الدائن/).waitFor();
  const omarAfter = await api('GET', `/fees/accounts/${special[0].id}`);
  check('سياسة المدرسة، التناسب: إشعار دائن آلي بالفرق، ورصيد لولي الأمر', cents(omarAfter.credit) === credit && omarAfter.outstanding === 0, `${money(credit / 100)} ر.س بحساب مستقل`);
  const saadBill = cents(want.byPhone.get(saad.phone));
  await admin.goto(`${WEB}/students/${special[1].student.id}`);
  await admin.getByRole('link', { name: 'تسجيل انسحاب' }).click();
  await admin.getByLabel('تاريخ الخروج').fill(LEFT_ON);
  await admin.getByRole('radio', { name: /إلغاء غير الصادر/ }).click();
  await pick(admin, 'السبب', 'انتقال السكن');
  await admin.getByText('لا إشعار دائن: الفواتير الصادرة تبقى مستحقة.').waitFor();
  await shot(admin, '10-withdraw-cancel-ar');
  await admin.getByRole('button', { name: 'تأكيد الانسحاب', exact: true }).click();
  await wait(async () => (await api('GET', `/students/${special[1].student.id}`)).status === 'withdrawn', 20, 0.5);
  const saadAfter = await api('GET', `/fees/accounts/${special[1].id}`);
  const second = setup.plans[0].installments?.[1]?.due_on ?? '2027-01-15';
  const next = await api('GET', `/fees/years/${year.id}/issuing/preview?due_on=${second}`);
  check('والسياسة الأخرى، إلغاء ما لم يصدر: الصادر يبقى مستحقًا ولا إشعار', cents(saadAfter.outstanding) === saadBill && saadAfter.credit === 0 && next.students === COUNT - 2, `${money(saadBill / 100)} ر.س، والقسط الثاني لـ ${money(next.students)} طالبًا بلا المنسحبين`);

  // ------------------------------------------------------------- 6. الحضور
  console.log('6) حضور شعبة من 40');
  const teacherEmail = `amal.${suffix}@pilot.test`;
  await post(`${CORE}/staff/invitations`, { email: teacherEmail, display_name: { ar: 'أمل الغامدي', en: 'Amal Alghamdi' }, role: 'teacher', kind: 'teacher' }, await tokenOf(admin));
  const teacher = await (await browser.newContext(phone)).newPage();
  watch(teacher);
  await acceptAndSignIn(teacher, teacherEmail, 'demo-teacher-password');
  const [amal] = await wait(async () => { const t = await api('GET', '/academic/teachers'); return t.length > 0 && t; }, 30);
  const sections = (await api('GET', '/attendance/sections')).sections;
  const forty = sections.find((s) => s.code === 'G5-1');
  await api('PUT', `/academic/sections/${forty.section_id}/assignments`, { assignments: [{ teacher_profile_id: amal.profile_id ?? amal.id, is_homeroom: true }] });
  await teacher.goto(`${WEB}/attendance/${forty.section_id}`);
  await teacher.getByRole('group', { name: reem.name, exact: true }).getByRole('button', { name: 'غائبة' }).click();
  await shot(teacher, '11-sheet-ar', false);
  const pressed = Date.now();
  await teacher.getByRole('button', { name: 'حفظ الحضور' }).click();
  await teacher.getByText(/أُرسل إشعار الغياب/).waitFor();
  const saved = Date.now() - pressed;
  const notice = await wait(async () => (await messagesTo(reem.phone)).find((m) => m.template === 'attendance.absent'), 20, 0.1);
  check('شعبة من 40 حُفظت في أقل من ثانيتين، من الضغط إلى التأكيد', forty.students === 40 && saved < 2000, `${saved} م.ث`);
  check('وإشعار الغياب وصل ولي الأمر فورًا', !!notice, `${seconds(pressed).toFixed(1)} ث من ضغط الحفظ`);
  // بقية الشعب: غائب من كل عشرين، ومتأخر من كل ثلاثين
  const marks = { entries: forty.students, absent: 1, late: 0 };
  const rest = sections.filter((s) => s !== forty);
  await Promise.all(Array.from({ length: 8 }, async () => {
    for (let s; (s = rest.shift()); ) {
      const path = `/attendance/sections/${s.section_id}/days/${today}`;
      const open = await api('GET', path);
      await api('PUT', path, { version: open.version, marks: open.students.map((x, i) => {
        const status = i % 20 === 7 ? 'absent' : i % 30 === 11 ? 'late' : 'present';
        marks.entries++;
        if (status in marks) marks[status]++;
        return { student_id: x.student_id, status, minutes_late: status === 'late' ? 10 : null };
      }) });
    }
  }));

  // ------------------------------------------------------------- 7. التقارير
  console.log('7) التقارير وExcel، بأرقام مستقلة');
  watch(admin);
  const paidInstallment = ledger.reduce((s, p) => s + p.amount, 0) - cents(oldest[2]);
  const students = await api('GET', '/reports/students');
  check('أعداد الطلاب', students.totals.enrolled === COUNT - 2 && students.totals.withdrawn === 2, `${money(students.totals.enrolled)} مسجلًا، ومنسحبان`);
  const attendance = await api('GET', '/reports/attendance');
  check('الحضور', attendance.totals.entries === marks.entries && attendance.totals.absent === marks.absent && attendance.totals.late === marks.late, `${money(marks.entries)} خانة: ${marks.absent} غائبًا و${marks.late} متأخرًا`);
  const collection = await api('GET', '/reports/collection');
  const billed = cents(want.total) - credit;
  const collected = paidInstallment - credit; // ما زاد على المستحق بعد الإشعار صار رصيدًا دائنًا
  check('التحصيل', cents(collection.totals.billed) === billed && cents(collection.totals.collected) === collected && cents(collection.totals.remaining) === billed - collected, `${money(collected / 100)} من ${money(billed / 100)} ر.س`);
  // ما صدر متأخرًا يُستحق يوم إصداره، فلا متأخر قبل الغد. الموعد لا يُعدَّل من النظام، فيُقدَّم في القاعدة عشرة أيام
  psql(`SET session_replication_role = replica; UPDATE fees.invoice SET due_on = due_on - 10 WHERE tenant_id = '${school.tenant_id}'`);
  const arrears = await api('GET', '/reports/arrears');
  check('المتأخرات: ما بقي من القسط والأرصدة الافتتاحية', cents(arrears.overdue) === billed - collected + opening - cents(oldest[2]), `${money(arrears.overdue)} ر.س على ${money(arrears.guardians)} ولي أمر`);
  const sheets = await Promise.all(['students', 'attendance', 'collection', 'arrears'].map(async (r) => readSheet(await api('GET', `/reports/${r}/excel?locale=ar`, undefined, true))));
  const has = (sheet, value) => sheet.some((row) => row.some((c) => c !== '' && Number(c) === value));
  check('وأربعتها في Excel بالأرقام نفسها', has(sheets[0], students.totals.enrolled) && has(sheets[1], attendance.totals.absent) && has(sheets[2], collection.totals.collected) && has(sheets[3], arrears.rows[0].overdue));
  // المقارنة الأسبوعية في التشغيل الموازي كما في الدليل: ملف المتأخرات أمام «النظام القديم» (هنا حساب هذا العرض).
  // المفتاح رقم الطالب، وقالب الأرصدة يصله برقم هويته، والهوية في النظامين
  const [numberColumn, idColumn] = ['رقم الطالب', 'رقم الهوية'].map((h) => template[0].findIndex((c) => c.startsWith(h)));
  const mobileOfId = new Map(rows.map((r) => [r[COLUMN.id], r[COLUMN.phone]]));
  const mobileOf = new Map(template.slice(1).map((r) => [r[numberColumn], mobileOfId.get(r[idColumn])]));
  const old = new Map([...want.byPhone].map(([mobile, total]) => [mobile, cents(total)]));
  const owe = (mobile, amount) => old.set(mobile, old.get(mobile) + amount);
  const mobileOfInvoice = async (id) => mobileOf.get((await api('GET', `/fees/invoices/${id}`)).students[0].number);
  owing.forEach((r) => owe(mobileOf.get(r[numberColumn]), cents(r[balanceColumn])));
  for (const [n, p] of many.entries()) owe(await mobileOfInvoice(settled[n].id), -cents(p.amount));
  owe(await mobileOfInvoice(oldest[1]), -cents(mixed));
  owe(reem.phone, -cents(reemPaid.amount));
  owe(omar.phone, -cents(omarBill.outstanding));
  owe(linked[COLUMN.phone], -linkPaid);
  owe(carried[COLUMN.phone], -75000);
  const head = sheets[3].findIndex((row) => row.includes('أرقام الطلاب'));
  const [numbers, overdue] = ['أرقام الطلاب', 'المتأخر'].map((h) => sheets[3][head].indexOf(h));
  const ours = new Map(sheets[3].slice(head + 1).filter((row) => row[numbers]).map((row) => [mobileOf.get(row[numbers].split('،')[0].trim()), cents(row[overdue])]));
  const apart = [...old].filter(([mobile, amount]) => amount !== (ours.get(mobile) ?? 0));
  check('مقارنة التشغيل الموازي: ملف المتأخرات يطابق حسابًا آخر، ولي أمر ولي أمر', apart.length === 0 && ours.size === arrears.guardians, apart.length ? apart.slice(0, 3).map(([m, a]) => `${m}: ${a} ≠ ${ours.get(m)}`).join('، ') : `${money(old.size)} ولي أمر، بلا فرق`);
  // الملفات الثلاثة كما هي عند المدرسة، لتجربة ملف المقارنة (scripts/parallel-run-workbook.py)
  const idOf = new Map(rows.toReversed().map((r) => [r[COLUMN.phone], r[COLUMN.id]]));
  const files = join(SHOTS, 'parallel');
  mkdirSync(files, { recursive: true });
  writeFileSync(join(files, 'template.xlsx'), templateFile);
  writeFileSync(join(files, 'arrears.xlsx'), await api('GET', '/reports/arrears/excel?locale=ar', undefined, true));
  writeFileSync(join(files, 'old-system.xlsx'), writeSheet([['رقم الهوية', 'المتأخر'], ...[...old].map(([mobile, amount]) => [idOf.get(mobile), String(amount / 100)])]));
  await admin.goto(`${WEB}/reports/collection`);
  await admin.getByTestId('report-billed').waitFor();
  await shot(admin, '12-report-collection-ar');
  await admin.goto(`${WEB}/collect?tab=tills`);
  const answered = admin.waitForResponse((r) => r.request().method() === 'POST' && r.url().endsWith('/fees/reconciliation'), { timeout: 90000 });
  await admin.getByRole('button', { name: 'طابق الآن' }).click();
  await answered;
  await admin.getByTestId('recon-state').filter({ hasText: 'بلا فروق' }).waitFor({ timeout: 90000 });
  await shot(admin, '13-reconciliation-ar', false);
  const clean = (await api('GET', '/fees/reconciliation')).last;
  check('والمطابقة اليومية بعد هذا كله بلا فروق', clean.difference_count === 0, `${money(clean.guardians)} ولي أمر و${money(clean.documents)} مستندًا`);
  await admin.goto(WEB);
  await admin.getByTestId('stat-attendance').filter({ hasText: '%' }).waitFor();
  await admin.getByTestId('stat-collection').waitFor();
  await shot(admin, '14-home-ar');
  await switchLanguage(admin);
  await admin.getByTestId('stat-attendance').filter({ hasText: '%' }).waitFor();
  await shot(admin, '15-home-en');

  // ------------------------------------------------------------- 8. محاكاة الفصل
  console.log('8) محاكاة فصل دراسي كامل');
  const summary = join(ROOT, 'artifacts', 'year', 'summary.json');
  const term = existsSync(summary) ? JSON.parse(readFileSync(summary, 'utf8')) : null;
  check('آخر محاكاة كاملة بلا فرق بين المنتج والحساب المستقل', term?.differences === 0 && term.to >= '2027-01-07', term ? `من ${term.from} إلى ${term.to}: ${money(term.checks)} مقارنة، والفروق ${term.differences}` : 'شغّل tests/year/run.sh أولًا');

  await browser.close();
  console.log(`\nاللقطات في ${SHOTS}\ntenant ${school.tenant_id}`);
  console.log(failed.length ? `\nفشل: ${failed.join('، ')}` : '\nمعيار الخروج محقق.');
  process.exit(failed.length ? 1 : 0);
}

main().catch(async (e) => {
  console.error(e);
  await onFailure?.().catch(() => {});
  process.exit(1);
});
