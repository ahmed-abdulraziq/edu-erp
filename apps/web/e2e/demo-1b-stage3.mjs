// عرض الشريحة 1ب، المرحلة 3، على المنظومة المحلية وفي متصفح حقيقي: القبول الإلكتروني من جوال ولي الأمر إلى أول فاتورة.
//   1. المدرسة تضبط صفحة التقديم: العنوان والفترة والمقاعد والمستندات.
//   2. ولي أمر يقدّم من جواله: رمز، وأربع خطوات، وصور المستندات.
//   3. المدرسة تطلب استكمالًا، وهو يكمله، ثم تقبله. وغيره: اختبار، وقائمة انتظار بحسب المقاعد.
//   4. ولي الأمر يرى الرسوم ويؤكد المقعد.
//   5. المقبول يصير طالبًا بشعبته وولي أمره وأخيه وفاتورته، بلا إعادة إدخال، والفاتورة في جوال ولي أمره.
//   6. من اعتُذر عنه تُحذف بياناته بعد المدة، ويبقى سجل الحذف بلا بيانات.
//   7. حماية الصفحة العامة، والأساسية: لا شاشة ولا واجهة برمجية.
// اللقطات في artifacts/1b-stage3/.
//
//   cd apps/web && node e2e/demo-1b-stage3.mjs
import { createHash, randomUUID } from 'node:crypto';
import { chromium } from 'playwright';
import { acceptAndSignIn, apiSignIn, check, CORE, failed, field, goLive, guardianApp, messagesTo, nationalId, OPERATOR, pick, post, press, shot, SIS, switchLanguage, tokenOf, useShots, wait, WEB } from './support.mjs';
import { psql } from './school-fees.mjs';

const SHOTS = useShots('1b-stage3');
let onFailure;
const watch = (page) => (onFailure = () => shot(page, 'failed', false));
const newPhone = () => `05${String(Math.floor(Math.random() * 1e8)).padStart(8, '0')}`;
const status = (promise) => promise.then(() => 200, (e) => e.status);
const riyadh = (offset = 0, time = false) => new Intl.DateTimeFormat('sv-SE', { timeZone: 'Asia/Riyadh', dateStyle: 'short', ...(time ? { timeStyle: 'short' } : {}) }).format(new Date(Date.now() + offset));

const as = (page) => async (method, path, body) => {
  const response = await fetch(`${SIS}${path}`, { method, headers: { Authorization: `Bearer ${await tokenOf(page)}`, ...(body ? { 'Content-Type': 'application/json' } : {}) }, body: body && JSON.stringify(body) });
  const text = await response.text();
  if (!response.ok) throw Object.assign(new Error(`${method} ${path}: ${response.status} ${text}`), { status: response.status, code: JSON.parse(text || '{}').code });
  return text ? JSON.parse(text) : undefined;
};

const codesTo = async (phone) => (await messagesTo(phone)).filter((m) => m.template === 'admissions.code');
const templatesTo = async (phone) => (await messagesTo(phone)).map((m) => m.template);

/** متقدم عبر الواجهة البرمجية: ما تفعله الصفحة نفسها، بلا متصفح. */
function applicant(slug, phone) {
  let token = '';
  const call = async (method, path, body) => {
    const form = body instanceof FormData;
    const response = await fetch(`${SIS}/apply/${slug}${path}`, { method, headers: { 'X-Applicant-Token': token, ...(body && !form ? { 'Content-Type': 'application/json' } : {}) }, body: form ? body : body && JSON.stringify(body) });
    const text = await response.text();
    if (!response.ok) throw Object.assign(new Error(`${method} ${path}: ${response.status} ${text}`), { status: response.status, code: JSON.parse(text || '{}').code });
    return text ? JSON.parse(text) : undefined;
  };
  const proof = async () => {
    const c = await call('POST', '/challenge');
    for (let n = 0; n < c.max; n++) if (createHash('sha256').update(c.salt + n).digest('hex') === c.target) return { token: c.token, number: n };
    throw new Error('لا حل');
  };
  const e164 = `+966${phone.slice(1)}`;
  return {
    call, proof, phone: e164,
    async signIn() {
      const before = (await codesTo(phone)).length;
      await call('POST', '/code', { phone: e164, locale: 'ar', proof: await proof() });
      const code = await wait(async () => ((await codesTo(phone)).length > before ? (await codesTo(phone))[0].parameters.code : undefined), 15, 0.2);
      token = (await call('POST', '/session', { phone: e164, code })).token;
    },
    async apply(year, grade, gender, name, father, picture) {
      let a = await call('POST', '/applications', {
        academic_year_id: year, grade_id: grade.id, legal_name: { ar: name, en: null }, birth_date: `${2020 - grade.order}-03-14`, gender, nationality: 'SA', id_type: 'national_id', id_number: nationalId('1'),
        address: null, previous_school: null, guardian_name: { ar: father, en: null }, relationship: 'father', email: null, second_name: null, second_relationship: null, second_phone: null, payer: 'applicant', note: null, locale: 'ar', version: null,
      });
      for (const d of a.documents.filter((x) => x.is_required)) {
        const form = new FormData();
        form.append('file', new Blob([picture], { type: 'image/jpeg' }), 'x.jpg');
        a = await call('POST', `/applications/${a.id}/documents/${d.id}`, form);
      }
      return call('POST', `/applications/${a.id}/submit`, { version: a.version, consent: true });
    },
  };
}

async function main() {
  const browser = await chromium.launch({ executablePath: process.env.CHROMIUM_PATH || undefined });
  const desktop = { viewport: { width: 1440, height: 900 }, deviceScaleFactor: 2, locale: 'ar-SA', timezoneId: 'Asia/Riyadh' };
  const mobile = { viewport: { width: 390, height: 844 }, deviceScaleFactor: 3, isMobile: true, hasTouch: true, locale: 'ar-SA', timezoneId: 'Asia/Riyadh' };
  const began = Date.now();
  const suffix = randomUUID().slice(0, 8);
  const slug = `almithal-${suffix}`;

  // ------------------------------------------------------------- 1. المدرسة وصفحة التقديم
  console.log('1) مدرسة، وإعداد القبول من الشاشة');
  const op = await apiSignIn(OPERATOR.login, OPERATOR.password, 'ops-console');
  const school = await post(`${CORE}/ops/schools`, { name: { ar: 'مدارس المثال الأهلية', en: 'Al-Mithal Schools' }, short_code: `mithal-${suffix}`, campuses: [{ code: 'main', name: { ar: 'فرع الملقا', en: 'Al-Malqa campus' } }] }, op);
  await post(`${CORE}/ops/schools/${school.tenant_id}/trial`, { plan: 'sis-complete', committed_quantity: 300 }, op);
  await goLive(school.tenant_id, op, 300);
  const email = `admissions.${suffix}@pilot.test`;
  await post(`${CORE}/ops/schools/${school.tenant_id}/admins`, { email, display_name: { ar: 'سعاد المطيري', en: 'Suad Almutairi' } }, op);
  const admin = await (await browser.newContext(desktop)).newPage();
  watch(admin);
  await acceptAndSignIn(admin, email, 'demo-admin-password');
  const api = as(admin);
  const stages = (await api('POST', '/academic/structure/template', { stages: null })).stages;
  const grades = stages.flatMap((s) => s.grades);
  const grade = (code) => grades.find((g) => g.code === code);
  const year = await api('POST', '/academic/years', { code: '2026-2027', starts_on: '2026-08-23', ends_on: '2027-06-24' });
  await api('POST', `/academic/years/${year.id}/status`, { status: 'open' });
  for (const code of ['G1', 'G2', 'G4', 'G7']) for (const [gender, n] of [['girls', 1], ['girls', 3], ['boys', 2]]) await api('POST', '/academic/sections', { grade_id: grade(code).id, code: `${code}-${n}`, capacity: 25, gender, campus_unit_id: school.campuses[0].id });
  await wait(async () => (await api('GET', '/fees/settings')).configured, 30, 0.3);
  const setup = await api('GET', `/fees/years/${year.id}/setup`);
  await api('PUT', `/fees/years/${year.id}/setup`, { ...setup, approve: true, grades: grades.map((g) => ({ grade_id: g.id, amounts: [{ item_code: 'tuition', amount: 18000 }, { item_code: 'books', amount: 900 }] })) });
  await api('PUT', '/einvoice/seller', { registration_name: 'شركة المثال للتعليم الأهلي', vat_number: '399999999900003', commercial_registration: '1010010000', street: 'طريق الملك فهد', building_number: '2322', district: 'الملقا', city: 'الرياض', postal_zone: '13521' });
  const father = { phone: newPhone(), name: 'تركي سعد المطيري' };
  const brother = await api('POST', '/students', {
    legal_name: { ar: 'سيف تركي سعد المطيري', en: 'Saif Turki Almutairi' }, birth_date: '2016-05-02', gender: 'male', nationality: 'SA', id_type: 'national_id', id_number: nationalId('1'), address: null, grade_id: grade('G4').id, section_id: null, enrolled_on: null,
    guardians: [{ profile_id: null, name: { ar: father.name, en: null }, phone: `+966${father.phone.slice(1)}`, email: null, relationship: 'father', is_financially_responsible: true, is_authorized_pickup: true, is_primary_contact: true }],
  });

  await admin.goto(`${WEB}/admissions`);
  await admin.getByText('لم تُضبط صفحة التقديم بعد').waitFor();
  await admin.getByRole('link', { name: 'إعداد القبول' }).click();
  await admin.getByLabel(field('عنوان الصفحة')).fill(slug);
  await admin.getByLabel('يفتح', { exact: true }).fill(riyadh(-864e5));
  await admin.getByLabel('يغلق', { exact: true }).fill(riyadh(40 * 864e5));
  const seats = (gender, name) => admin.getByLabel(`مقاعد ${gender} · ${name}`, { exact: true });
  await seats('بنون', 'الأول الابتدائي').fill('20');
  await seats('بنات', 'الأول الابتدائي').fill('50');
  await seats('بنات', 'الثاني الابتدائي').fill('1');
  await seats('بنون', 'الأول المتوسط').fill('25');
  await admin.getByLabel('مقابلة أو اختبار · الأول المتوسط').check();
  await admin.getByRole('button', { name: 'حفظ', exact: true }).click();
  await admin.getByRole('status').filter({ hasText: 'حُفظ' }).waitFor();
  await shot(admin, '01-setup-ar');
  await switchLanguage(admin);
  await admin.getByRole('heading', { name: 'Admission setup' }).waitFor();
  await shot(admin, '02-setup-en');
  await switchLanguage(admin);
  check('صفحة التقديم جاهزة بعنوان المدرسة', (await (await fetch(`${SIS}/apply/${slug}`)).json()).rounds[0]?.grades.length === 4, `${WEB}/apply/${slug}`);

  // ------------------------------------------------------------- 2. ولي الأمر من جواله
  console.log('2) ولي أمر يقدّم لابنته من جواله');
  const paper = await (await browser.newContext({ viewport: { width: 1200, height: 800 } })).newPage();
  await paper.setContent('<body style="margin:0;height:100vh;display:grid;place-items:center;background:#dfe7e4;font:700 56px sans-serif;color:#0E6E66" dir="rtl"><div style="border:6px solid;padding:70px;border-radius:24px;background:#fff">مستند تجريبي</div></body>');
  const picture = await paper.screenshot({ type: 'jpeg', quality: 90 });
  const image = { name: 'IMG_0001.jpg', mimeType: 'image/jpeg', buffer: picture };
  const phone = await (await browser.newContext(mobile)).newPage();
  watch(phone);
  const started = Date.now();
  await phone.goto(`${WEB}/apply/${slug}`);
  await phone.getByTestId('open-grades').waitFor();
  await shot(phone, '03-apply-start-ar');
  await phone.getByTestId('language-switch').click();
  await phone.getByRole('heading', { name: /Apply for/ }).waitFor();
  await shot(phone, '04-apply-start-en');
  await phone.getByTestId('language-switch').click();
  await phone.getByLabel('رقم الجوال').fill(father.phone);
  const pressed = Date.now();
  await phone.getByRole('button', { name: 'أرسل الرمز' }).click();
  await phone.getByText('أدخل الرمز').waitFor();
  const proofSeconds = (Date.now() - pressed) / 1000;
  await shot(phone, '05-apply-code-ar', false);
  const code = await wait(async () => (await codesTo(father.phone))[0]?.parameters.code, 15, 0.2);
  await phone.getByLabel('الرقم 1').click();
  await phone.keyboard.type(code);
  await phone.getByRole('button', { name: 'ابدأ طلبًا جديدًا' }).click();
  check('دخل برمز على جواله بلا كلمة مرور', true, `الرمز وما قبله من تحقق ${proofSeconds.toFixed(1)} ث`);
  const mine = { id: nationalId('1') };
  await phone.getByText('أنثى', { exact: true }).click();
  await pick(phone, 'الصف المطلوب', 'الأول الابتدائي');
  await phone.getByLabel('الاسم الرباعي بالعربية').fill('ليان تركي سعد المطيري');
  await phone.getByLabel('الاسم بالإنجليزية (اختياري)').fill('Layan Turki Almutairi');
  await phone.getByLabel('تاريخ الميلاد').fill('2020-03-14');
  await phone.getByLabel('هوية وطنية').fill('1234567890');
  await phone.getByLabel('المدرسة السابقة (اختياري)').fill('روضة الزهور');
  await phone.getByLabel('العنوان (اختياري)').fill('حي الملقا، الرياض');
  await phone.getByRole('button', { name: 'التالي' }).click();
  await phone.getByText('راجع الرقم؛ لا يطابق نوع الهوية.').waitFor();
  await shot(phone, '06-apply-student-ar');
  await phone.getByLabel('هوية وطنية').fill(mine.id);
  await phone.getByRole('button', { name: 'التالي' }).click();
  await phone.getByLabel('اسمك الكامل').fill(father.name);
  await pick(phone, 'صلتك بالطالب', 'الأب');
  await phone.getByLabel(/إضافة ولي أمر ثانٍ/).check();
  const mother = newPhone();
  await phone.getByLabel('اسمه الكامل').fill('منيرة فهد الشمري');
  await pick(phone, 'صلته بالطالب', 'الأم');
  await phone.getByLabel('جواله', { exact: true }).fill(mother);
  await shot(phone, '07-apply-guardian-ar');
  await phone.getByRole('button', { name: 'حفظ ومتابعة' }).click();
  const slots = phone.getByTestId('document');
  await slots.first().waitFor();
  const wanted = await slots.count();
  const eicar = 'X5O!P%@AP[4\\PZX54(P^)7CC)7}$' + 'EICAR-STANDARD-ANTIVIRUS-TEST-FILE!$H+H*';
  await slots.nth(0).locator('input[type=file]').setInputFiles({ name: 'x.jpg', mimeType: 'image/jpeg', buffer: Buffer.from(eicar) });
  await phone.getByText('رُفض الملف: فيه برنامج ضار.').waitFor();
  check('ملف خبيث من صفحة عامة: مرفوض قبل أن يُحفظ', true);
  for (let i = 0; i < wanted; i++) {
    await slots.nth(i).locator('input[type=file]').setInputFiles(image);
    await slots.nth(i).getByText('وصل', { exact: true }).waitFor();
    if (i === 0) await shot(phone, '08-apply-documents-ar');
  }
  await phone.getByRole('button', { name: 'مراجعة وإرسال' }).click();
  await phone.getByLabel(/البيانات صحيحة/).check();
  await shot(phone, '09-apply-review-ar');
  await phone.getByRole('button', { name: 'إرسال الطلب' }).click();
  await phone.getByText(/وصل طلب ليان/).waitFor();
  const formSeconds = (Date.now() - started) / 1000;
  await shot(phone, '10-apply-received-ar');
  check('أُرسل الطلب بمستنداته ورقمه', /ADM-2026-\d{6}/.test(await phone.getByTestId('application').textContent()), `${wanted} مستندات، والرحلة كلها ${formSeconds.toFixed(0)} ث بيد الآلة`);
  check('ورسالة وصوله إلى جواله، بلا اسم الطالبة', Boolean(await wait(async () => { const m = (await messagesTo(father.phone)).find((x) => x.template === 'admissions.submitted'); return m && !JSON.stringify(m).includes('ليان'); }, 40, 0.3)));

  // ------------------------------------------------------------- 3. المدرسة
  console.log('3) المدرسة: استكمال، واختبار، وقائمة انتظار');
  const boy = applicant(slug, newPhone());
  const [first, second] = [applicant(slug, newPhone()), applicant(slug, newPhone())];
  for (const a of [boy, first, second]) await a.signIn();
  const tested = await boy.apply(year.id, grade('G7'), 'male', 'سلمان ماجد فهد الحربي', 'ماجد فهد الحربي', picture);
  const one = await first.apply(year.id, grade('G2'), 'female', 'جنى خالد سعد العمري', 'خالد سعد العمري', picture);
  await api('POST', `/admissions/${one.id}/accept`, { version: one.version, message: null });
  const two = await second.apply(year.id, grade('G2'), 'female', 'الجوهرة سعود فهد الدوسري', 'سعود فهد الدوسري', picture);
  check('صف اكتمل: الطلب التالي يدخل الانتظار وحده', two.status === 'waitlisted');

  watch(admin);
  await admin.goto(`${WEB}/admissions`);
  await admin.getByTestId('admissions').getByRole('link', { name: 'ليان تركي سعد المطيري', exact: true }).waitFor();
  await shot(admin, '11-admissions-ar');
  await switchLanguage(admin);
  await admin.getByRole('heading', { name: 'Admissions' }).waitFor();
  await shot(admin, '12-admissions-en');
  await switchLanguage(admin);
  await admin.getByRole('link', { name: 'ليان تركي سعد المطيري', exact: true }).click();
  await admin.getByTestId('known-guardian').waitFor();
  check('عُرف ولي الأمر من جواله الموثّق وابنه المسجل', (await admin.getByTestId('known-guardian').textContent()).includes('سيف تركي سعد المطيري'));
  await shot(admin, '13-application-ar');
  const popup = admin.context().waitForEvent('page');
  await admin.getByTestId('application-files').getByRole('button', { name: /^عرض/ }).first().click();
  const viewer = await popup;
  await viewer.waitForURL(/\/files\//);
  await viewer.waitForLoadState();
  check('المستند يُفتح برابط مؤقت', (await viewer.evaluate(() => document.contentType)) === 'image/jpeg');
  await viewer.close();

  await admin.getByRole('button', { name: 'طلب استكمال' }).click();
  await admin.getByLabel(/ما المطلوب/).fill('صورة الهوية غير واضحة. أعد تصويرها كاملة الأطراف.');
  await admin.getByRole('dialog').getByRole('button', { name: 'طلب استكمال' }).click();
  await admin.getByText('ينتظر ولي الأمر ليكمل طلبه.').waitFor();
  await wait(async () => (await templatesTo(father.phone)).includes('admissions.returned'), 40, 0.3);
  watch(phone);
  await phone.reload();
  await phone.getByText(/صورة الهوية غير واضحة/).first().waitFor();
  await shot(phone, '14-returned-ar');
  await phone.getByRole('button', { name: 'أكمل الطلب' }).click();
  await phone.getByRole('button', { name: 'التالي' }).click();
  await phone.getByRole('button', { name: 'حفظ ومتابعة' }).click();
  await phone.getByRole('button', { name: /^حذف هوية الطالب/ }).click();
  await phone.getByText(/^بقي: /).waitFor();
  await slots.nth(0).locator('input[type=file]').setInputFiles(image);
  await phone.getByRole('button', { name: 'مراجعة وإرسال' }).click();
  await phone.getByLabel(/البيانات صحيحة/).check();
  await phone.getByRole('button', { name: 'إرسال الطلب' }).click();
  await phone.getByText(/وصل طلب ليان/).waitFor();
  check('أكمل ولي الأمر ما طُلب من جواله وأعاد الإرسال', true);

  watch(admin);
  await admin.goto(`${WEB}/admissions/${tested.id}`);
  check('صف باختبار: لا قبول قبله', await admin.getByRole('button', { name: 'قبول', exact: true }).isDisabled());
  await admin.getByRole('button', { name: 'تحديد مقابلة أو اختبار' }).click();
  const dialog = admin.getByRole('dialog');
  await dialog.getByText('اختبار', { exact: true }).click();
  await dialog.getByLabel(field('الموعد \\(بتوقيت الرياض\\)')).fill(riyadh(5 * 60e3, true).replace(' ', 'T'));
  await dialog.getByLabel(field('المكان')).fill('مبنى المتوسط، الدور الأول');
  await shot(admin, '15-schedule-ar', false);
  await dialog.getByRole('button', { name: 'تحديد مقابلة أو اختبار' }).click();
  await admin.getByRole('button', { name: 'تسجيل نتيجة الموعد' }).click();
  await admin.getByRole('dialog').getByLabel(/الملاحظات والنتيجة/).fill('الرياضيات 18 من 20، والقراءة جيدة.');
  await admin.getByRole('dialog').getByRole('button', { name: 'حفظ' }).click();
  await admin.getByRole('button', { name: 'قبول', exact: true }).and(admin.locator(':enabled')).waitFor();
  await shot(admin, '16-tested-ar');
  check('الموعد وصل ولي أمره برسالة، ونتيجته للمدرسة وحدها', Boolean(await wait(async () => (await templatesTo(`0${boy.phone.slice(4)}`)).includes('admissions.meeting'), 40, 0.3)) && !JSON.stringify(await boy.call('GET', '/applications')).includes('18 من 20'));

  const accepted = await first.call('GET', '/applications');
  await first.call('POST', `/applications/${one.id}/withdraw`, { version: accepted[0].version });
  await admin.goto(`${WEB}/admissions?tab=waitlisted`);
  await admin.getByRole('link', { name: 'الجوهرة سعود فهد الدوسري', exact: true }).click();
  await admin.getByRole('button', { name: 'قبول', exact: true }).click();
  await admin.getByRole('dialog').getByRole('button', { name: 'قبول', exact: true }).click();
  await admin.getByRole('link', { name: 'تسجيله طالبًا' }).waitFor();
  check('خلا مقعد بانسحاب الأولى، فقُبلت من كانت تنتظر', true);

  // ------------------------------------------------------------- 4. القبول والتأكيد
  console.log('4) القبول، وولي الأمر يؤكد المقعد');
  await admin.goto(`${WEB}/admissions`);
  await admin.getByRole('link', { name: 'ليان تركي سعد المطيري', exact: true }).click();
  await admin.getByRole('button', { name: 'قبول', exact: true }).click();
  await admin.getByRole('dialog').getByRole('button', { name: 'قبول', exact: true }).click();
  await admin.getByRole('link', { name: 'تسجيله طالبًا' }).waitFor();
  const applicationUrl = admin.url();
  await wait(async () => (await templatesTo(father.phone)).includes('admissions.accepted'), 40, 0.3);
  watch(phone);
  await phone.reload();
  await phone.getByTestId('application-fees').waitFor();
  await shot(phone, '17-accepted-ar');
  await phone.getByTestId('language-switch').click();
  await phone.getByRole('button', { name: 'Confirm the seat' }).waitFor();
  await shot(phone, '18-accepted-en');
  await phone.getByTestId('language-switch').click();
  await phone.getByRole('button', { name: 'أؤكد المقعد' }).click();
  await phone.getByText(/أكّدت المقعد\. تكمل المدرسة/).waitFor();
  check('رأى رسوم العام وأكّد المقعد', (await phone.getByTestId('application-fees').textContent()).includes('19,035'), '18,000 + 900 + ضريبة الكتب 135');

  // ------------------------------------------------------------- 5. التسجيل وأول فاتورة
  console.log('5) المقبولة طالبة، وأول فاتورة');
  watch(admin);
  await admin.goto(applicationUrl);
  await admin.getByRole('link', { name: 'تسجيله طالبًا' }).click();
  await admin.getByTestId('registration-fees').waitFor();
  await shot(admin, '19-register-ar');
  await admin.getByRole('button', { name: 'تسجيل الطالب' }).click();
  const done = admin.getByTestId('registered');
  await done.waitFor();
  await shot(admin, '20-registered-ar', false);
  const words = await done.textContent();
  check('سُجّلت برقمها وصدرت فاتورتها الأولى', /صدرت الفاتورة/.test(words), words.match(/صدرت الفاتورة[^.]+/)?.[0]);
  await admin.getByRole('link', { name: 'فتح ملف الطالب' }).click();
  await admin.getByRole('tab', { name: /الإخوة/ }).click();
  const siblings = admin.getByRole('link', { name: brother.legal_name.ar });
  await siblings.waitFor();
  const student = (await api('GET', `/students/${admin.url().split('/').at(-1)}`));
  check('أخوها مرتبط بها، وولي أمرها ملفه نفسه، وأمها أضيفت', student.guardians.length === 2 && student.guardians.some((g) => g.profile_id === brother.guardians[0].profile_id));
  check('كل ما كتبه ولي الأمر انتقل كما هو', student.legal_name.en === 'Layan Turki Almutairi' && student.birth_date === '2020-03-14' && student.id_number === mine.id && student.address === 'حي الملقا، الرياض' && Boolean(student.enrollment.section_code), `الشعبة ${student.enrollment.section_code}`);
  await admin.getByRole('tab', { name: 'الوثائق' }).click();
  await admin.getByTestId('application-files').waitFor();
  await admin.getByText('نتائج منشورة للطباعة').or(admin.getByText('لا وثائق صدرت')).first().waitFor({ timeout: 3000 }).catch(() => {});
  await admin.waitForTimeout(500);
  await shot(admin, '21-student-documents-ar');
  await wait(async () => (await templatesTo(father.phone)).includes('fees.invoice_issued'), 60, 0.5);
  const journey = (Date.now() - started) / 1000;
  const app = await guardianApp(browser, mobile, father.phone, watch);
  await press(app.getByRole('tab', { name: /الفواتير/ }));
  await app.getByText(/INV-|ليان/).or(app.getByLabel(/INV-|ليان/)).first().waitFor();
  await app.waitForTimeout(600);
  await shot(app, '22-guardian-app-ar', false);
  check('والفاتورة في تطبيق ولي الأمر بجواله نفسه', true, `من فتح الصفحة إلى الفاتورة ${journey.toFixed(0)} ث في هذا العرض`);
  watch(phone);
  await phone.reload();
  await phone.getByText(/اكتمل تسجيل ليان/).waitFor();
  await shot(phone, '23-registered-ar');

  // ------------------------------------------------------------- 6. الاعتذار والحذف
  console.log('6) الاعتذار، ثم حذف البيانات بعد المدة');
  watch(admin);
  await admin.goto(`${WEB}/admissions/${tested.id}`);
  await admin.getByRole('button', { name: 'اعتذار' }).click();
  await pick(admin.getByRole('dialog'), 'السبب', 'نتيجة المقابلة أو الاختبار');
  await admin.getByRole('dialog').getByRole('button', { name: 'اعتذار' }).click();
  await admin.getByText(/تُحذف بيانات هذا الطلب آليًا في/).waitFor();
  await shot(admin, '24-declined-ar');
  check('سبب الاعتذار لا يظهر لولي الأمر', !JSON.stringify(await boy.call('GET', '/applications')).includes('assessment'));
  psql(`UPDATE admission.application SET closed_at = now() - interval '91 days' WHERE id = '${tested.id}'`); // مرور تسعين يومًا
  check('بعد المدة حُذف وحده', Boolean(await wait(async () => (await status(api('GET', `/admissions/${tested.id}`))) === 404, 60, 1)));
  check('ولا أثر له عند ولي أمره', (await boy.call('GET', '/applications')).length === 0);
  await admin.goto(`${WEB}/admissions/deletions`);
  await admin.getByTestId('deletions').waitFor();
  await shot(admin, '25-deletions-ar', false);
  const log = JSON.stringify(await api('GET', '/admission-deletions'));
  check('وسجل الحذف بلا اسم ولا هوية ولا جوال', log.includes('ADM-2026-') && !log.includes('سلمان') && !log.includes(boy.phone));

  // ------------------------------------------------------------- 7. الحماية والأساسية
  console.log('7) الصفحة العامة تحت الضغط، والخطة الأساسية');
  const robot = applicant(slug, newPhone());
  const plain = (body) => status(robot.call('POST', '/code', body));
  const spent = await robot.proof();
  const answers = [await plain({ phone: robot.phone, locale: 'ar', proof: null }), await plain({ phone: robot.phone, locale: 'ar', proof: spent }), await plain({ phone: robot.phone, locale: 'ar', proof: spent })];
  check('طلب رمز بلا إثبات أو بإثبات مستعمل: مرفوض', answers.join() === '409,200,409', answers.join(' '));
  const more = [];
  for (let i = 0; i < 3; i++) more.push(await plain({ phone: robot.phone, locale: 'ar', proof: await robot.proof() }));
  check('ثلاثة رموز لجوال واحد في عشر دقائق، والرابع يُرفض', more.join() === '200,200,429', more.join(' '));
  const guesses = [];
  for (let i = 0; i < 6; i++) guesses.push(await robot.call('POST', '/session', { phone: robot.phone, code: String(100000 + i) }).then(() => 'دخل', (e) => e.code));
  check('تخمين الرمز يتوقف بعد خمس', guesses.every((g) => g === 'code_wrong' || g === 'code_expired') && guesses.at(-1) === 'code_expired', guesses.join(' '));
  check('لا طلب يُقرأ بلا جلسة، ولا من جوال آخر', (await status(robot.call('GET', '/applications'))) === 401 && (await status(second.call('POST', `/applications/${tested.id}/withdraw`, { version: 1 }))) === 404);

  const other = await post(`${CORE}/ops/schools`, { name: { ar: `مدارس الأساس ${suffix}`, en: `Basic Schools ${suffix}` }, short_code: `basic-${suffix}`, campuses: [{ code: 'main', name: { ar: 'الرئيسي', en: 'Main' } }] }, op);
  await post(`${CORE}/ops/schools/${other.tenant_id}/trial`, { plan: 'sis-essentials', committed_quantity: 100 }, op);
  const basicEmail = `basic3.${suffix}@pilot.test`;
  await post(`${CORE}/ops/schools/${other.tenant_id}/admins`, { email: basicEmail, display_name: { ar: 'سعاد الحربي', en: 'Suad Alharbi' } }, op);
  const basic = await (await browser.newContext(desktop)).newPage();
  watch(basic);
  await acceptAndSignIn(basic, basicEmail, 'demo-admin-password');
  await basic.getByRole('link', { name: 'الطلاب', exact: true }).first().waitFor();
  const refused = await Promise.all(['/admissions', '/admission-setup', '/admission-deletions', `/admissions/${two.id}`].map((p) => status(as(basic)('GET', p))));
  check('الأساسية: لا قبول في القائمة، والواجهة البرمجية ترفض', (await basic.getByRole('link', { name: 'القبول', exact: true }).count()) === 0 && refused.every((s) => s === 403), refused.join(' '));

  await browser.close();
  console.log(`\nاللقطات في ${SHOTS}\ntenant ${school.tenant_id}\nالمدة ${((Date.now() - began) / 1000).toFixed(0)} ث`);
  console.log(failed.length ? `\nفشل: ${failed.join('، ')}` : '\nالعرض اكتمل.');
  process.exit(failed.length ? 1 : 0);
}

main().catch(async (e) => {
  console.error(e);
  await onFailure?.().catch(() => {});
  process.exit(1);
});
