// عرض الشريحة 1ب، المرحلة 7، على المنظومة المحلية وفي متصفح حقيقي: من صفحة التسجيل إلى أول فاتورة مدفوعة، دون لمس لوحتنا.
//   1. التسجيل: المدرسة وسجلها والمسؤول، ورمز البريد، ورمز الجوال، وكلمة المرور، ثم إلى الرئيسية مباشرة.
//   2. دليل البدء يتقدم وحده: الهيكل، والاستيراد (101 طالب يُرفضون، و86 يدخلون)، والرسوم، وبيانات المنشأة، وأول إصدار.
//   3. التجربة تجربة: لا رسالة لولي أمر، والمدير يرى ما يصله هو، والدفع بضغطة، والوثيقة لا يُعتد بها.
//   4. الاشتراك: السعر أمامه، ورقم سداد، ومن «البنك» يبدأ وحده. تبقى البيانات وتُحذف مستندات التجربة.
//   5. العمل: ربط فاتورة برمز، وأول فاتورة حقيقية برقم 1 تصل ولي أمرها.
// اللقطات في artifacts/1b-stage7/. البوابة والبنك والهيئة هنا تجريبية داخل الخدمتين.
//
//   cd apps/web && node e2e/demo-1b-stage7.mjs
import { randomUUID } from 'node:crypto';
import { chromium } from 'playwright';
import { FEES, GUARDIAN_NAME, psql } from './school-fees.mjs';
import { apiSignIn, check, codeOf, COLUMN, CORE, failed, guardianApp, HEADERS, json, mailedCode, messagesTo, OPERATOR, post, press, schoolFile, shot, SIS, switchLanguage, tokenOf, useShots, wait, WEB } from './support.mjs';
import { writeSheet } from './xlsx.mjs';

useShots('1b-stage7');
const STUDENTS = 86;
const EXPECTED = 420;
const money = (n) => n.toLocaleString('en', { minimumFractionDigits: Number.isInteger(n) ? 0 : 2, maximumFractionDigits: 2 });
const seconds = (since) => ((Date.now() - since) / 1000).toFixed(1);
const digits = (n) => Array.from({ length: n }, () => Math.floor(Math.random() * 10)).join('');
const party = { name: 'شركة منصة المدارس', vat_number: '399999999900003', commercial_registration: '1010010000', street: 'طريق الملك فهد', building_number: '1234', district: 'العليا', city: 'الرياض', postal_zone: '12211' };

let onFailure;
const watch = (page) => (onFailure = () => shot(page, 'failed', false));

async function main() {
  const browser = await chromium.launch({ executablePath: process.env.CHROMIUM_PATH || undefined });
  const desktop = { viewport: { width: 1440, height: 900 }, deviceScaleFactor: 2, locale: 'ar-SA', timezoneId: 'Asia/Riyadh' };
  const phone = { viewport: { width: 390, height: 844 }, deviceScaleFactor: 3, isMobile: true, hasTouch: true, locale: 'ar-SA', timezoneId: 'Asia/Riyadh' };

  // إعدادنا نحن مرة واحدة لكل المدارس: منشأتنا مسجلة في فاتورة، فتصدر فواتير الاشتراك
  const op = await apiSignIn(OPERATOR.login, OPERATOR.password, 'ops-console');
  const put = (url, body) => json(url, { method: 'PUT', headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${op}` }, body: JSON.stringify(body) });
  await put(`${CORE}/ops/billing/seller`, { seller: party, otp: '123456' });

  // ------------------------------------------------------------- 1. التسجيل
  console.log('1) من صفحة التسجيل إلى مدرسة تعمل');
  const email = `hind.${randomUUID().slice(0, 8)}@alofuq.test`;
  const mobile = `05${digits(8)}`;
  const registration = `40${digits(8)}`;
  const context = await browser.newContext(desktop);
  const admin = await context.newPage();
  admin.setDefaultTimeout(20_000);
  watch(admin);
  const started = Date.now();
  await admin.goto(`${WEB}/signup`);
  await admin.getByLabel(/^اسم المدرسة/).fill('مدارس الأفق الأهلية');
  await admin.getByLabel(/^الاسم بالإنجليزية/).fill('Al-Ofuq Schools');
  await admin.getByLabel(/^السجل التجاري/).fill(registration);
  await admin.getByLabel(/^عدد الطلاب/).fill(String(EXPECTED));
  await admin.getByLabel(/^اسمك/).fill('هند العتيبي');
  await admin.getByLabel(/^بريد العمل/).fill(email);
  await admin.getByLabel(/^الجوال/).fill(mobile);
  await admin.getByRole('checkbox').check();
  await shot(admin, '01-signup-ar');
  await admin.getByRole('button', { name: 'التالي: تأكيد البريد' }).click();
  const type = async (code) => {
    await admin.getByLabel('الرقم 1').click();
    await admin.keyboard.type(code);
  };
  await admin.getByText(email).waitFor();
  await type(await mailedCode(email));
  await admin.getByRole('heading', { name: 'تأكيد الجوال' }).waitFor();
  await shot(admin, '02-signup-phone-ar');
  await type(await wait(async () => (await messagesTo(mobile))[0]?.parameters?.code, 20, 0.3));
  await admin.getByLabel(/^كلمة المرور الجديدة/).fill('demo-admin-password');
  await admin.getByLabel(/^تأكيد كلمة المرور/).fill('demo-admin-password');
  await admin.getByRole('button', { name: 'أنشئ مدرستي' }).click();
  const secret = (await admin.getByTestId('totp-secret').textContent()).trim();
  await shot(admin, '03-signup-mfa-ar');
  await type(await codeOf(email, secret));
  await admin.getByTestId('school-name').waitFor();
  const guide = admin.getByTestId('start-guide');
  await guide.waitFor({ timeout: 30_000 });
  check('المدرسة أنشأت نفسها ودخلت صفحتها، ودليل البدء أمامها', await admin.getByText(/باقٍ 30 يومًا/).waitFor().then(() => true, () => false), `${seconds(started)} ث على الآلة، بأربع خطوات ورمزين`);
  await shot(admin, '04-trial-home-start-ar');
  const refused = await fetch(`${CORE}/signup`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ school_name: { ar: 'مدرسة آلية' }, commercial_registration: `40${digits(8)}`, students: 10, admin_name: 'برنامج آلي', email: `bot.${digits(6)}@x.test`, phone: `05${digits(8)}`, locale: 'ar', terms_version: (await json(`${CORE}/signup`)).terms_version, proof: null }) });
  check('ومن يرسل النموذج بلا حل التحدي يُرفض قبل أي رسالة', refused.status === 409, (await refused.json()).code);

  const api = async (method, path, body, tolerate) => {
    const response = await fetch(`${SIS}${path}`, { method, headers: { Authorization: `Bearer ${await tokenOf(admin)}`, ...(body ? { 'Content-Type': 'application/json' } : {}) }, body: body && JSON.stringify(body) });
    if (!response.ok && !tolerate) throw new Error(`${method} ${path}: ${response.status} ${await response.text()}`);
    return tolerate ? { status: response.status, body: await response.json() } : response.status === 204 ? undefined : response.json();
  };
  const core = async (path) => json(`${CORE}${path}`, { headers: { Authorization: `Bearer ${await tokenOf(admin)}` } });
  const tenant = JSON.parse(Buffer.from((await tokenOf(admin)).split('.')[1], 'base64url')).tid;

  // ------------------------------------------------------------- 2. دليل البدء
  console.log('2) دليل البدء، من الشاشة');
  await guide.getByRole('link', { name: 'افتح الهيكل' }).click();
  await admin.getByRole('button', { name: 'إنشاء العام' }).click();
  await admin.getByRole('button', { name: 'تطبيق الهيكل السعودي' }).click();
  await admin.getByText('رياض الأطفال').first().waitFor();
  const structure = await api('GET', '/academic/structure');
  const year = structure.year ?? (await api('GET', '/academic/years'))[0];
  const grades = structure.stages.flatMap((s) => s.grades);
  const rows = schoolFile(grades).slice(0, 101);
  const mine = rows[0];
  mine[GUARDIAN_NAME] = 'هند العتيبي'; // المديرة وليُّ أمر طالبة: ترى ما سيراه أولياء الأمور
  mine[GUARDIAN_NAME + 1] = 'أم';
  mine[COLUMN.phone] = mobile;
  const other = rows.find((r) => r !== mine && r[COLUMN.id][0] === '1' && rows.filter((x) => x[COLUMN.phone] === r[COLUMN.phone]).length === 1);
  const upload = async (list) => {
    await admin.locator('input[type=file]').first().setInputFiles({ name: 'طلاب-الأفق.xlsx', mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', buffer: writeSheet([HEADERS, ...list]) });
  };
  await admin.goto(`${WEB}/students/import`);
  await upload(rows);
  await admin.getByRole('alert').filter({ hasText: 'التجربة حتى 100 طالب' }).waitFor();
  await shot(admin, '05-import-limit-ar');
  check('ملف من 101 طالب يُرفض كاملًا بسبب واضح', (await api('GET', '/students?page_size=1')).total === 0);
  await upload(rows.slice(0, STUDENTS));
  await admin.getByRole('button', { name: /إنشاء الشعب/ }).click();
  await admin.getByRole('button', { name: /استيراد الطلاب/ }).click({ timeout: 60_000 });
  await admin.getByText('استُورد الطلاب').first().waitFor({ timeout: 60_000 });
  const setup = await api('GET', `/fees/years/${year.id}/setup`);
  const codes = setup.items.map((i) => i.code);
  await api('PUT', `/fees/years/${year.id}/setup`, {
    ...setup, approve: true,
    grades: structure.stages.flatMap((s, i) => s.grades.map((g) => ({ grade_id: g.id, amounts: codes.slice(0, 4).map((item_code, j) => ({ item_code, amount: FEES[i][j] })) }))),
  });
  await admin.goto(`${WEB}/`);
  await admin.getByTestId('trial-price').waitFor();
  await admin.getByText(/اكتمل 3 من 7/).waitFor();
  check('تُعلَّم الخطوات وحدها من بيانات المدرسة', true, 'الهيكل والطلاب والرسوم: 3 من 7');
  await shot(admin, '06-trial-home-ar');
  await switchLanguage(admin);
  await admin.getByText(/3 of 7 done/).waitFor();
  await shot(admin, '06-trial-home-en');
  await switchLanguage(admin);

  await admin.getByRole('link', { name: 'أدخل البيانات' }).click();
  for (const [label, value] of [['الاسم النظامي', 'شركة الأفق للتعليم الأهلي'], ['الرقم الضريبي', '399999999900003'], ['السجل التجاري', registration], ['الشارع', 'طريق الأمير تركي'], ['رقم المبنى', '2322'], ['الحي', 'الملقا'], ['المدينة', 'الرياض'], ['الرمز البريدي', '13521']]) await admin.getByLabel(label, { exact: true }).fill(value);
  await admin.getByRole('button', { name: 'حفظ' }).click();
  await admin.getByText('جاهز للإصدار').waitFor();
  await shot(admin, '07-einvoice-trial-ar');
  const due = (await api('GET', `/fees/years/${year.id}/issuing`)).next_due_on;
  await admin.goto(`${WEB}/invoices`);
  await admin.getByRole('button', { name: /^إصدار الفواتير الآن/ }).click();
  await admin.getByRole('dialog').getByRole('button', { name: 'نعم، أصدِرها' }).click();
  const issued = await wait(async () => (await api('GET', `/fees/invoices?year_id=${year.id}`)).total, 30);
  check('صدرت فواتير القسط القادم للتجربة', issued > 0, `${issued} فاتورة، وبيئة التوقيع: ${psql(`SELECT string_agg(DISTINCT environment, ',') FROM einvoice.zatca_document WHERE tenant_id = '${tenant}'`)}`);

  // ------------------------------------------------------------- 3. التجربة تجربة
  console.log('3) لا شيء حقيقي قبل الاشتراك');
  await wait(async () => psql(`SELECT count(*) FROM fees.guardian_message WHERE tenant_id = '${tenant}' AND status = 'waiting'`) === '0', 60);
  const reached = (await Promise.all(rows.slice(1, STUDENTS).map((r) => messagesTo(r[COLUMN.phone])))).flat().length;
  const own = (await messagesTo(mobile)).find((m) => m.parameters?.link);
  check('لا رسالة لأي ولي أمر، والمديرة ترى رسالة فاتورتها على جوالها', reached === 0 && !!own, `${STUDENTS - 1} طالبًا، ${reached} رسائل`);
  const invoice = (await api('GET', `/fees/invoices?year_id=${year.id}&q=${encodeURIComponent(mine[COLUMN.name])}`)).items[0];
  await admin.goto(`${WEB}/invoices/${invoice.id}`);
  await admin.getByRole('button', { name: 'رابط الدفع' }).click();
  const link = await admin.getByRole('dialog').getByRole('textbox').inputValue();
  await shot(admin, '08-pay-link-ar', false);
  const pay = await (await browser.newContext(phone)).newPage();
  watch(pay);
  await pay.goto(`${WEB}${new URL(link).pathname}`);
  await pay.getByRole('button', { name: 'ادفع دفعة تجريبية' }).waitFor();
  await shot(pay, '09-pay-trial-ar', false);
  await pay.getByRole('button', { name: 'ادفع دفعة تجريبية' }).click();
  await pay.getByText(/سُددت الفاتورة/).waitFor();
  check('دُفعت بضغطة، بلا بوابة ولا مال', true, `${money(invoice.outstanding ?? invoice.total)} ر.س`);
  const child = psql(`SELECT id FROM student.student WHERE tenant_id = '${tenant}' ORDER BY student_number LIMIT 1`);
  await api('POST', '/documents', { student_id: child, kind: 'enrollment', visible_to_guardian: true });
  const code = psql(`SELECT verify_code FROM documents.document WHERE tenant_id = '${tenant}'`);
  await pay.goto(`${WEB}/verify/${code}`);
  await pay.getByText('وثيقة تجريبية').waitFor();
  check('ووثيقتها لا يُعتد بها لمن يمسح رمزها', true);
  await shot(pay, '10-verify-trial-ar', false);
  const app = await guardianApp(browser, phone, mobile, watch);
  await app.getByRole('button', { name: 'الوثائق' }).first().waitFor();
  await shot(app, '11-app-as-guardian-ar', false);
  check('والمديرة تدخل تطبيق أولياء الأمور بجوالها', await app.getByRole('button', { name: 'الوثائق' }).first().isVisible());

  // ------------------------------------------------------------- 4. الاشتراك
  console.log('4) الاشتراك من داخل المنتج');
  watch(admin);
  await admin.goto(`${WEB}/`);
  await admin.getByText(/اكتمل 6 من 7/).waitFor();
  await admin.getByRole('link', { name: 'اشترك' }).click();
  await admin.getByTestId('due').waitFor();
  await admin.getByTestId('what-happens').waitFor();
  const going = await api('GET', '/start-guide');
  for (const [label, value] of [['الشارع', 'طريق الأمير تركي'], ['رقم المبنى', '2322'], ['الحي', 'الملقا'], ['المدينة', 'الرياض'], ['الرمز البريدي', '13521']]) await admin.getByLabel(label, { exact: true }).fill(value);
  check('السعر أمامه كما في وثيقة التسعير', /18,900/.test(await admin.getByTestId('offer-sis-complete').textContent()) && /12,600/.test(await admin.getByTestId('offer-sis-essentials').textContent()) && /21,735/.test(await admin.getByTestId('due').textContent()), '420 طالبًا: 18,900 قبل الضريبة، 21,735 بها');
  await shot(admin, '12-subscribe-ar');
  await switchLanguage(admin);
  await admin.getByText('Choose your school').waitFor();
  await shot(admin, '12-subscribe-en');
  await switchLanguage(admin);
  for (const [label, value] of [['الشارع', 'طريق الأمير تركي'], ['رقم المبنى', '2322'], ['الحي', 'الملقا'], ['المدينة', 'الرياض'], ['الرمز البريدي', '13521']]) await admin.getByLabel(label, { exact: true }).fill(value);
  await admin.getByRole('button', { name: 'ادفع برقم سداد' }).click();
  await admin.getByTestId('order').waitFor();
  const number = await wait(async () => (await core('/subscription/order')).order?.sadad?.number, 20);
  await admin.getByText(number.replace(/(\d{4})(?=\d)/g, '$1 ')).waitFor();
  await shot(admin, '13-order-sadad-ar');
  const paidAt = Date.now();
  const bank = await fetch(`${CORE}/dev/moyasar/bank`, { method: 'POST', body: new URLSearchParams({ number }) });
  if (!bank.ok) throw new Error(`bank: ${bank.status}`);
  await admin.getByTestId('just-subscribed').filter({ hasText: 'اشتراك المدرسة بدأ' }).waitFor({ timeout: 60_000 });
  check('سُدد من البنك فبدأ الاشتراك وحده في صفحته', (await core('/subscription')).stage.state === 'active', `بعد ${seconds(paidAt)} ث`);
  await wait(async () => (await core('/subscription')).invoices[0]?.clearance === 'cleared', 60);
  await admin.reload();
  await admin.getByTestId('bills').waitFor();
  await shot(admin, '14-subscribed-ar');
  const [ours] = (await core('/subscription')).invoices;
  check('وصدرت فاتورتنا الضريبية مسددة', ours.outstanding === 0 && ours.total === 21735, `${ours.number}: ${money(ours.total)} ر.س`);
  const now = await api('GET', '/start-guide');
  const left = ['fees.invoice', 'fees.payment', 'documents.document', 'einvoice.zatca_document', 'einvoice.signing_unit'].map((x) => Number(psql(`SELECT count(*) FROM ${x} WHERE tenant_id = '${tenant}'`)));
  check('بقيت البيانات، وحُذف ما قالت الصفحة إنه سيُحذف', now.students === STUDENTS && left.every((n) => n === 0) && JSON.stringify(now.documents) === JSON.stringify(going.documents), `${now.students} طالبًا؛ حُذفت ${now.documents.invoices} فاتورة و${now.documents.payments} دفعة و${now.documents.documents} وثيقة`);

  // ------------------------------------------------------------- 5. العمل
  console.log('5) أول فاتورة حقيقية');
  const before = await api('POST', `/fees/years/${year.id}/issuing`, { due_on: due, invoices: 1, total: 1 }, true);
  check('لا تصدر فاتورة قبل ربط المدرسة بالهيئة', before.status === 409, before.body.code);
  await admin.getByRole('link', { name: 'اربط الآن' }).click();
  await admin.getByRole('tab').first().waitFor();
  await api('POST', '/einvoice/registration', { otp: '123456' });
  // أول 20 ثانية بعد حذف بيانات التجربة تنتظر كل رسالة محاولتها التالية (بعد 5 دقائق)، فلا تفلت رسالة حُجزت قبل الحذف.
  // ومن يجلب رمزه من بوابة فاتورة يأخذ أكثر من ذلك
  await wait(async () => psql(`SELECT NOT lifecycle.just_cleared('${tenant}')`).trim() === 't', 30);
  const preview = await api('GET', `/fees/years/${year.id}/issuing/preview?due_on=${due}`);
  const real = await api('POST', `/fees/years/${year.id}/issuing`, { due_on: due, invoices: preview.invoices, total: preview.total });
  const told = await wait(async () => (await messagesTo(other[COLUMN.phone])).find((m) => m.parameters?.link), 60);
  check('أول فاتورة حقيقية برقم 1، ووصلت رسالتها إلى ولي أمرها', /-0*1$/.test(real.first_number) && !!told, `${real.first_number} إلى ${real.last_number}`);
  await admin.goto(`${WEB}/subscription`);
  await admin.getByTestId('start-guide').waitFor();
  const [row] = (await json(`${CORE}/ops/schools`, { headers: { Authorization: `Bearer ${op}` } })).filter((x) => x.tenant_id === tenant);
  check('ولوحتنا لم تُلمس: نراها فيها «تسجيل ذاتي» واشتراكها قائم', row.self_service && row.subscription.state === 'active');

  const small = await (await browser.newContext(phone)).newPage();
  await small.goto(`${WEB}/signup`);
  await small.getByLabel(/^اسم المدرسة/).waitFor();
  await shot(small, '15-signup-phone-ar');
  await small.getByTestId('language-switch').first().click();
  await small.getByText("Start your school's trial today").waitFor();
  await shot(small, '15-signup-phone-en');
  await browser.close();
}

await main().catch(async (e) => {
  failed.push(e.message);
  console.error(e);
  await onFailure?.().catch(() => undefined);
});
console.log(failed.length ? `\nفشل ${failed.length}: ${failed.join('، ')}` : '\nكل الخطوات نجحت.');
process.exit(failed.length ? 1 : 0);
