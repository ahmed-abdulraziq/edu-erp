// عرض الشريحة 1أ، المرحلة 3، على المنظومة المحلية وفي متصفح حقيقي: رسوم مدرسة من 3,000 طالب وفواتيرها.
//   1. مدرسة الاستيراد من عرض المرحلة 2 بعامها 2026-2027، وفيها أسرة بثلاث بنات في ثلاثة صفوف.
//   2. إعداد رسوم العام من الشاشة: مبالغ كل مرحلة، وبيانات البائع، ثم الاعتماد.
//   3. أرصدة افتتاحية من قالب Excel.
//   4. إصدار القسط الأول للمدرسة كلها، ومطابقة إجماليه بحساب مستقل هنا، ثم إعادة التشغيل: لا فاتورة ثانية.
//   5. فاتورة الأسرة بخصم الإخوة، وملف PDF، وإشعار دائن عليها، وقراءة المستندين بأداة الهيئة الرسمية.
//   6. ولي الأمر يرى المستحق والفاتورة في التطبيق ويفتح PDF.
//   7. الإصدار الآلي للقسط الثاني حين تدخل مدته.
// اللقطات في artifacts/1a-stage3/. يحتاج إدارة الطلاب بدورة قصيرة: Fees__JobsInterval=00:00:10
//
//   cd apps/web && node e2e/demo-1a-stage3.mjs        (STUDENTS لعدد آخر، وSKIP_SDK=1 بلا أداة الهيئة)
import { execFileSync } from 'node:child_process';
import { randomUUID } from 'node:crypto';
import { copyFileSync, mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { chromium } from 'playwright';
import { acceptAndSignIn, apiSignIn, check, COLUMN, CORE, COUNT, failed, HEADERS, json, OPERATOR, pick, post, schoolFile, shot, SIS, tokenOf, useShots, wait, WEB } from './support.mjs';
import { readSheet, writeSheet } from './xlsx.mjs';

const GUARDIAN = process.env.GUARDIAN_URL ?? 'http://localhost:8083';
const ROOT = join(import.meta.dirname, '..', '..', '..');
const SHOTS = useShots('1a-stage3');
const GUARDIAN_NAME = COLUMN.phone - 2;
const NATIONALITY = COLUMN.id + 1;
const DUE = '2026-09-15';
const money = (n) => (Number.isInteger(n) ? n.toLocaleString('en') : n.toLocaleString('en', { minimumFractionDigits: 2, maximumFractionDigits: 2 }));

// مبالغ كل مرحلة بترتيبها: الدراسية، والكتب، والأنشطة، والزي
const FEES = [[12000, 400, 600, 350], [15000, 500, 800, 400], [18000, 650, 900, 450], [21000, 800, 1000, 450]];

const psql = (sql) => execFileSync('docker', ['exec', 'edu-erp-postgres-1', 'psql', '-U', 'postgres', '-d', 'edu_sis', '-Atc', sql]).toString().trim();

/** ثلاث بنات سعوديات لولي أمر واحد، كل منهن وحدها في الملف قبل ذلك: السابع والرابع والأول (بترتيب الصف). */
function threeSisters(rows, grades) {
  const phones = Map.groupBy(rows, (r) => r[COLUMN.phone]);
  const only = (order) => rows.find((r) => r[NATIONALITY] === 'سعودية' && phones.get(r[COLUMN.phone]).length === 1 && r[COLUMN.grade] === grades.find((g) => g.order === order).name.ar);
  const names = ['ريم', 'لمى', 'سارة'];
  const sisters = [...grades].sort((a, b) => b.order - a.order).map((g) => g.order).filter((o) => only(o)).filter((_, i) => i % 3 === 2).slice(0, 3).map(only);
  const phone = sisters[0][COLUMN.phone];
  sisters.forEach((r, i) => {
    r[COLUMN.name] = `${names[i]} عبدالله سعد القحطاني`;
    r[COLUMN.name + 1] = `${['Reem', 'Lama', 'Sarah'][i]} Alqahtani`;
    r[GUARDIAN_NAME] = 'عبدالله سعد القحطاني';
    r[COLUMN.phone] = phone;
  });
  return { sisters, phone };
}

/** القسط الأول كما تقوله القواعد المعتمدة، محسوبًا بالهللة من الملف نفسه بلا أي كود من الخدمة. */
function expected(rows, grades, stageOf) {
  const order = (r) => grades.find((g) => g.name.ar === r[COLUMN.grade]).order;
  const total = { invoices: 0, subtotal: 0, discount: 0, tax: 0 };
  const byPhone = new Map();
  for (const family of Map.groupBy(rows, (r) => r[COLUMN.phone]).values()) {
    let sum = 0;
    [...family].sort((a, b) => order(b) - order(a)).forEach((r, i) => {
      const [tuition, books, activities, uniform] = FEES[stageOf(r)].map((x) => x * 100);
      const saudi = r[COLUMN.id][0] === '1';
      const lines = [[tuition * 0.4, i === 0 ? 0 : i === 1 ? 10 : 15, saudi ? 0 : 15], [books, 0, 15], [activities * 0.4, 0, 15], [uniform, 0, 15]];
      for (const [amount, percent, rate] of lines) {
        const discount = Math.round((amount * percent) / 100);
        const tax = Math.round(((amount - discount) * rate) / 100);
        total.subtotal += amount;
        total.discount += discount;
        total.tax += tax;
        sum += amount - discount + tax;
      }
    });
    total.invoices++;
    byPhone.set(family[0][COLUMN.phone], sum / 100);
  }
  for (const key of ['subtotal', 'discount', 'tax']) total[key] /= 100;
  return { ...total, total: Math.round((total.subtotal - total.discount + total.tax) * 100) / 100, byPhone };
}

/** المستند كما وُقّع، في مجلد تقرؤه أداة الهيئة: شهادته من داخله، وتجزئة ما قبله من السجل. */
function forOfficialTool(name, xml, icv, tenant) {
  const dir = join(ROOT, 'artifacts', 'einvoice', name);
  rmSync(dir, { recursive: true, force: true });
  mkdirSync(dir, { recursive: true });
  writeFileSync(join(dir, `${name}.xml`), xml);
  writeFileSync(join(dir, 'test-certificate.pem'), `-----BEGIN CERTIFICATE-----\n${xml.match(/<ds:X509Certificate>([^<]+)</)[1]}\n-----END CERTIFICATE-----\n`);
  writeFileSync(join(dir, 'pih.txt'), psql(`SELECT invoice_hash FROM einvoice.zatca_document WHERE tenant_id = '${tenant}' AND icv = ${icv - 1}`));
  return dir;
}

/** اللغة تُحفظ في حساب المستخدم: ننتظر حفظها، وإلا فتحت الصفحة التالية بالسابقة. */
async function switchLanguage(page) {
  const saved = page.waitForResponse((r) => r.url().endsWith('/auth/me/locale'));
  await page.getByTestId('language-switch').filter({ visible: true }).click();
  await saved;
}

let onFailure;

async function main() {
  const browser = await chromium.launch({ executablePath: process.env.CHROMIUM_PATH || undefined });
  const desktop = { viewport: { width: 1440, height: 900 }, deviceScaleFactor: 2, locale: 'ar-SA', timezoneId: 'Asia/Riyadh', acceptDownloads: true };
  const suffix = randomUUID().slice(0, 8);

  // ------------------------------------------------------------- 1. المدرسة
  console.log(`1) مدرسة الاستيراد: ${COUNT} طالب في 2026-2027`);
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
  onFailure = () => shot(admin, 'failed', false);
  await acceptAndSignIn(admin, adminEmail, 'demo-admin-password');
  const request = async (method, path, body) => fetch(`${SIS}${path}`, { method, headers: { Authorization: `Bearer ${await tokenOf(admin)}`, ...(body ? { 'Content-Type': 'application/json' } : {}) }, body: body && JSON.stringify(body) });
  const api = async (method, path, body) => {
    const response = await request(method, path, body);
    if (!response.ok) throw new Error(`${method} ${path}: ${response.status} ${await response.text()}`);
    return response.json();
  };
  const structure = await api('POST', '/academic/structure/template', { stages: null });
  const grades = structure.stages.flatMap((s) => s.grades);
  const stageOf = (row) => structure.stages.findIndex((s) => s.grades.some((g) => g.name.ar === row[COLUMN.grade]));
  const year = await api('POST', '/academic/years', { code: '2026-2027', starts_on: '2026-08-23', ends_on: '2027-06-24' });
  await api('POST', `/academic/years/${year.id}/status`, { status: 'open' });
  await Promise.all(grades.map(async (g) => {
    for (let n = 1; n <= 8; n++) await api('POST', '/academic/sections', { grade_id: g.id, code: `${g.code}-${n}`, capacity: 32, gender: n % 2 ? 'girls' : 'boys', campus_unit_id: n % 2 ? campus.girls : campus.boys });
  }));
  const rows = schoolFile(grades);
  const { sisters, phone } = threeSisters(rows, grades);
  await admin.goto(`${WEB}/students/import`);
  const xlsxFile = (buffer, name) => ({ name, mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', buffer });
  await admin.locator('input[type=file]').first().setInputFiles(xlsxFile(writeSheet([HEADERS, ...rows]), 'طلاب-النخبة-2026.xlsx'));
  await admin.getByRole('button', { name: /استيراد الطلاب/ }).click({ timeout: 60000 });
  await admin.getByText('استُورد الطلاب').first().waitFor({ timeout: 180000 });
  check(`${COUNT} طالب في المدرسة`, (await api('GET', '/students?page_size=1')).total === COUNT);

  // ------------------------------------------------------------- 2. إعداد الرسوم
  console.log('2) إعداد رسوم العام من الشاشة');
  await admin.goto(`${WEB}/fees`);
  await admin.getByText('قالب لم يُحفظ').waitFor();
  for (const [i, stage] of structure.stages.entries()) {
    const first = stage.grades[0].name.ar;
    for (const [j, item] of ['الرسوم الدراسية', 'الكتب', 'الأنشطة', 'الزي المدرسي'].entries()) await admin.getByLabel(`${first} · ${stage.name.ar} · ${item}`, { exact: true }).fill(String(FEES[i][j]));
    await admin.getByRole('button', { name: `نسخ مبالغ ${first} إلى المرحلة كلها` }).click();
  }
  await admin.getByRole('button', { name: 'حفظ واعتماد' }).click();
  await admin.getByText(/حُفظ واعتُمد/).waitFor();
  await shot(admin, '01-fee-setup-ar');
  await switchLanguage(admin);
  await admin.getByRole('heading', { name: /Fee setup/ }).waitFor();
  await shot(admin, '02-fee-setup-en');
  await switchLanguage(admin);
  const setup = await api('GET', `/fees/years/${year.id}/setup`);
  check('رسوم الصفوف الثلاثة عشر معتمدة، بأربعة بنود وثلاث خطط', setup.status === 'approved' && setup.grades.every((g) => g.amounts.length === 4) && setup.plans.length === 3);

  await admin.goto(`${WEB}/invoices`);
  const previewStarted = Date.now();
  await admin.getByText('بيانات البائع ناقصة').waitFor({ timeout: 120000 });
  console.log(`    المعاينة في ${((Date.now() - previewStarted) / 1000).toFixed(1)} ث`);
  check('بلا بيانات البائع: زر الإصدار معطّل والسبب ظاهر', await admin.getByRole('button', { name: /إصدار الفواتير الآن/ }).isDisabled());
  await admin.goto(`${WEB}/fees`);
  await admin.getByRole('tab', { name: 'الفوترة الإلكترونية' }).click();
  for (const [label, value] of Object.entries({
    'الاسم النظامي': 'شركة النخبة للتعليم الأهلي', 'الرقم الضريبي': '399999999900003', 'السجل التجاري': '1010010000', 'الشارع': 'طريق الملك فهد', 'رقم المبنى': '2322', 'الحي': 'الملقا', 'المدينة': 'الرياض', 'الرمز البريدي': '13521',
  })) await admin.getByLabel(new RegExp(`^${label}`)).first().fill(value);
  await admin.getByRole('button', { name: 'حفظ', exact: true }).click();
  await admin.getByText('جاهز للإصدار').waitFor();
  await shot(admin, '03-einvoice-settings-ar');

  // ------------------------------------------------------------- 3. الأرصدة الافتتاحية
  console.log('3) أرصدة افتتاحية من القالب');
  await admin.goto(`${WEB}/students/import/balances`);
  const download = admin.waitForEvent('download');
  await admin.getByRole('button', { name: 'تنزيل القالب' }).click();
  const template = readSheet(readFileSync(await (await download).path()));
  const balanceColumn = template[0].findIndex((h) => /الرصيد/.test(h));
  const sisterNames = new Set(sisters.map((r) => r[COLUMN.name]));
  const owing = template.slice(1).filter((r) => !r.some((v) => sisterNames.has(v))).filter((_, i) => i % 70 === 0).slice(0, 40);
  owing.forEach((r, i) => { r[balanceColumn] = String(1000 + i * 125.5); });
  const owed = owing.reduce((sum, r) => sum + Number(r[balanceColumn]), 0);
  await admin.locator('input[type=file]').first().setInputFiles(xlsxFile(writeSheet(template), 'الأرصدة.xlsx'));
  await admin.getByText('مراجعة', { exact: true }).waitFor();
  await shot(admin, '04-opening-balances-ar', false);
  await admin.getByRole('button', { name: /إصدار الفواتير الافتتاحية/ }).click();
  await admin.getByText(/صدرت الفواتير الافتتاحية/).waitFor();
  const opening = (await api('GET', `/fees/years/${year.id}/issuing`)).runs.find((r) => r.kind === 'opening_balance');
  check('الأرصدة صارت فواتير افتتاحية، بلا إبلاغ للهيئة', opening?.total === owed && opening.reported === 0, `${opening?.invoice_count} فاتورة بإجمالي ${money(owed)} ر.س`);

  // ------------------------------------------------------------- 4. القسط الأول
  console.log('4) إصدار القسط الأول للمدرسة كلها');
  const want = expected(rows, grades, stageOf);
  await admin.goto(`${WEB}/invoices`);
  await admin.getByRole('combobox', { name: 'القسط', exact: true }).click();
  await admin.getByRole('option', { name: /القسط 1 ·/ }).click();
  await admin.getByText('معاينة إصدار القسط 1').waitFor();
  const issueButton = admin.getByRole('button', { name: /إصدار الفواتير الآن/ });
  await issueButton.waitFor({ timeout: 60000 });
  const preview = await api('GET', `/fees/years/${year.id}/issuing/preview?due_on=${DUE}`);
  const same = ['invoices', 'subtotal', 'discount', 'tax', 'total'].every((k) => preview[k] === want[k]);
  check('المعاينة تطابق حسابًا مستقلًا من ملف المدرسة، بالهللة', same && preview.blocked_count === 0, `${money(preview.invoices)} فاتورة: ${money(preview.subtotal)} − ${money(preview.discount)} + ضريبة ${money(preview.tax)} = ${money(preview.total)} ر.س`);
  if (!same) console.log(preview.invoices, want);
  await shot(admin, '05-issue-preview-ar', false);
  await issueButton.click();
  const confirm = admin.getByRole('dialog');
  await confirm.getByRole('button', { name: 'نعم، أصدِرها' }).waitFor();
  await shot(admin, '06-issue-confirm-ar', false);
  const started = Date.now();
  await confirm.getByRole('button', { name: 'نعم، أصدِرها' }).click();
  await admin.getByText(/صدرت الفواتير: /).waitFor({ timeout: 300000 });
  const seconds = (Date.now() - started) / 1000;
  check('صدر القسط لكل الطلاب في أقل من 5 دقائق', seconds < 300, `${COUNT} طالب في ${seconds.toFixed(1)} ث`);
  await shot(admin, '07-issued-ar');
  const listed = () => api('GET', `/fees/invoices?year_id=${year.id}`);
  const before = (await listed()).total;
  const again = await api('POST', `/fees/years/${year.id}/issuing`, { due_on: DUE, invoices: preview.invoices, total: preview.total });
  check('إعادة التشغيل لا تصدر فاتورة ثانية', again.invoices === 0 && (await listed()).total === before && before === want.invoices + opening.invoice_count, `الطلب نفسه أصدر ${again.invoices}، والفواتير ${money(before)} كما هي`);

  // ------------------------------------------------------------- 5. فاتورة الأسرة
  console.log('5) فاتورة الأسرة، وإشعار دائن، وأداة الهيئة');
  await admin.goto(`${WEB}/invoices`);
  await admin.getByRole('tab', { name: 'كل الفواتير' }).click();
  await admin.getByPlaceholder(/ابحث برقم الفاتورة/).or(admin.getByLabel(/ابحث برقم الفاتورة/)).first().fill('عبدالله سعد القحطاني');
  const link = admin.getByRole('link', { name: /^FEE-/ });
  await wait(async () => (await link.count()) === 1, 15);
  await shot(admin, '08-invoices-list-ar', false);
  await link.click();
  await admin.getByRole('button', { name: 'إصدار إشعار دائن' }).waitFor();
  const invoiceId = admin.url().split('/').at(-1);
  let invoice = await api('GET', `/fees/invoices/${invoiceId}`);
  const tuition = invoice.lines.filter((l) => l.discounts.length > 0 || l.tax_rate === 0);
  check('فاتورة واحدة لثلاث بنات: الكبرى بلا خصم، والثانية 10%، والثالثة 15%', invoice.students.length === 3 && invoice.total === want.byPhone.get(phone) && tuition.map((l) => (l.discount / l.amount) * 100).sort((a, b) => a - b).join() === '0,10,15', `${invoice.number}: ${money(invoice.total)} ر.س`);
  await shot(admin, '09-family-invoice-ar');
  await switchLanguage(admin);
  await admin.getByRole('button', { name: 'Issue credit note' }).waitFor();
  await shot(admin, '10-family-invoice-en');
  await switchLanguage(admin);
  const savePdf = async (button, name) => {
    const file = admin.waitForEvent('download');
    await button.click();
    const path = join(SHOTS, `${name}.pdf`);
    copyFileSync(await (await file).path(), path);
    execFileSync('pdftoppm', ['-r', '110', '-png', '-singlefile', path, join(SHOTS, name)]);
    return readFileSync(path).subarray(0, 5).toString() === '%PDF-';
  };
  const invoicePdf = await savePdf(admin.getByRole('button', { name: 'تنزيل PDF' }).first(), '11-family-invoice-pdf');

  // كتب الصغرى أُعيدت: قيمتها وضريبتها
  const books = invoice.lines.find((l) => l.item.ar === 'الكتب' && l.student_id === invoice.students.at(-1).student_id);
  const child = invoice.students.at(-1).name.ar;
  await admin.getByRole('button', { name: 'إصدار إشعار دائن' }).click();
  const dialog = admin.getByRole('dialog');
  await dialog.getByLabel(`المبلغ المعاد · الكتب · ${child}`).fill(String(books.amount));
  await pick(dialog, 'السبب', 'تصحيح خطأ');
  await dialog.getByLabel(/^بيان/).fill('أُعيدت كتب الطالبة');
  await shot(admin, '12-credit-note-ar', false);
  await dialog.getByRole('button', { name: 'إصدار الإشعار' }).click();
  await admin.getByText(/صدر الإشعار الدائن/).waitFor();
  const original = invoice;
  invoice = await api('GET', `/fees/invoices/${invoiceId}`);
  check('الإشعار أعاد قيمة الكتب وضريبتها، والفاتورة الأصلية كما صدرت', invoice.credited === books.total && invoice.outstanding === Math.round((original.total - books.total) * 100) / 100 && invoice.total === original.total, `${money(original.total)} ← المستحق ${money(invoice.outstanding)} ر.س`);
  await shot(admin, '13-invoice-credited-ar');
  const notePdf = await savePdf(admin.getByRole('button', { name: new RegExp(`تنزيل PDF ${invoice.credit_notes[0].number}`) }), '14-credit-note-pdf');
  check('الفاتورة والإشعار PDF', invoicePdf && notePdf);
  await admin.goto(`${WEB}/invoices`);
  await admin.getByRole('tab', { name: 'الإشعارات الدائنة' }).click();
  await admin.getByText(invoice.credit_notes[0].number).first().waitFor();
  await shot(admin, '15-credit-notes-ar', false);

  if (process.env.SKIP_SDK !== '1') {
    const dirs = [];
    for (const [name, table, id] of [['demo-family-invoice', 'invoice_id', invoiceId], ['demo-credit-note', 'credit_note_id', invoice.credit_notes[0].id]]) {
      const icv = psql(`SELECT icv FROM einvoice.zatca_document WHERE tenant_id = '${school.tenant_id}' AND ${table} = '${id}'`);
      const xml = await (await request('GET', `/einvoice/documents/${id}/xml`)).text();
      dirs.push(forOfficialTool(name, xml, Number(icv), school.tenant_id));
    }
    let output;
    try {
      output = execFileSync('bash', [join(ROOT, 'scripts', 'zatca-validate.sh'), ...dirs], { encoding: 'utf8' });
    } catch (e) {
      output = `FAILED\n${e.stdout}\n${e.stderr}`;
    }
    const passed = (output.match(/validation result : PASSED/g)?.length ?? 0) / 6; // ستة فحوص لكل مستند
    check('أداة الهيئة الرسمية تقبل الفاتورة والإشعار بلا خطأ ولا تحذير', !output.includes('FAILED') && passed === 2, `${passed} من 2`);
    if (passed !== 2) console.log(output);
  }

  // ------------------------------------------------------------- 6. ولي الأمر
  console.log('6) ولي الأمر في التطبيق');
  const mobile = await browser.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 3, isMobile: true, hasTouch: true, locale: 'ar-SA', timezoneId: 'Asia/Riyadh', acceptDownloads: true });
  const guardian = await mobile.newPage();
  await guardian.goto(GUARDIAN);
  await guardian.locator('flt-semantics-placeholder').waitFor({ state: 'attached', timeout: 30000 });
  await guardian.evaluate(() => document.querySelector('flt-semantics-placeholder').click());
  const phoneField = guardian.getByLabel(/رقم الجوال/);
  await phoneField.waitFor({ timeout: 30000 });
  // كما يكتب الناس: الملء المباشر يسبق تجهّز الخانة أحيانًا فيضيع
  await phoneField.click();
  await guardian.waitForTimeout(500);
  await guardian.keyboard.type(phone, { delay: 30 });
  await guardian.getByRole('button', { name: 'إرسال الرمز' }).click();
  await guardian.getByText('أدخل رمز التحقق').waitFor().catch(async (e) => {
    await shot(guardian, 'failed-guardian', false);
    throw e;
  });
  const e164 = `+966${phone.slice(1)}`;
  const code = await wait(async () => (await json(`${CORE}/dev/messages?to=${encodeURIComponent(e164)}`)).find((m) => m.parameters?.code)?.parameters.code, 15);
  await guardian.getByLabel(/^رمز التحقق/).fill(code);
  await guardian.getByRole('button', { name: 'تأكيد والدخول' }).click();
  // يدمج التطبيق نصوص البطاقة في وصف واحد لقارئ الشاشة
  const due = guardian.getByLabel(/المستحق على الأسرة/);
  await due.waitFor({ timeout: 20000 });
  check('المستحق على الأسرة كما في المدرسة، بعد الإشعار', (await due.getAttribute('aria-label')).includes(money(invoice.outstanding)), `${money(invoice.outstanding)} ر.س`);
  await shot(guardian, '16-guardian-home-ar', false);
  await guardian.getByRole('button', { name: 'عرض الفاتورة' }).click();
  await guardian.getByRole('button', { name: 'فتح PDF' }).waitFor();
  await shot(guardian, '17-guardian-invoice-ar', false);
  const popup = mobile.waitForEvent('page');
  const pdf = mobile.waitForEvent('response', (r) => r.url().includes('/documents/'));
  await guardian.getByRole('button', { name: 'فتح PDF' }).click();
  const opened = await pdf;
  await (await popup).close().catch(() => {});
  check('ولي الأمر يفتح PDF من التطبيق برابط مؤقت', opened.ok() && opened.headers()['content-type'] === 'application/pdf');
  await guardian.mouse.move(195, 600);
  await guardian.mouse.wheel(0, 600);
  await guardian.getByLabel('رمز الفاتورة الإلكترونية').waitFor();
  await shot(guardian, '18-guardian-invoice-qr-ar', false);
  await guardian.mouse.click(362, 24); // زر الرجوع: موضعه لقارئ الشاشة مزاح في نسخة المتصفح وحدها
  await guardian.getByRole('tab', { name: /الفواتير/ }).click();
  await guardian.getByRole('button', { name: /فاتورة القسط/ }).waitFor();
  await shot(guardian, '19-guardian-invoices-ar', false);

  // ------------------------------------------------------------- 7. الإصدار الآلي
  console.log('7) القسط الثاني آليًا');
  await admin.goto(`${WEB}/fees`);
  await admin.getByLabel(/^الإصدار قبل الاستحقاق/).fill('30');
  const changed = Date.now();
  await admin.getByRole('button', { name: 'حفظ التعديلات' }).click();
  await admin.getByText(/حُفظ واعتُمد/).waitFor();
  const second = await wait(async () => (await api('GET', `/fees/years/${year.id}/issuing`)).batches.find((b) => b.installment_seq === 2 && b.billed === COUNT), 90);
  const runs = (await api('GET', `/fees/years/${year.id}/issuing`)).runs;
  check('دخل القسط الثاني مدة الإصدار (30 يومًا)، فأصدرته المهمة وحدها', !!second && runs.some((r) => r.trigger === 'scheduled' && r.installment_seq === 2 && r.invoice_count === want.invoices), `${money(want.invoices)} فاتورة خلال ${((Date.now() - changed) / 1000).toFixed(0)} ث من الحفظ`);
  await admin.goto(`${WEB}/invoices`);
  await admin.getByText('إصدارات سابقة').waitFor();
  await shot(admin, '20-runs-ar');
  await switchLanguage(admin);
  await admin.getByRole('heading', { name: 'Invoices and credit notes' }).waitFor();
  await shot(admin, '21-runs-en');
  const status = await api('GET', '/einvoice/status');
  check('الإبلاغ يمضي في طابوره بلا رفض', status.reported_count > 0 && status.rejected_count === 0, `أُبلغ ${money(status.reported_count)}، وفي الانتظار ${money(status.pending_count)}`);

  await browser.close();
  console.log(`\nاللقطات في ${SHOTS}`);
  console.log(`tenant ${school.tenant_id}`);
  console.log(failed.length ? `\nفشل: ${failed.join('، ')}` : '\nالعرض اكتمل.');
  process.exit(failed.length ? 1 : 0);
}

main().catch(async (e) => {
  console.error(e);
  await onFailure?.().catch(() => {});
  process.exit(1);
});
