// عرض الشريحة 1ب، المرحلة 5، على المنظومة المحلية وفي متصفح حقيقي: الرسوم كاملة.
//   1. مدرسة من 3,000 طالب بفواتير قسطها الأول، والبوابة وسداد يُفتحان من الشاشة.
//   2. سداد: رقم من التطبيق، هو نفسه في رابط الرسالة وعند الموظف، يُدفع من «البنك» فيصل السند وحده.
//   3. الاسترداد: جزئي إلى البطاقة، والباقي بتحويل فيكتمل، ونقد من الخزينة. لا أكثر من المتاح، ولا مرتين.
//   4. مستند رفضته الهيئة: السبب، وما أُرسل وما في النظام الآن، وتصحيحه من ملف الطالب، وإعادة إرساله.
//   5. المطابقة مع كشف البوابة: دفعة عندها وليست عندنا تظهر، وتُسجَّل، ثم بلا فروق.
//   6. رفع الرسوم أثناء العام: تنبيه بقرار الوزير، ولا يُحفظ بلا تأكيد.
// اللقطات في artifacts/1b-stage5/. البوابة والبنك والهيئة هنا تجريبية داخل إدارة الطلاب.
//
//   cd apps/web && node e2e/demo-1b-stage5.mjs        (STUDENTS لعدد آخر)
import { randomUUID } from 'node:crypto';
import { writeFileSync } from 'node:fs';
import { chromium } from 'playwright';
import { expected, FEES, GUARDIAN_NAME, NATIONALITY, psql } from './school-fees.mjs';
import { acceptAndSignIn, apiSignIn, appBack, appInEnglish, check, COLUMN, CORE, COUNT, failed, goLive, guardianApp, HEADERS, json, messagesTo, nationalId, OPERATOR, post, press, schoolFile, shot, SIS, switchLanguage, tokenOf, useShots, wait, WEB } from './support.mjs';
import { writeSheet } from './xlsx.mjs';

const SHOTS = useShots('1b-stage5');
const DUE = '2026-09-15';
const REFUSED_ID = '1000000008'; // هوية وهمية ترفضها الهيئة التجريبية
const BANK = `${SIS}/dev/moyasar/bank`;
const money = (n) => (Number.isInteger(n) ? n.toLocaleString('en') : n.toLocaleString('en', { minimumFractionDigits: 2, maximumFractionDigits: 2 }));
const round = (n) => Math.round(n * 100) / 100;
const seconds = (since) => ((Date.now() - since) / 1000).toFixed(1);

/** خمس أسر معروفة لكل منها ابن سعودي واحد: من يدفع بسداد، ومن يُرد له، ومن رُفضت فاتورته، ومن يدفع نقدًا، ومن ضاعت دفعته. */
function families(rows) {
  const phones = Map.groupBy(rows, (r) => r[COLUMN.phone]);
  const single = rows.filter((r) => r[NATIONALITY].startsWith('سعودي') && phones.get(r[COLUMN.phone]).length === 1);
  const names = [['ليان', 'Layan', 'منى خالد العمري', 'Alamri'], ['سيف', 'Saif', 'عبدالله سعد القحطاني', 'Alqahtani'], ['جنى', 'Jana', 'خالد ناصر العتيبي', 'Alotaibi'], ['ريان', 'Rayan', 'سلطان حمد الدوسري', 'Aldosari'], ['هيا', 'Haya', 'بندر ماجد الحربي', 'Alharbi']];
  return names.map(([child, latin, guardian, family], i) => {
    const row = single[i * 3];
    row[COLUMN.name] = `${child} ${guardian}`;
    row[COLUMN.name + 1] = `${latin} ${family}`;
    row[GUARDIAN_NAME] = guardian;
    return { row, child: row[COLUMN.name], guardian, phone: row[COLUMN.phone] };
  });
}

let onFailure;
const watch = (page) => (onFailure = () => shot(page, 'failed', false));

async function main() {
  const browser = await chromium.launch({ executablePath: process.env.CHROMIUM_PATH || undefined });
  const desktop = { viewport: { width: 1440, height: 900 }, deviceScaleFactor: 2, locale: 'ar-SA', timezoneId: 'Asia/Riyadh', acceptDownloads: true };
  const phone = { viewport: { width: 390, height: 844 }, deviceScaleFactor: 3, isMobile: true, hasTouch: true, locale: 'ar-SA', timezoneId: 'Asia/Riyadh' };
  const suffix = randomUUID().slice(0, 8);

  // ------------------------------------------------------------- 1. المدرسة وفواتيرها
  console.log(`1) مدرسة من ${COUNT} طالب، والبوابة وسداد من الشاشة`);
  const op = await apiSignIn(OPERATOR.login, OPERATOR.password, 'ops-console');
  const school = await post(`${CORE}/ops/schools`, {
    name: { ar: 'مدارس النخبة الأهلية', en: 'Al-Nukhba Schools' }, short_code: `fees-${suffix}`,
    campuses: [{ code: 'girls', name: { ar: 'فرع البنات', en: 'Girls campus' } }, { code: 'boys', name: { ar: 'فرع البنين', en: 'Boys campus' } }],
  }, op);
  const tenant = school.tenant_id;
  const campus = Object.fromEntries(school.campuses.map((c) => [c.code, c.id]));
  await post(`${CORE}/ops/schools/${tenant}/trial`, { plan: 'sis-complete', committed_quantity: COUNT }, op);
  await goLive(tenant, op, COUNT);
  const email = `fees.${suffix}@pilot.test`;
  await post(`${CORE}/ops/schools/${tenant}/admins`, { email, display_name: { ar: 'خالد الزهراني', en: 'Khalid Alzahrani' } }, op);
  const admin = await (await browser.newContext(desktop)).newPage();
  admin.setDefaultTimeout(20_000);
  const atAdmin = () => watch(admin);
  atAdmin();
  await acceptAndSignIn(admin, email, 'demo-admin-password');
  const api = async (method, path, body, tolerate) => {
    const response = await fetch(`${SIS}${path}`, { method, headers: { Authorization: `Bearer ${await tokenOf(admin)}`, ...(body ? { 'Content-Type': 'application/json' } : {}) }, body: body && JSON.stringify(body) });
    if (!response.ok && !tolerate) throw new Error(`${method} ${path}: ${response.status} ${await response.text()}`);
    return tolerate ? { status: response.status, body: await response.json() } : response.json();
  };
  const structure = await api('POST', '/academic/structure/template', { stages: null });
  const grades = structure.stages.flatMap((s) => s.grades);
  const year = await api('POST', '/academic/years', { code: '2026-2027', starts_on: '2026-08-23', ends_on: '2027-06-24' });
  await api('POST', `/academic/years/${year.id}/status`, { status: 'open' });
  await Promise.all(grades.map(async (g) => {
    for (let n = 1; n <= 8; n++) await api('POST', '/academic/sections', { grade_id: g.id, code: `${g.code}-${n}`, capacity: 32, gender: n % 2 ? 'girls' : 'boys', campus_unit_id: n % 2 ? campus.girls : campus.boys });
  }));
  const rows = schoolFile(grades);
  const [sadad, card, rejected, cash, lost] = families(rows);
  rejected.row[COLUMN.id] = REFUSED_ID;
  await admin.goto(`${WEB}/students/import`);
  await admin.locator('input[type=file]').first().setInputFiles({ name: 'طلاب.xlsx', mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', buffer: writeSheet([HEADERS, ...rows]) });
  await admin.getByRole('button', { name: /استيراد الطلاب/ }).click({ timeout: 60_000 });
  await admin.getByText('استُورد الطلاب').first().waitFor({ timeout: 180_000 });
  const setup = await api('GET', `/fees/years/${year.id}/setup`);
  const codes = setup.items.map((i) => i.code);
  await api('PUT', `/fees/years/${year.id}/setup`, {
    ...setup, approve: true,
    grades: structure.stages.flatMap((s, i) => s.grades.map((g) => ({ grade_id: g.id, amounts: codes.slice(0, 4).map((item_code, j) => ({ item_code, amount: FEES[i][j] })) }))),
  });
  await api('PUT', '/einvoice/seller', { registration_name: 'شركة النخبة للتعليم الأهلي', vat_number: '399999999900003', commercial_registration: '1010010000', street: 'طريق الملك فهد', building_number: '2322', district: 'الملقا', city: 'الرياض', postal_zone: '13521' });

  const key = `sk_test_${randomUUID().replaceAll('-', '')}`;
  await admin.goto(`${WEB}/fees?tab=gateway`);
  await admin.getByRole('textbox', { name: 'المفتاح السري' }).fill(key);
  await admin.getByRole('button', { name: 'ربط الحساب' }).click();
  await admin.getByText(/تصلنا إشعارات الدفع/).waitFor();
  await admin.getByRole('switch', { name: /إصدار أرقام سداد/ }).click({ force: true });
  await wait(async () => (await api('GET', '/fees/gateway')).sadad_enabled, 10);
  await shot(admin, '01-gateway-sadad-ar', false);
  const preview = await api('GET', `/fees/years/${year.id}/issuing/preview?due_on=${DUE}`);
  await api('POST', `/fees/years/${year.id}/issuing`, { due_on: DUE, invoices: preview.invoices, total: preview.total });
  const sum = expected(rows, grades, (r) => structure.stages.findIndex((s) => s.grades.some((g) => g.name.ar === r[COLUMN.grade])));
  check('صدر القسط الأول كما في الحساب المستقل', preview.invoices === sum.invoices && preview.total === sum.total, `${money(preview.invoices)} فاتورة بإجمالي ${money(preview.total)} ر.س`);
  await wait(async () => psql(`SELECT count(*) FROM fees.guardian_message WHERE tenant_id = '${tenant}' AND status = 'waiting'`) === '0', 240);
  const accountOf = async (f) => (f.id ??= (await api('GET', `/fees/accounts?q=${encodeURIComponent(f.guardian)}`))[0].guardian_id) && api('GET', `/fees/accounts/${f.id}`);
  const linkOf = async (f) => (await messagesTo(f.phone)).find((m) => m.parameters?.link).parameters.link;

  // ------------------------------------------------------------- 2. سداد
  console.log('2) سداد');
  const [bill] = (await accountOf(sadad)).invoices;
  const app = await guardianApp(browser, phone, sadad.phone, watch);
  await press(app.getByRole('button', { name: 'عرض الفاتورة والدفع' }));
  await press(app.getByRole('button', { name: 'ادفع بسداد' }));
  await press(app.getByRole('button', { name: 'نسخ الرقم' }));
  const number = psql(`SELECT sadad_number FROM fees.checkout WHERE invoice_id = '${bill.id}' AND kind = 'sadad'`);
  await app.waitForTimeout(5000); // تنبيه النسخ يختفي
  await app.mouse.move(195, 600);
  await app.mouse.wheel(0, 420);
  await shot(app, '02-app-sadad-ar', false);

  const pay = await (await browser.newContext(phone)).newPage();
  watch(pay);
  await pay.goto(await linkOf(sadad));
  await pay.getByRole('radio', { name: 'سداد' }).click();
  const shown = (await pay.getByTestId('sadad-number').textContent()).replace(/\D/g, '');
  await shot(pay, '03-pay-page-sadad-ar', false);
  const asked = await Promise.all([1, 2, 3, 4, 5].map(() => json(`${SIS}/pay/${new URL(pay.url()).pathname.split('/').pop()}/sadad`, { method: 'POST' })));
  check('رقم واحد للفاتورة: في التطبيق ورابط الرسالة، ولو طُلب خمس مرات معًا', shown === number && asked.every((b) => b.number === number && b.amount === bill.outstanding), `${number}: ${money(bill.outstanding)} ر.س`);
  atAdmin();
  await admin.goto(`${WEB}/invoices/${bill.id}`);
  await admin.getByRole('button', { name: 'رقم السداد' }).click();
  await admin.getByTestId('sadad-number').waitFor();
  check('والموظف يقرأ الرقم نفسه لولي الأمر', (await admin.getByTestId('sadad-number').textContent()).replace(/\D/g, '') === number);
  await shot(admin, '04-invoice-sadad-ar', false);

  const bank = await (await browser.newContext(phone)).newPage();
  watch(bank);
  await bank.goto(`${BANK}?number=${number}`);
  await shot(bank, '05-test-bank-ar', false);
  const paidAt = Date.now();
  await bank.getByRole('button', { name: 'سدّد' }).click();
  await bank.getByText('سُددت هذه الفاتورة.').waitFor();
  const settled = await wait(async () => (await accountOf(sadad)).payments[0], 30, 0.2);
  check('دُفع من البنك فصدر سند القبض وحده', settled?.method === 'sadad' && settled.amount === bill.outstanding && (await accountOf(sadad)).outstanding === 0, `${settled?.receipt_number} بعد ${seconds(paidAt)} ث`);
  watch(pay);
  await pay.evaluate(() => document.dispatchEvent(new Event('visibilitychange'))); // عاد من تطبيق البنك
  await pay.getByText(/سُددت الفاتورة/).waitFor();
  await shot(pay, '06-pay-page-done-ar', false);

  // ------------------------------------------------------------- 3. الاسترداد
  console.log('3) الاسترداد');
  watch(pay);
  await pay.goto(await linkOf(card));
  await pay.getByRole('button', { name: /^ادفع/ }).click();
  await pay.getByText('بوابة تجريبية للتطوير').waitFor();
  await pay.locator('button[value=paid], button:not(.no)').first().click();
  await pay.getByText(/سُددت الفاتورة/).waitFor({ timeout: 60_000 });
  const cardAccount = await accountOf(card);
  const paid = cardAccount.payments[0];
  const cardInvoice = await api('GET', `/fees/invoices/${psql(`SELECT id FROM fees.invoice WHERE tenant_id = '${tenant}' AND guardian_profile_id = '${card.id}'`)}`);
  const refund = (payment, body) => api('POST', `/fees/payments/${payment}/refunds`, { request_id: randomUUID(), reason: 'عرض', reference: null, ...body }, true);
  check('المدفوع عن فاتورة لا يُرد قبل إشعارها الدائن', (await refund(paid.id, { amount: 1, way: 'gateway' })).body.code === 'exceeds_credit');
  const tuition = cardInvoice.lines.reduce((a, b) => (a.amount > b.amount ? a : b));
  await api('POST', `/fees/invoices/${cardInvoice.id}/credit-notes`, { request_id: randomUUID(), reason_code: 'correction', note: null, release: false, lines: [{ invoice_line_id: tuition.id, amount: 1500 }] });
  atAdmin();
  await admin.goto(`${WEB}/collect?guardian=${card.id}`);
  await admin.getByRole('link', { name: 'رد مبلغ' }).click();
  await admin.getByRole('heading', { name: /^رد مبلغ إلى/ }).waitFor(); // في صفحة التحصيل خانة بالاسم نفسه، وتبقى لحظة بعد الضغط
  await admin.getByLabel('المبلغ (ر.س)').fill('1150');
  await admin.getByLabel('السبب').fill('خصم مُنح بعد السداد');
  await shot(admin, '07-refund-ar', false);
  const sentRefund = Date.now();
  await admin.getByRole('button', { name: /^رد .?1,150/ }).click();
  await admin.getByTestId('refund-result').waitFor();
  const [partial] = (await api('GET', `/fees/refunds?guardian_id=${card.id}`)).items;
  check('رد جزئي إلى البطاقة نفسها بسند صرف', partial.status === 'succeeded' && partial.amount === 1150 && partial.way === 'gateway' && (await accountOf(card)).credit === 350, `${partial.number} في ${seconds(sentRefund)} ث، ويبقى رصيد 350 ر.س`);
  await admin.getByLabel('المبلغ (ر.س)').waitFor();
  await shot(admin, '08-refund-done-ar', false);
  check('ولا يُرد أكثر من الباقي، ولا مرة ثانية إلى البطاقة', (await refund(paid.id, { amount: 351, way: 'bank_transfer', reference: 'TR-1' })).body.code === 'exceeds_credit' && (await refund(paid.id, { amount: 350, way: 'gateway' })).body.code === 'refunded_to_card_before');
  const request_id = randomUUID();
  const together = await Promise.all([1, 2, 3, 4, 5].map(() => refund(paid.id, { request_id, amount: 350, way: 'bank_transfer', reference: 'TR-20261224-118' })));
  const vouchers = await api('GET', `/fees/refunds?guardian_id=${card.id}`);
  check('الطلب نفسه خمس مرات معًا: سند واحد', together.every((r) => r.status === 201 && r.body.number === together[0].body.number) && vouchers.total === 2, `الإشعار الدائن 1,500 رُد كاملًا: ${vouchers.items.map((v) => v.number).join(' و')}`);
  const voucher = await fetch(`${SIS}/fees/refunds/${partial.id}/pdf`, { headers: { Authorization: `Bearer ${await tokenOf(admin)}` } });
  writeFileSync(`${SHOTS}/voucher.pdf`, Buffer.from(await voucher.arrayBuffer()));
  const told = await wait(async () => (await messagesTo(card.phone)).filter((m) => (m.template_code ?? m.template) === 'fees.refund').length === 2, 60);
  check('وصلت ولي الأمر رسالة بكل سند', !!told);
  await switchLanguage(admin);
  await admin.goto(`${WEB}/collect?tab=refunds`);
  await admin.getByText(partial.number).waitFor();
  await shot(admin, '09-refunds-en', false);
  await switchLanguage(admin);
  const cardApp = await guardianApp(browser, phone, card.phone, watch);
  await press(cardApp.getByRole('tab', { name: /الفواتير/ }));
  await press(cardApp.getByRole('button', { name: 'الإيصالات' }));
  await cardApp.getByText(/رُد لك منها/).first().waitFor();
  await shot(cardApp, '10-app-refunds-ar', false);

  // نقد من الخزينة: ولي الأمر دفع أكثر مما عليه
  atAdmin();
  await admin.goto(`${WEB}/collect`);
  await admin.getByLabel(/^عهدة الفتح/).fill('500');
  await admin.getByRole('button', { name: 'فتح الخزينة' }).click();
  await admin.getByRole('button', { name: 'إقفال اليومية ومطابقة النقد' }).waitFor();
  const owed = (await accountOf(cash)).outstanding;
  await api('POST', '/fees/payments', { request_id: randomUUID(), guardian_id: cash.id, amount: round(owed + 200), method: 'cash', invoice_id: null, reference: null });
  await admin.goto(`${WEB}/collect/refund/${cash.id}`);
  await admin.getByLabel('السبب').fill('زيادة في الدفع');
  await admin.getByRole('radio', { name: 'نقدًا من الخزينة' }).waitFor();
  await shot(admin, '11-refund-cash-ar', false);
  await admin.getByRole('button', { name: /^رد .?200/ }).click();
  await admin.getByTestId('refund-result').waitFor();
  await admin.goto(`${WEB}/collect`);
  await admin.getByRole('button', { name: 'إقفال اليومية ومطابقة النقد' }).click();
  const till = (await api('GET', '/fees/till')).open;
  check('النقد المتوقع = العهدة + المحصّل − المردود', till.expected_cash === round(500 + owed + 200 - 200), `${money(till.expected_cash)} ر.س`);
  await admin.getByRole('dialog').getByLabel(/^النقد المعدود/).fill(String(till.expected_cash));
  await admin.getByText('مطابق', { exact: true }).waitFor();
  await shot(admin, '12-till-close-ar', false);
  await admin.getByRole('button', { name: 'إقفال الخزينة' }).click();
  await admin.getByText('خزينتك مغلقة').waitFor();

  // ------------------------------------------------------------- 4. مستند رفضته الهيئة
  console.log('4) مستند رفضته الهيئة');
  const upload = () => psql(`SELECT count(*) FROM einvoice.zatca_document WHERE tenant_id = '${tenant}' AND status = 'pending'`) === '0';
  await wait(async () => upload(), 240);
  const list = await api('GET', '/fees/invoices?filter=rejected');
  check('فاتورة واحدة مرفوضة من كل الفواتير', list.total === 1, list.items[0]?.number);
  const document = list.items[0].id;
  await admin.goto(`${WEB}/invoices/${document}`);
  await admin.getByRole('link', { name: 'لماذا رُفضت؟' }).click();
  await admin.getByText(/قد تُرفض ثانية/).waitFor();
  await admin.getByRole('link', { name: /^ملف/ }).click();
  await admin.getByRole('button', { name: 'تعديل' }).first().waitFor();
  const student = (await api('GET', `/students?q=${encodeURIComponent(rejected.child)}`)).items[0];
  const file = await api('GET', `/students/${student.id}`);
  const right = nationalId();
  await api('PUT', `/students/${student.id}`, { version: file.version, legal_name: file.legal_name, birth_date: file.birth_date, gender: file.gender, nationality: file.nationality, id_type: file.id_type, id_number: right });
  await admin.goto(`${WEB}/invoices/rejected/${document}`);
  await admin.getByText('تغيّر', { exact: true }).waitFor();
  await shot(admin, '13-rejected-ar');
  await switchLanguage(admin);
  await admin.getByRole('heading', { name: 'An invoice ZATCA rejected' }).waitFor();
  await shot(admin, '14-rejected-en');
  await switchLanguage(admin);
  const resent = Date.now();
  await admin.getByRole('button', { name: 'إعادة الإرسال إلى الهيئة' }).click();
  await admin.getByText(/أُعيد إرسالها/).waitFor();
  const accepted = await wait(async () => { const i = await api('GET', `/fees/invoices/${document}`); return i.reporting.status === 'reported' && i; }, 60);
  check('قُبلت بعد التصحيح بالرقم والمبلغ نفسيهما', accepted?.number === list.items[0].number && accepted.total === list.items[0].total, `بعد ${seconds(resent)} ث، العداد ${money(accepted?.reporting.counter)}`);
  const broken = psql(`SELECT count(*) FROM (SELECT previous_hash, lag(invoice_hash) OVER (ORDER BY icv) AS before, icv, lag(icv) OVER (ORDER BY icv) AS last FROM einvoice.zatca_document WHERE tenant_id = '${tenant}') d WHERE before IS NOT NULL AND (before <> previous_hash OR icv <> last + 1)`);
  check('والمرفوضة باقية في مكانها، والسلسلة كلها متصلة', broken === '0' && psql(`SELECT count(*) FROM einvoice.zatca_document WHERE tenant_id = '${tenant}' AND status = 'rejected' AND superseded_at IS NOT NULL`) === '1');
  await admin.goto(`${WEB}/invoices/${document}`);
  await admin.getByRole('button', { name: 'إصدار إشعار دائن' }).waitFor();
  await shot(admin, '15-reported-ar');

  // ------------------------------------------------------------- 5. المطابقة مع كشف البوابة
  console.log('5) المطابقة مع كشف البوابة');
  const reconcile = async (text) => {
    const started = Date.now();
    const answered = admin.waitForResponse((r) => r.request().method() === 'POST' && r.url().endsWith('/fees/reconciliation'), { timeout: 90_000 });
    await admin.getByRole('button', { name: 'طابق الآن' }).click();
    await answered;
    await admin.getByTestId('recon-state').filter({ hasText: text }).waitFor({ timeout: 90_000 });
    return seconds(started);
  };
  await admin.goto(`${WEB}/collect?tab=tills`);
  let took = await reconcile('بلا فروق');
  const clean = await api('GET', '/fees/reconciliation');
  check('سداد والبطاقة والرد: الكشفان متطابقان بلا فرق', clean.last.difference_count === 0 && clean.days[0].sadad_payments === 1 && clean.days[0].their_payments === 2 && clean.days[0].their_refunded === 1150 && clean.days[0].our_refunded === 1150 && clean.days[0].their_amount === round(bill.outstanding + paid.amount), `${took} ث، وفيها حسابات ${money(clean.last.guardians)} ولي أمر`);
  await shot(admin, '16-reconciliation-ar');

  // دفعة في حساب المدرسة لدى البوابة لا نعرف عنها شيئًا
  const missing = (await accountOf(lost)).outstanding;
  const gateway = (path, body) => json(`${SIS}/dev/moyasar/v1${path}`, { method: 'POST', headers: { Authorization: `Basic ${Buffer.from(`${key}:`).toString('base64')}`, 'Content-Type': 'application/json' }, body: JSON.stringify(body) });
  const strange = await gateway('/payments', { given_id: randomUUID(), amount: Math.round(missing * 100), currency: 'SAR', description: 'من لوحة البوابة', source: { type: 'sadadbill', expired_at: new Date(Date.now() + 5 * 86_400_000).toISOString().slice(0, 10) } });
  watch(bank);
  await bank.goto(`${BANK}?number=${strange.source.sadad_number}`);
  await bank.getByRole('button', { name: 'سدّد' }).click();
  await bank.getByText('سُددت هذه الفاتورة.').waitFor();
  atAdmin();
  took = await reconcile(/فروق: \S*1/);
  const [difference] = (await api('GET', '/fees/reconciliation')).last.differences;
  check('دفعة عند البوابة وليست عندنا ظهرت', difference.kind === 'gateway_payment_unrecorded' && difference.expected === missing, `${money(missing)} ر.س`);
  await shot(admin, '17-difference-ar', false);
  await admin.getByRole('button', { name: /^سجّلها/ }).click();
  const dialog = admin.getByRole('dialog');
  await dialog.getByLabel('بحث عن ولي أمر أو طالب').fill(lost.guardian);
  await dialog.getByRole('option', { name: new RegExp(lost.guardian) }).click();
  await dialog.getByText(/^تُسجَّل/).waitFor();
  await shot(admin, '18-record-ar', false);
  await dialog.getByRole('button', { name: 'سجّلها' }).click();
  await admin.getByText('سُجّلت، وأُعيدت المطابقة.').waitFor({ timeout: 90_000 });
  await admin.getByTestId('recon-state').filter({ hasText: 'بلا فروق' }).waitFor();
  const found = await accountOf(lost);
  check('سُجّلت بسند لصاحبها، والمطابقة بلا فروق', found.outstanding === 0 && found.payments.length === 1 && found.payments[0].method === 'sadad' && (await api('GET', '/fees/reconciliation')).last.difference_count === 0, found.payments[0]?.receipt_number);
  await switchLanguage(admin);
  await admin.getByText('No differences').first().waitFor();
  await shot(admin, '19-reconciliation-en');
  await switchLanguage(admin);
  await admin.goto(`${WEB}/reports/cash`);
  await admin.getByTestId('report-cash-refunded').waitFor();
  const day = await api('GET', `/reports/cash?date=${new Intl.DateTimeFormat('en-CA', { timeZone: 'Asia/Riyadh' }).format(new Date())}`);
  check('تقرير اليوم فيه ما رُد', day.refunded === 1700 && day.refunds.length === 3, `${money(day.refunded)} ر.س في 3 سندات`);
  await shot(admin, '20-cash-report-ar');

  // ------------------------------------------------------------- 6. رفع الرسوم أثناء العام
  console.log('6) رفع الرسوم أثناء العام');
  await admin.goto(`${WEB}/fees`);
  const amount = admin.getByLabel(/ · .* · الرسوم الدراسية$| · .* · الدراسية$/).first();
  await amount.fill('12500');
  await admin.getByRole('button', { name: 'حفظ التعديلات' }).click();
  await admin.getByRole('dialog').getByText(/7\/11\/1446/).waitFor();
  await shot(admin, '21-raise-ar', false);
  await admin.getByRole('dialog').getByRole('button', { name: 'إلغاء' }).click();
  const kept = await api('GET', `/fees/years/${year.id}/setup`);
  check('لم يُحفظ الرفع بلا تأكيد', kept.grades[0].amounts[0].amount === 12000);

  // تطبيق ولي الأمر بالإنجليزية: رقم سداد لمن لم يدفع
  const other = (await api('GET', '/fees/invoices?filter=outstanding&page_size=1')).items[0];
  const otherPhone = rows.find((r) => r[GUARDIAN_NAME] === other.guardian.ar)?.[COLUMN.phone];
  if (otherPhone) {
    const en = await guardianApp(browser, phone, otherPhone, watch);
    await appInEnglish(en);
    await press(en.getByRole('button', { name: 'View and pay' }));
    await press(en.getByRole('button', { name: 'Pay with SADAD' }));
    await en.getByRole('button', { name: 'Copy the number' }).waitFor();
    await en.mouse.move(195, 600);
    await en.mouse.wheel(0, 420);
    await shot(en, '22-app-sadad-en', false);
    await appBack(en);
  }

  atAdmin();
  for (const [label, path] of [['المتاح للرد', `/fees/accounts/${card.id}/refundable`], ['المبالغ المردودة', '/fees/refunds'], ['المطابقة', '/fees/reconciliation']]) {
    const times = [];
    for (let i = 0; i < 20; i++) {
      const s = performance.now();
      await api('GET', path);
      times.push(performance.now() - s);
    }
    times.sort((a, b) => a - b);
    check(`${label}: p95 تحت 300 م.ث`, times[18] < 300, `${times[18].toFixed(0)} م.ث`);
  }

  await browser.close();
  console.log(`\nاللقطات في ${SHOTS}\ntenant ${tenant}`);
  console.log(failed.length ? `\nفشل: ${failed.join('، ')}` : '\nالعرض اكتمل.');
  process.exit(failed.length ? 1 : 0);
}

main().catch(async (e) => {
  console.error(e);
  await onFailure?.().catch(() => {});
  process.exit(1);
});
