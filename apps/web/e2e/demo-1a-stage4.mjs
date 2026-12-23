// عرض الشريحة 1أ، المرحلة 4، على المنظومة المحلية وفي متصفح حقيقي: التحصيل في مدرسة من 3,000 طالب.
//   1. المدرسة وفواتير القسط الأول (كما عُرضت في المرحلة 3، وهنا من الواجهة البرمجية).
//   2. موظف التحصيل: يفتح خزينته، ويسجل دفعة نقدية جزئية ودفعة شبكة، و20 دفعة متزامنة، ثم يقفل بمطابقة النقد.
//   3. ولي الأمر: رابط الرسالة ← صفحة الدفع ← البوابة ← الإيصال. وإشعار مكرر يُتجاهل. ثم التطبيق.
//   4. انسحاب بالتناسب: معاينة، وإشعار دائن آلي، ورصيد دائن، وتسجيل رده.
//   5. المطابقة اليومية: بلا فرق، ثم فرق مزروع يُكتشف وينبّه، ثم بلا فرق.
// اللقطات في artifacts/1a-stage4/. البوابة هنا تجريبية داخل إدارة الطلاب، تتكلم واجهة ميسر.
//
//   cd apps/web && node e2e/demo-1a-stage4.mjs        (STUDENTS لعدد آخر)
import { execFileSync } from 'node:child_process';
import { randomUUID } from 'node:crypto';
import { chromium } from 'playwright';
import { acceptAndSignIn, apiSignIn, check, COLUMN, CORE, COUNT, failed, HEADERS, json, OPERATOR, pick, post, schoolFile, shot, SIS, tokenOf, useShots, wait, WEB } from './support.mjs';
import { writeSheet } from './xlsx.mjs';

const GUARDIAN = process.env.GUARDIAN_URL ?? 'http://localhost:8083';
const SHOTS = useShots('1a-stage4');
const GUARDIAN_NAME = COLUMN.phone - 2;
const NATIONALITY = COLUMN.id + 1;
const DUE = '2026-09-15';
const LEFT_ON = '2026-09-10';
const money = (n) => (Number.isInteger(n) ? n.toLocaleString('en') : n.toLocaleString('en', { minimumFractionDigits: 2, maximumFractionDigits: 2 }));
const round = (n) => Math.round(n * 100) / 100;
const FEES = [[12000, 400, 600, 350], [15000, 500, 800, 400], [18000, 650, 900, 450], [21000, 800, 1000, 450]];
const psql = (sql) => execFileSync('docker', ['exec', 'edu-erp-postgres-1', 'psql', '-U', 'postgres', '-d', 'edu_sis', '-Atc', sql]).toString().trim();
const e164 = (phone) => `+966${phone.slice(1)}`;
const messagesTo = (phone) => json(`${CORE}/dev/messages?to=${encodeURIComponent(e164(phone))}`);

/** أسرتان معروفتان: بنتان لولي أمر واحد، وطالب وحيد سينسحب. كلهم سعوديون. */
function families(rows, grades) {
  const phones = Map.groupBy(rows, (r) => r[COLUMN.phone]);
  const only = (order) => rows.find((r) => r[NATIONALITY].startsWith('سعودي') && phones.get(r[COLUMN.phone]).length === 1 && r[COLUMN.grade] === grades.find((g) => g.order === order).name.ar);
  const [a, b, c] = [...grades].map((g) => g.order).filter((o) => only(o)).slice(0, 3).map(only);
  for (const [row, name, latin, father] of [[a, 'سارة', 'Sarah', 'عبدالله سعد القحطاني'], [b, 'لمى', 'Lama', 'عبدالله سعد القحطاني'], [c, 'عمر', 'Omar', 'خالد ناصر العتيبي']]) {
    row[COLUMN.name] = `${name} ${father}`;
    row[COLUMN.name + 1] = `${latin} ${father.endsWith('القحطاني') ? 'Alqahtani' : 'Alotaibi'}`;
    row[GUARDIAN_NAME] = father;
  }
  b[COLUMN.phone] = a[COLUMN.phone];
  return { family: { name: a[GUARDIAN_NAME], phone: a[COLUMN.phone] }, leaver: { name: c[COLUMN.name], guardian: c[GUARDIAN_NAME], phone: c[COLUMN.phone] } };
}

async function switchLanguage(page) {
  const saved = page.waitForResponse((r) => r.url().endsWith('/auth/me/locale'));
  await page.getByTestId('language-switch').filter({ visible: true }).click();
  await saved;
}

let onFailure;

async function semantics(page) {
  await page.locator('flt-semantics-placeholder').waitFor({ state: 'attached', timeout: 30000 });
  await page.evaluate(() => document.querySelector('flt-semantics-placeholder').click());
}

/** ولي الأمر يدخل التطبيق بجواله ورمز الرسالة. */
async function guardianApp(browser, options, phone) {
  const page = await (await browser.newContext(options)).newPage();
  onFailure = () => shot(page, 'failed', false);
  await page.goto(GUARDIAN);
  await semantics(page);
  const field = page.getByLabel(/رقم الجوال/);
  await field.waitFor({ timeout: 30000 });
  await field.click();
  await page.waitForTimeout(500);
  await page.keyboard.type(phone, { delay: 30 });
  await page.getByRole('button', { name: 'إرسال الرمز' }).click();
  await page.getByText('أدخل رمز التحقق').waitFor();
  const code = await wait(async () => (await messagesTo(phone)).find((m) => m.parameters?.code)?.parameters.code, 15);
  await page.getByLabel(/^رمز التحقق/).fill(code);
  await page.getByRole('button', { name: 'تأكيد والدخول' }).click();
  await page.getByRole('tab', { name: /الفواتير/ }).waitFor({ timeout: 20000 });
  return page;
}

async function main() {
  const browser = await chromium.launch({ executablePath: process.env.CHROMIUM_PATH || undefined });
  const desktop = { viewport: { width: 1440, height: 900 }, deviceScaleFactor: 2, locale: 'ar-SA', timezoneId: 'Asia/Riyadh', acceptDownloads: true };
  const phone = { viewport: { width: 390, height: 844 }, deviceScaleFactor: 3, isMobile: true, hasTouch: true, locale: 'ar-SA', timezoneId: 'Asia/Riyadh' };
  const suffix = randomUUID().slice(0, 8);

  // ------------------------------------------------------------- 1. المدرسة وفواتيرها
  console.log(`1) مدرسة من ${COUNT} طالب، وفواتير القسط الأول`);
  const op = await apiSignIn(OPERATOR.login, OPERATOR.password, 'ops-console');
  const school = await post(`${CORE}/ops/schools`, {
    name: { ar: `مدارس النخبة الأهلية ${suffix}`, en: `Al-Nukhba Schools ${suffix}` }, short_code: `nukhba-${suffix}`,
    campuses: [{ code: 'girls', name: { ar: 'فرع البنات', en: 'Girls campus' } }, { code: 'boys', name: { ar: 'فرع البنين', en: 'Boys campus' } }],
  }, op);
  const campus = Object.fromEntries(school.campuses.map((c) => [c.code, c.id]));
  await post(`${CORE}/ops/schools/${school.tenant_id}/trial`, { plan: 'sis-complete', committed_quantity: COUNT }, op);
  const adminEmail = `head.${suffix}@pilot.test`;
  await post(`${CORE}/ops/schools/${school.tenant_id}/admins`, { email: adminEmail, display_name: { ar: 'منى الشهري', en: 'Mona Alshehri' } }, op);
  const admin = await (await browser.newContext(desktop)).newPage();
  onFailure = () => shot(admin, 'failed', false);
  await acceptAndSignIn(admin, adminEmail, 'demo-admin-password');
  const as = (page) => async (method, path, body) => {
    const response = await fetch(`${SIS}${path}`, { method, headers: { Authorization: `Bearer ${await tokenOf(page)}`, ...(body ? { 'Content-Type': 'application/json' } : {}) }, body: body && JSON.stringify(body) });
    if (!response.ok) throw new Error(`${method} ${path}: ${response.status} ${await response.text()}`);
    return response.json();
  };
  const api = as(admin);
  const structure = await api('POST', '/academic/structure/template', { stages: null });
  const grades = structure.stages.flatMap((s) => s.grades);
  const year = await api('POST', '/academic/years', { code: '2026-2027', starts_on: '2026-08-23', ends_on: '2027-06-24' });
  await api('POST', `/academic/years/${year.id}/status`, { status: 'open' });
  await Promise.all(grades.map(async (g) => {
    for (let n = 1; n <= 8; n++) await api('POST', '/academic/sections', { grade_id: g.id, code: `${g.code}-${n}`, capacity: 32, gender: n % 2 ? 'girls' : 'boys', campus_unit_id: n % 2 ? campus.girls : campus.boys });
  }));
  const rows = schoolFile(grades);
  const { family, leaver } = families(rows, grades);
  await admin.goto(`${WEB}/students/import`);
  await admin.locator('input[type=file]').first().setInputFiles({ name: 'طلاب.xlsx', mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', buffer: writeSheet([HEADERS, ...rows]) });
  await admin.getByRole('button', { name: /استيراد الطلاب/ }).click({ timeout: 60000 });
  await admin.getByText('استُورد الطلاب').first().waitFor({ timeout: 180000 });
  const setup = await api('GET', `/fees/years/${year.id}/setup`);
  const codes = setup.items.map((i) => i.code);
  await api('PUT', `/fees/years/${year.id}/setup`, {
    ...setup, approve: true,
    grades: structure.stages.flatMap((s, i) => s.grades.map((g) => ({ grade_id: g.id, amounts: codes.slice(0, 4).map((item_code, j) => ({ item_code, amount: FEES[i][j] })) }))),
  });
  await api('PUT', '/einvoice/seller', { registration_name: 'شركة النخبة للتعليم الأهلي', vat_number: '399999999900003', commercial_registration: '1010010000', street: 'طريق الملك فهد', building_number: '2322', district: 'الملقا', city: 'الرياض', postal_zone: '13521' });

  // ربط البوابة قبل الإصدار، من الشاشة
  await admin.goto(`${WEB}/fees`);
  await admin.getByRole('tab', { name: 'الدفع الإلكتروني' }).click();
  await admin.getByRole('textbox', { name: 'المفتاح السري' }).fill(`sk_test_${randomUUID().replaceAll('-', '')}`);
  await admin.getByRole('button', { name: 'ربط الحساب' }).click();
  await admin.getByText('متصل', { exact: true }).first().waitFor();
  await shot(admin, '01-gateway-ar', false);

  const preview = await api('GET', `/fees/years/${year.id}/issuing/preview?due_on=${DUE}`);
  const issued = Date.now();
  await api('POST', `/fees/years/${year.id}/issuing`, { due_on: DUE, invoices: preview.invoices, total: preview.total });
  check('صدر القسط الأول', true, `${money(preview.invoices)} فاتورة بإجمالي ${money(preview.total)} ر.س`);
  const sent = await wait(async () => psql(`SELECT count(*) FROM fees.guardian_message WHERE tenant_id = '${school.tenant_id}' AND status = 'waiting'`) === '0' && psql(`SELECT count(*) FROM fees.guardian_message WHERE tenant_id = '${school.tenant_id}' AND status = 'sent'`), 240);
  check('وصلت رسالة كل فاتورة برابط دفعها', Number(sent) === preview.invoices, `${money(Number(sent))} رسالة في ${((Date.now() - issued) / 1000).toFixed(0)} ث من الإصدار`);

  // ------------------------------------------------------------- 2. التحصيل
  console.log('2) موظف التحصيل وخزينته');
  const cashierEmail = `cashier.${suffix}@pilot.test`;
  await post(`${CORE}/staff/invitations`, { email: cashierEmail, display_name: { ar: 'فهد الشمري', en: 'Fahad Alshammari' }, role: 'cashier' }, await tokenOf(admin));
  const cashier = await (await browser.newContext(desktop)).newPage();
  onFailure = () => shot(cashier, 'failed', false);
  await acceptAndSignIn(cashier, cashierEmail, 'demo-cashier-password');
  await cashier.getByRole('link', { name: 'التحصيل والخزينة' }).click();
  await cashier.getByLabel(/^عهدة الفتح/).fill('500');
  await cashier.getByRole('button', { name: 'فتح الخزينة' }).click();
  await cashier.getByText(/الخزينة 1 مفتوحة منذ|الخزينة \S*1\S* مفتوحة منذ/).waitFor();
  const find = async (name) => {
    await cashier.getByLabel('بحث عن ولي أمر أو طالب').fill(name);
    await cashier.getByRole('option', { name: new RegExp(name) }).first().click();
    await cashier.getByTestId('due-now').waitFor();
  };
  await find(family.name);
  const guardianId = new URL(cashier.url()).searchParams.get('guardian');
  const opened = await as(cashier)('GET', `/fees/accounts/${guardianId}`);
  const [bill] = opened.invoices;
  check('فاتورة واحدة للبنتين على حساب ولي الأمر', opened.invoices.length === 1 && bill.students === 2, `${bill.number}: ${money(bill.outstanding)} ر.س`);
  await cashier.getByLabel(/^المبلغ/).fill('5000');
  await shot(cashier, '02-collect-ar');
  await cashier.getByRole('button', { name: 'تسجيل الدفعة وإصدار الإيصال' }).click();
  await cashier.getByTestId('receipt-number').waitFor();
  await shot(cashier, '03-collect-receipt-ar');
  const first = (await as(cashier)('GET', `/fees/accounts/${guardianId}`)).payments[0];
  check('دفعة نقدية جزئية بإيصال', first.amount === 5000 && first.method === 'cash' && first.allocations[0].amount === 5000 && /-000001$/.test(first.receipt_number), first.receipt_number);
  await switchLanguage(cashier);
  await cashier.getByRole('heading', { name: 'Collection and till' }).waitFor();
  await cashier.getByRole('button', { name: 'Record payment and issue receipt' }).waitFor();
  await shot(cashier, '04-collect-en');
  await switchLanguage(cashier);
  await cashier.goto(`${WEB}/collect`);

  // أسرة الطالب الذي سينسحب تدفع فاتورتها بالشبكة
  await find(leaver.guardian);
  await cashier.getByRole('button', { name: 'شبكة مدى' }).click();
  await cashier.getByRole('button', { name: 'تسجيل الدفعة وإصدار الإيصال' }).click();
  await cashier.getByTestId('receipt-number').waitFor();

  // 20 دفعة في اللحظة نفسها لعشرين أسرة
  const others = (await api('GET', `/fees/invoices?year_id=${year.id}&page_size=60`)).items.filter((i) => i.outstanding > 0 && i.id !== bill.id).slice(0, 20);
  const details = await Promise.all(others.map((i) => api('GET', `/fees/invoices/${i.id}`)));
  const collect = as(cashier);
  const burst = Date.now();
  const many = await Promise.all(details.map((i, n) => collect('POST', '/fees/payments', { request_id: randomUUID(), guardian_id: i.guardian_id, amount: 1000 + n, method: n % 2 ? 'cash' : 'mada', invoice_id: i.id, reference: null })));
  const numbers = many.map((p) => Number(p.receipt_number.split('-').at(-1))).sort((a, b) => a - b);
  check('20 دفعة متزامنة بأرقام متتالية بلا فجوة', numbers.every((n, i) => n === i + 3), `من ${numbers[0]} إلى ${numbers.at(-1)} في ${((Date.now() - burst) / 1000).toFixed(2)} ث`);

  await cashier.reload();
  await cashier.getByRole('button', { name: 'إقفال اليومية ومطابقة النقد' }).click();
  const till = (await collect('GET', '/fees/till')).open;
  const cash = 5000 + many.filter((p) => p.method === 'cash').reduce((s, p) => s + p.amount, 0);
  check('النقد المتوقع = العهدة + النقد المحصّل', till.expected_cash === 500 + cash, `${money(till.expected_cash)} ر.س`);
  const closing = cashier.getByRole('dialog');
  await closing.getByLabel(/^النقد المعدود/).fill(String(till.expected_cash));
  await closing.getByText('مطابق', { exact: true }).waitFor();
  await shot(cashier, '05-till-close-ar', false);
  await closing.getByRole('button', { name: 'إقفال الخزينة' }).click();
  await cashier.getByText('خزينتك مغلقة').waitFor();
  await cashier.getByRole('tab', { name: 'الخزائن والمطابقة' }).click();
  await cashier.getByText('مطابق', { exact: true }).first().waitFor();
  await shot(cashier, '06-tills-ar', false);
  await cashier.getByRole('tab', { name: 'الإيصالات' }).click();
  await cashier.getByText(first.receipt_number).waitFor();
  await shot(cashier, '07-receipts-ar', false);

  // ------------------------------------------------------------- 3. الدفع الإلكتروني
  console.log('3) ولي الأمر يدفع من رابط الرسالة');
  const app = await guardianApp(browser, phone, family.phone);
  await app.getByRole('button', { name: 'عرض الفاتورة والدفع' }).click();
  await app.getByRole('button', { name: /^ادفع/ }).waitFor();
  await app.mouse.move(195, 600);
  await app.mouse.wheel(0, 260);
  await shot(app, '08-guardian-pay-ar', false);
  const sms = await wait(async () => (await messagesTo(family.phone)).find((m) => m.parameters?.link)?.parameters, 30);
  const pay = await (await browser.newContext(phone)).newPage();
  onFailure = () => shot(pay, 'failed', false);
  await pay.goto(sms.link);
  const button = pay.getByRole('button', { name: /^ادفع/ });
  await button.waitFor();
  const left = round(bill.outstanding - 5000);
  check('صفحة الدفع بلا دخول: المتبقي بعد الدفعة النقدية، وبلا اسم العائلة', (await button.textContent()).includes(money(left)) && !(await pay.locator('main').textContent()).includes('القحطاني'), `${money(left)} ر.س`);
  await shot(pay, '09-pay-page-ar', false);
  await button.click();
  await pay.getByText('بوابة تجريبية للتطوير').waitFor();
  await shot(pay, '10-test-gateway-ar', false);
  const paidAt = Date.now();
  await pay.locator('button[value=paid], button:not(.no)').first().click();
  await pay.getByText(/سُددت الفاتورة/).waitFor({ timeout: 60000 });
  check('عاد من البوابة والدفعة مسجلة بإيصالها', true, `${((Date.now() - paidAt) / 1000).toFixed(1)} ث`);
  await shot(pay, '11-pay-done-ar', false);
  await pay.getByTestId('language-switch').click();
  await pay.getByText('The invoice is paid. Thank you.').waitFor();
  await shot(pay, '12-pay-done-en', false);
  const checkout = psql(`SELECT id FROM fees.checkout WHERE invoice_id = '${bill.id}' AND status = 'paid'`);
  const receipts = () => Number(psql(`SELECT count(*) FROM fees.payment WHERE tenant_id = '${school.tenant_id}'`));
  const before = receipts();
  const repeated = await Promise.all([1, 2, 3].map(() => fetch(`${SIS}/pay/notifications/${checkout}`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: '{"type":"payment_paid"}' })));
  check('إشعار البوابة نفسه ثلاث مرات أخرى: قُبل ولم يُسجَّل شيء', repeated.every((r) => r.ok) && receipts() === before, `الإيصالات ${before} كما هي`);
  const receipt = await wait(async () => (await messagesTo(family.phone)).filter((m) => /receipt/.test(m.template_code ?? m.template ?? '') || m.parameters?.receipt).length >= 2, 45);
  check('إيصال كل دفعة وصل برسالة', !!receipt);

  // ------------------------------------------------------------- 4. الانسحاب بالتناسب
  console.log('4) انسحاب بالتناسب');
  onFailure = () => shot(admin, 'failed', false);
  const student = (await api('GET', `/students?q=${encodeURIComponent(leaver.name)}`)).items[0];
  await admin.goto(`${WEB}/students/${student.id}`);
  await admin.getByRole('link', { name: 'تسجيل انسحاب' }).click();
  await admin.getByLabel('تاريخ الخروج').fill(LEFT_ON);
  await admin.getByRole('radio', { name: /التناسب بالشهر/ }).click();
  await pick(admin, 'السبب', 'انتقال السكن');
  const confirm = admin.getByRole('button', { name: 'تأكيد الانسحاب وإصدار الإشعار' });
  await confirm.waitFor();
  const plan = await api('GET', `/students/${student.id}/leaving-fees?effective_date=${LEFT_ON}&policy=prorate_credit`);
  const [credit] = plan.credits;
  // حساب مستقل: شهر من عشرة على كل بند، والكتب والزي منها
  const stage = structure.stages.findIndex((s) => s.grades.some((g) => g.name.ar === rows.find((r) => r[COLUMN.name] === leaver.name)[COLUMN.grade]));
  const [tuition, books, activities, uniform] = FEES[stage];
  const want = { subtotal: round(tuition * 0.3 + books * 0.9 + activities * 0.3 + uniform * 0.9), tax: round((books * 0.9 + activities * 0.3 + uniform * 0.9) * 0.15) };
  check('شهر من عشرة: الإشعار = المفوتر − المستحق، بحساب مستقل', plan.months === 1 && plan.total_months === 10 && credit.subtotal === want.subtotal && credit.tax === want.tax, `${money(credit.subtotal)} + ضريبة ${money(credit.tax)} = ${money(credit.total)} ر.س`);
  await shot(admin, '13-withdraw-preview-ar');
  await confirm.click();
  await admin.getByText(/وصدر الإشعار الدائن/).waitFor();
  await shot(admin, '14-withdraw-done-ar');
  const leaverGuardian = plan.account.guardian_id;
  const after = await api('GET', `/fees/accounts/${leaverGuardian}`);
  check('المدفوع زائدًا صار رصيدًا دائنًا لولي الأمر', after.credit === credit.total && after.outstanding === 0, `${money(after.credit)} ر.س`);
  await admin.goto(`${WEB}/invoices/${credit.invoice_id}`);
  await admin.getByText('انسحاب بالتناسب').waitFor();
  await shot(admin, '15-invoice-after-ar');
  const guardian = await guardianApp(browser, phone, leaver.phone);
  await guardian.getByLabel(/رصيد دائن لك/).or(guardian.getByText(/رصيد دائن لك/)).first().waitFor({ timeout: 20000 });
  await shot(guardian, '16-guardian-credit-ar', false);
  await guardian.getByRole('tab', { name: /الفواتير/ }).click();
  await guardian.getByRole('button', { name: /فاتورة القسط/ }).click();
  await guardian.getByRole('button', { name: 'فتح PDF' }).waitFor();
  await shot(guardian, '17-guardian-invoice-ar', false);

  onFailure = () => shot(admin, 'failed', false);
  // الرد يدوي خارج النظام، ويُسجل بعد تسليمه
  await admin.goto(`${WEB}/collect?guardian=${leaverGuardian}`);
  await admin.getByRole('button', { name: 'تسجيل رد الرصيد' }).click();
  const refund = admin.getByRole('dialog');
  await refund.getByLabel(/^كيف سُلّم/).fill('تحويل بنكي، سند صرف 118');
  await shot(admin, '18-refund-ar', false);
  await refund.getByRole('button', { name: 'تسجيل رد الرصيد' }).click();
  await wait(async () => (await api('GET', `/fees/accounts/${leaverGuardian}`)).credit === 0, 10);
  check('سُجّل رد الرصيد فلا يُخصم مرة أخرى', (await api('GET', `/fees/accounts/${leaverGuardian}`)).credit === 0);

  // ------------------------------------------------------------- 5. المطابقة اليومية
  console.log('5) المطابقة اليومية');
  await admin.goto(`${WEB}/collect?tab=tills`);
  const reconcile = async (text) => {
    const started = Date.now();
    const answered = admin.waitForResponse((r) => r.request().method() === 'POST' && r.url().endsWith('/fees/reconciliation'), { timeout: 90000 });
    await admin.getByRole('button', { name: 'طابق الآن' }).click();
    await answered; // قبلها تظهر نتيجة المطابقة الآلية السابقة
    await admin.getByTestId('recon-state').filter({ hasText: text }).waitFor({ timeout: 90000 });
    return ((Date.now() - started) / 1000).toFixed(1);
  };
  let took = await reconcile('بلا فروق');
  const clean = (await api('GET', '/fees/reconciliation')).last;
  check('المدرسة كلها أُعيد حسابها من مصدرها بلا فرق', clean.difference_count === 0 && clean.gateway_payments === 1, `${money(clean.guardians)} ولي أمر و${money(clean.documents)} مستندًا في ${took} ث`);
  await shot(admin, '19-reconciliation-clean-ar', false);
  psql(`UPDATE fees.guardian_balance SET billed = billed + 100 WHERE tenant_id = '${school.tenant_id}' AND guardian_profile_id = '${guardianId}'`);
  took = await reconcile(/فروق: \S*1/);
  const found = (await api('GET', '/fees/reconciliation')).last.differences;
  check('فرق مزروع بمئة ريال في رصيد واحد اكتُشف', found.length === 1 && found[0].kind === 'guardian_balance' && round(found[0].actual - found[0].expected) === 100, `${took} ث`);
  await shot(admin, '20-reconciliation-difference-ar', false);
  await admin.goto(WEB);
  await admin.getByText(/المطابقة اليومية وجدت فروقًا/).waitFor();
  await admin.getByText('آخر الدفعات').waitFor();
  await admin.getByTestId('stat-collection').waitFor();
  await shot(admin, '21-home-alert-ar');
  psql(`UPDATE fees.guardian_balance SET billed = billed - 100 WHERE tenant_id = '${school.tenant_id}' AND guardian_profile_id = '${guardianId}'`);
  await admin.goto(`${WEB}/collect?tab=tills`);
  await reconcile('بلا فروق');
  await admin.goto(WEB);
  await switchLanguage(admin);
  await admin.getByText('Latest payments').waitFor();
  await admin.getByTestId('stat-collection').waitFor();
  await shot(admin, '22-home-en');

  for (const [label, path] of [['بحث التحصيل', `/fees/accounts?q=${encodeURIComponent('القحطاني')}`], ['حساب ولي أمر', `/fees/accounts/${guardianId}`], ['الإيصالات', '/fees/payments'], ['أرقام الرئيسية', '/fees/summary']]) {
    const times = [];
    for (let i = 0; i < 10; i++) {
      const s = performance.now();
      await api('GET', path);
      times.push(performance.now() - s);
    }
    const p95 = Math.max(...times);
    check(`${label} تحت 400 م.ث`, p95 < 400, `أبطأ عشر قراءات ${p95.toFixed(0)} م.ث`);
  }

  await browser.close();
  console.log(`\nاللقطات في ${SHOTS}\ntenant ${school.tenant_id}`);
  console.log(failed.length ? `\nفشل: ${failed.join('، ')}` : '\nالعرض اكتمل.');
  process.exit(failed.length ? 1 : 0);
}

main().catch(async (e) => {
  console.error(e);
  await onFailure?.().catch(() => {});
  process.exit(1);
});
