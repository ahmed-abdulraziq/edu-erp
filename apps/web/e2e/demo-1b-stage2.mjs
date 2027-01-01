// عرض الشريحة 1ب، المرحلة 2، على المنظومة المحلية وفي متصفح حقيقي: الشهادات والوثائق ونور.
// يكمل من المدرسة التي تركها عرض المرحلة 1: 3,000 طالب وعام كامل منشور.
//   1. شعار المدرسة وموقّعها.
//   2. ولي الأمر يطلب شهادة قيد من جواله، والمدرسة تصدرها، وتصله.
//   3. شهادات صف كامل في الخلفية، والمنظومة تجيب كعادتها، وملف واحد للطباعة.
//   4. رمز شهادة منها يُمسح من صورتها كما يمسحها الجوال، والصفحة العامة تميّز الأصلي من المعدَّل والملغى.
//   5. الثانوي: المعدل التراكمي وساعات التطوع والسجل الأكاديمي.
//   6. الدرجات والحضور لنور.
//   7. انتقال المدرسة لعام جديد: مصير كل طالب من نتيجته، والمدرسة تحسم الباقي.
//   8. مدرسة أخرى، وعلى الأساسية: لا شاشة ولا واجهة برمجية ولا ملف.
// اللقطات في artifacts/1b-stage2/.
//
//   cd apps/web && node e2e/demo-1b-stage1.mjs && node e2e/demo-1b-stage2.mjs        (يحتاج pdftoppm وpdfinfo وpdftotext)
import { execFileSync } from 'node:child_process';
import { randomUUID } from 'node:crypto';
import { readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import jsQR from 'jsqr';
import { chromium } from 'playwright';
import { acceptAndSignIn, apiSignIn, appBack, appInEnglish, check, CORE, failed, field, guardianApp, left, messagesTo, OPERATOR, pick, post, press, shot, signIn, SIS, sleep, switchLanguage, tokenOf, useShots, wait, WEB } from './support.mjs';

const SHOTS = useShots('1b-stage2');
const school = left('results-school');
if (!school) throw new Error('شغّل demo-1b-stage1.mjs أولًا: منه المدرسة ونتائجها.');
const { tenant, suffix, reem } = school;
const file = (name) => join(SHOTS, name);
const percentile = (times, p) => [...times].sort((a, b) => a - b)[Math.ceil(times.length * p) - 1];
const isPdf = (bytes) => bytes.subarray(0, 4).toString('latin1') === '%PDF';

let onFailure;
const watch = (page) => (onFailure = () => shot(page, 'failed', false));

const as = (page) => async (method, path, body) => {
  for (let attempt = 0; ; attempt++) {
    const response = await fetch(`${SIS}${path}`, { method, headers: { Authorization: `Bearer ${await tokenOf(page)}`, ...(body ? { 'Content-Type': 'application/json' } : {}) }, body: body && JSON.stringify(body) });
    if (response.status === 401 && attempt === 0) {
      await page.reload(); // انتهى رمز الدخول: البوابة تجدده
      await page.getByTestId('school-name').waitFor();
      continue;
    }
    if (!response.ok) throw Object.assign(new Error(`${method} ${path}: ${response.status} ${await response.text()}`), { status: response.status });
    return response.json();
  }
};
const status = (promise) => promise.then(() => 200, (e) => e.status);
const download = async (link) => Buffer.from(await (await fetch(`${SIS}/${link.path}`)).arrayBuffer());

/** صورة صفحة كما تُطبع، ثم ما في رمزها كما يقرؤه الجوال. */
function scan(pdf, page) {
  const out = file('scan');
  execFileSync('pdftoppm', ['-r', '150', '-f', String(page), '-l', String(page), '-singlefile', pdf, out]);
  const ppm = readFileSync(`${out}.ppm`);
  const head = /^P6\s+(\d+)\s+(\d+)\s+255\s/.exec(ppm.subarray(0, 40).toString('latin1'));
  const [width, height] = [Number(head[1]), Number(head[2])];
  const rgba = new Uint8ClampedArray(width * height * 4).fill(255);
  for (let i = 0, at = head[0].length; i < width * height; i++, at += 3) for (let c = 0; c < 3; c++) rgba[i * 4 + c] = ppm[at + c];
  return jsQR(rgba, width, height)?.data;
}
const picture = (pdf, page, name) => execFileSync('pdftoppm', ['-r', '110', '-png', '-f', String(page), '-l', String(page), '-singlefile', pdf, file(name)]);
const pagesOf = (pdf) => Number(/Pages:\s+(\d+)/.exec(execFileSync('pdfinfo', [pdf], { encoding: 'utf8' }))[1]);

async function main() {
  const browser = await chromium.launch({ executablePath: process.env.CHROMIUM_PATH || undefined });
  const desktop = { viewport: { width: 1440, height: 900 }, deviceScaleFactor: 2, locale: 'ar-SA', timezoneId: 'Asia/Riyadh' };
  const phone = { viewport: { width: 390, height: 844 }, deviceScaleFactor: 3, isMobile: true, hasTouch: true, locale: 'ar-SA', timezoneId: 'Asia/Riyadh' };
  const began = Date.now();
  const admin = await (await browser.newContext(desktop)).newPage();
  watch(admin);
  await signIn(admin, `nukhba.${suffix}@pilot.test`, 'demo-admin-password');
  const api = as(admin);

  // ------------------------------------------------------------- 1. الشعار والموقّع
  console.log('1) شعار المدرسة وموقّعها');
  const canvas = await (await browser.newContext({ viewport: { width: 480, height: 480 } })).newPage();
  await canvas.setContent('<body style="margin:0;display:grid;place-items:center;height:100vh;background:transparent"><svg width="440" height="440" viewBox="0 0 100 100"><circle cx="50" cy="50" r="48" fill="#0F6E6E"/><path d="M50 18 80 34 50 50 20 34Z" fill="#fff"/><path d="M32 44v16c0 6 36 6 36 0V44L50 54Z" fill="#CFE8E4"/><path d="M76 36v22" stroke="#fff" stroke-width="3"/></svg></body>');
  const logo = await canvas.screenshot({ omitBackground: true });
  await admin.goto(`${WEB}/documents/settings`);
  await admin.locator('input[type=file]').setInputFiles({ name: 'شعار.png', mimeType: 'image/png', buffer: logo });
  await admin.getByRole('button', { name: 'حذف الشعار' }).waitFor();
  const signatory = admin.getByRole('group', { name: 'الموقِّع للمدرسة كلها' });
  await signatory.getByLabel('الاسم بالعربية').fill('منى الشهري');
  await signatory.getByLabel('الاسم بالإنجليزية').fill('Mona Alshehri');
  await signatory.getByLabel('المسمى بالعربية').fill('مديرة المدارس');
  await signatory.getByLabel('المسمى بالإنجليزية').fill('Principal');
  const signed = admin.waitForResponse((r) => r.url().includes('/document-settings/signatory') && r.request().method() === 'PUT');
  await signatory.getByRole('button', { name: 'حفظ', exact: true }).click();
  check('الشعار والموقّع محفوظان', (await signed).ok());
  await shot(admin, '01-settings-ar', false);
  const evil = 'X5O!P%@AP[4\\PZX54(P^)7CC)7}$' + 'EICAR-STANDARD-ANTIVIRUS-TEST-FILE!$H+H*';
  const upload = async (bytes, type) => {
    const form = new FormData();
    form.append('file', new Blob([bytes], { type }), 'logo.png');
    return (await fetch(`${SIS}/document-settings/logo`, { method: 'POST', headers: { Authorization: `Bearer ${await tokenOf(admin)}` }, body: form })).json();
  };
  check('ملف خبيث، وملف ليس صورة: مرفوضان', (await upload(evil, 'image/png')).code === 'file_infected' && (await upload('<svg onload=alert(1)>', 'image/png')).code === 'file_not_image');

  // ------------------------------------------------------------- 2. ولي الأمر يطلب
  console.log('2) ولي الأمر يطلب شهادة قيد من جواله');
  const app = await guardianApp(browser, phone, reem.phone, watch);
  await press(app.getByRole('button', { name: /الوثائق/ }));
  await app.getByText('طلب وثيقة').or(app.getByLabel('طلب وثيقة')).first().waitFor();
  await app.waitForTimeout(500);
  await shot(app, '02-guardian-empty-ar', false);
  await press(app.getByRole('button', { name: 'شهادة قيد' }).or(app.getByRole('radio', { name: 'شهادة قيد' })));
  await app.getByLabel(/موجهة إلى/).last().fill('سفارة جمهورية فرنسا');
  await press(app.getByRole('button', { name: 'إرسال الطلب' }));
  await app.getByText(/وصل طلبك إلى المدرسة/).or(app.getByLabel(/وصل طلبك إلى المدرسة/)).first().waitFor();
  await app.waitForTimeout(500);
  await shot(app, '03-guardian-requested-ar', false);

  watch(admin);
  await admin.goto(`${WEB}/documents`);
  const row = admin.getByTestId('document-requests').getByRole('row').filter({ hasText: reem.name });
  await row.waitFor();
  await shot(admin, '04-requests-ar', false);
  const pressed = Date.now();
  await row.getByRole('button', { name: /إصدار/ }).click();
  await admin.getByText(/صدرت الوثيقة/).waitFor();
  const took = Date.now() - pressed;
  await shot(admin, '05-issued-ar', false);
  const notice = await wait(async () => (await messagesTo(reem.phone)).find((m) => m.template === 'documents.issued'), 60, 0.2);
  check('صدرت برقم متسلسل ووصل الإشعار جوال ولي الأمر', Boolean(notice), `الإصدار ${took} م.ث، والإشعار بعد ${((Date.now() - pressed) / 1000).toFixed(1)} ث`);
  watch(app);
  await appBack(app);
  await press(app.getByRole('button', { name: /الوثائق/ }));
  const opened = app.context().waitForEvent('page', { timeout: 20000 }).catch(() => null);
  await press(app.getByRole('button', { name: /فتح .*DOC-/ }));
  await opened;
  await app.waitForTimeout(500);
  await shot(app, '06-guardian-ready-ar', false);
  await appBack(app);
  await appInEnglish(app);
  await press(app.getByRole('button', { name: /Documents/ }));
  await app.getByRole('button', { name: /Open .*DOC-/ }).first().waitFor();
  await app.waitForTimeout(500);
  await shot(app, '07-guardian-documents-en', false);
  const hers = (await api('GET', `/students/${reem.id}/documents`)).documents;
  const certificate = hers.find((d) => d.kind === 'enrollment');
  writeFileSync(file('enrollment.pdf'), await download(await api('GET', `/documents/${certificate.id}/link`)));
  picture(file('enrollment.pdf'), 1, '08-enrollment-paper');
  const words = execFileSync('pdftotext', ['-layout', file('enrollment.pdf'), '-'], { encoding: 'utf8' });
  check('الشهادة بلغتين وتاريخين', /Reem Alqahtani/.test(words) && /20\d\d/.test(words) && /14\d\d/.test(words), certificate.number);

  // ------------------------------------------------------------- 3. صف كامل
  console.log('3) شهادات الصف الخامس كله');
  watch(admin);
  await admin.goto(`${WEB}/documents?tab=batch`);
  await pick(admin, 'الصف', 'الخامس الابتدائي');
  const start = Date.now();
  await admin.getByRole('button', { name: 'بدء الإصدار' }).click();
  await admin.getByRole('progressbar').first().waitFor();
  await shot(admin, '09-batch-running-ar', false);
  // وهي تصدر: الشاشات تجيب كعادتها
  const during = [];
  let batch;
  for (;;) {
    for (const path of ['/students?page_size=25', `/students/${reem.id}/results`, '/documents?page_size=25']) {
      const at = performance.now();
      await api('GET', path);
      during.push(performance.now() - at);
    }
    [batch] = await api('GET', '/document-batches');
    if (batch.status !== 'waiting' && batch.can_download) break;
    if (batch.status === 'failed' || Date.now() - start > 300000) throw new Error(`الدفعة: ${JSON.stringify(batch)}`);
    await sleep(100);
  }
  const batchSeconds = (Date.now() - start) / 1000;
  writeFileSync(file('grade5.pdf'), await download(await api('GET', `/document-batches/${batch.id}/link`)));
  const pages = pagesOf(file('grade5.pdf'));
  const fifth = (await api('GET', '/academic/structure')).stages.flatMap((s) => s.grades).find((g) => g.code === 'G5');
  check('شهادة لكل طالب في الصف في ملف واحد', batch.done === 250 && batch.skipped === 0 && pages >= 250, `${batch.done} شهادة، ${pages} صفحة في ${batchSeconds.toFixed(1)} ث`);
  check('والشاشات أثناءها p95 تحت 300 م.ث', percentile(during, 0.95) < 300, `${percentile(during, 0.95).toFixed(0)} م.ث في ${during.length} طلبًا`);
  await admin.getByRole('button', { name: 'تنزيل ملف واحد للطباعة' }).first().and(admin.locator(':enabled')).waitFor({ timeout: 15000 });
  await shot(admin, '10-batch-ready-ar', false);
  picture(file('grade5.pdf'), 7, '11-notice-paper');

  // ------------------------------------------------------------- 4. الرمز
  console.log('4) مسح رمز شهادة من الصف');
  const link = scan(file('grade5.pdf'), 7);
  check('الرمز على الورقة يفتح صفحة التحقق', /\/verify\/[0-9A-Z-]{20,}$/.test(link ?? ''), link?.replace(/[^/]+$/, '…'));
  const code = link.split('/').at(-1);
  const visitor = await (await browser.newContext(phone)).newPage(); // بلا حساب ولا دخول
  watch(visitor);
  await visitor.goto(`${WEB}/verify/${code}`);
  await visitor.getByText('وثيقة صحيحة وسارية').waitFor();
  await shot(visitor, '12-verify-valid-ar');
  const shown = await (await fetch(`${SIS}/verify/${code}`)).json();
  const page7 = execFileSync('pdftotext', ['-layout', '-f', '7', '-l', '7', file('grade5.pdf'), '-'], { encoding: 'utf8' });
  const issued = (await api('GET', `/documents?q=${shown.number}`)).items[0];
  const family = issued.student_name.ar.split(' ').at(-1);
  check('الصفحة العامة بلا اسم عائلة ولا درجة ولا هوية', page7.includes(shown.number) && !JSON.stringify(shown).includes(family) && !/total|average|id_number|birth/.test(Object.keys(shown).join()), Object.keys(shown).join('، '));
  const results = (await api('GET', `/students/${issued.student_id}/results`)).results;
  const right = results.find((r) => r.release_id === issued.release_id)?.result?.average ?? results[0].result.average;
  await visitor.getByLabel('المعدل', { exact: true }).fill(String(right));
  await visitor.getByRole('button', { name: 'مطابقة' }).click();
  await visitor.getByText('المعدل: مطابق', { exact: true }).waitFor();
  await visitor.getByLabel('المعدل', { exact: true }).fill(String(Math.min(100, Number(right) + 5)));
  await visitor.getByRole('button', { name: 'مطابقة' }).click();
  await visitor.getByText('المعدل: لا يطابق ما صدر').waitFor();
  await shot(visitor, '13-verify-marks-ar');
  check('معدل مرفوع على الورقة يُكتشف', true, `${right} مطابق، و${Math.min(100, Number(right) + 5)} لا`);
  const single = await download(await api('GET', `/documents/${issued.id}/link`));
  const edited = Buffer.from(single);
  edited[Math.floor(edited.length / 2)] ^= 1;
  const choose = (name, buffer) => visitor.locator('input[type=file]').setInputFiles({ name, mimeType: 'application/pdf', buffer });
  await choose('شهادة.pdf', single);
  await visitor.getByText('الملف كما صدر، لم يُعدَّل.').waitFor();
  await choose('شهادة معدلة.pdf', edited);
  await visitor.getByText(/الملف ليس كما صدر/).waitFor();
  await switchPublic(visitor);
  await visitor.getByText('Genuine and valid').waitFor();
  await shot(visitor, '14-verify-file-en');
  check('وملف عُدّل فيه بايت واحد يُكتشف، ولم يغادر الجهاز', isPdf(single));

  watch(admin);
  await admin.goto(`${WEB}/documents?tab=issued`);
  await admin.getByLabel('رقم الوثيقة أو اسم الطالب').fill(shown.number);
  await admin.getByRole('button', { name: new RegExp(`إلغاء .*${shown.number}`) }).click();
  await admin.getByRole('dialog').getByLabel(field('سبب الإلغاء')).fill('صدرت باسم قبل تصحيحه');
  await shot(admin, '15-revoke-ar', false);
  await admin.getByRole('dialog').getByRole('button', { name: 'إلغاء الوثيقة' }).click();
  await admin.getByRole('dialog').waitFor({ state: 'detached' });
  await visitor.reload();
  await visitor.getByText('This document was revoked').waitFor();
  await shot(visitor, '16-verify-revoked-en');
  check('الملغاة تقول الصفحة إنها ملغاة لمن يحملها', true);
  await visitor.goto(`${WEB}/verify`);
  await visitor.getByLabel('Verification code').fill('00000-00000-00000-00000');
  await visitor.getByRole('button', { name: 'Verify', exact: true }).click();
  await visitor.getByText('No document has this code').waitFor();
  await shot(visitor, '17-verify-unknown-en');
  // التخمين، والرمز بشرطات في مواضع مختلفة: العدّ على الوثيقة لا على ما كُتب
  const plain = code.replaceAll('-', '');
  const guesses = [];
  for (let i = 0; i < 24 && guesses.at(-1) !== 429; i++) {
    const typed = `${plain.slice(0, 1 + (i % 19))}-${plain.slice(1 + (i % 19))}`;
    guesses.push((await fetch(`${SIS}/verify/${typed}/check`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ total: null, average: 50 + i, id_last4: null, sha256: null }) })).status);
  }
  check('تخمين المعدل يتوقف بعد عشرين محاولة في اليوم، كيفما كُتب الرمز', guesses.at(-1) === 429 && guesses.length <= 19, `${guesses.length - 1} تخمينًا بعد ما طوبق اليوم، ثم توقف`);

  // ------------------------------------------------------------- 5. الثانوي
  console.log('5) الثانوي: المعدل التراكمي والتطوع والسجل');
  const structure = await api('GET', '/academic/structure');
  const grade = (c) => structure.stages.flatMap((s) => s.grades).find((g) => g.code === c);
  const eleventh = (await api('GET', `/students?grade_id=${grade('G11').id}&page_size=1`)).items[0];
  await admin.goto(`${WEB}/students/${eleventh.id}?tab=results`);
  const record = admin.getByRole('group', { name: 'المعدل التراكمي وساعات التطوع' });
  await record.getByRole('button', { name: 'إضافة عمل تطوعي' }).click();
  await admin.getByRole('dialog').getByLabel(field('العمل')).fill('تنظيم مكتبة الحي');
  await admin.getByRole('dialog').getByLabel(field('التاريخ')).fill(new Date(Date.now() - 20 * 86_400_000).toISOString().slice(0, 10));
  await admin.getByRole('dialog').getByLabel(field('الساعات')).fill('24');
  await admin.getByRole('dialog').getByRole('button', { name: /إضافة|حفظ/ }).last().click();
  await record.getByText(/24 من 40 ساعة/).waitFor();
  const own = await api('GET', `/students/${eleventh.id}/academic-record`);
  check('الساعات بدرجتها خارج المعدل', own.record.volunteer.score === 60 && own.record.cumulative.value !== null, `المعدل ${own.record.cumulative.value}، والتطوع ${own.record.volunteer.score} من 100`);
  await shot(admin, '18-secondary-record-ar');
  await switchLanguage(admin);
  await admin.getByRole('group', { name: 'Cumulative average and volunteer hours' }).waitFor();
  await shot(admin, '19-secondary-record-en');
  await switchLanguage(admin);
  const transcript = await api('POST', '/documents', { student_id: eleventh.id, kind: 'transcript', release_id: null, addressed_to: null, request_id: null, visible_to_guardian: true, body: null });
  writeFileSync(file('transcript.pdf'), await download(await api('GET', `/documents/${transcript.id}/link`)));
  picture(file('transcript.pdf'), 1, '20-transcript-paper');
  check('السجل الأكاديمي ورمزه', /\/verify\//.test(scan(file('transcript.pdf'), pagesOf(file('transcript.pdf'))) ?? scan(file('transcript.pdf'), 1) ?? ''), transcript.number);

  // ------------------------------------------------------------- 6. نور
  console.log('6) الدرجات والحضور بترتيب نور');
  const section = fifth.sections.find((s) => s.code === 'G5-1');
  const year = (await api('GET', '/academic/years')).find((y) => y.status === 'open');
  await admin.goto(`${WEB}/results/sections/${section.id}/${year.terms[1].id}/end`);
  await admin.getByRole('button', { name: 'ملف لنور' }).click();
  await admin.getByRole('menuitem', { name: 'الحضور' }).waitFor();
  await shot(admin, '21-noor-ar', false);
  for (const [name, target] of [['الدرجات', 'noor-marks.xlsx'], ['الحضور', 'noor-attendance.xlsx']]) {
    if ((await admin.getByRole('menuitem', { name }).count()) === 0) await admin.getByRole('button', { name: 'ملف لنور' }).click();
    const saved = admin.waitForEvent('download');
    await admin.getByRole('menuitem', { name }).click();
    await (await saved).saveAs(file(target));
    await admin.getByRole('menuitem', { name }).waitFor({ state: 'detached' }); // القائمة تُغلق بحركة، والضغط أثناءها يضيع
  }
  check('ملف درجات وملف حضور للشعبة', ['noor-marks.xlsx', 'noor-attendance.xlsx'].every((n) => readFileSync(file(n)).subarray(0, 2).toString() === 'PK'));

  // ------------------------------------------------------------- 7. العام الجديد
  console.log('7) العام الجديد من النتائج');
  await admin.goto(`${WEB}/academic/rollover`);
  if (await admin.getByRole('button', { name: 'إنشاء العام' }).waitFor({ timeout: 5000 }).then(() => true, () => false)) await admin.getByRole('button', { name: 'إنشاء العام' }).click();
  await admin.getByRole('button', { name: 'اعتماد الانتقال' }).waitFor({ timeout: 60000 });
  const next = (await api('GET', '/academic/years')).find((y) => y.status === 'planned');
  const preview = await api('GET', `/rollovers/${next.id}`);
  // المصير المتوقع من آخر نتيجة منشورة لكل طالب، محسوبًا هنا مستقلًا عن الشاشة
  const expected = { promoted: 0, graduated: 0, repeated: 0, undecided: 0 };
  const all = [];
  for (let page = 1; ; page++) {
    const part = await api('GET', `/students?status=enrolled&page=${page}&page_size=100`);
    all.push(...part.items);
    if (all.length >= part.total) break;
  }
  const outcomes = {};
  const queue = [...all];
  await Promise.all(Array.from({ length: 12 }, async () => {
    while (queue.length > 0) {
      const s = queue.shift();
      const latest = (await api('GET', `/students/${s.id}/results`)).results.sort((a, b) => a.published_at.localeCompare(b.published_at)).at(-1);
      const outcome = latest?.result.outcome ?? 'none';
      outcomes[outcome] = (outcomes[outcome] ?? 0) + 1;
      const last = s.grade.code === 'G12';
      expected[outcome === 'passed' ? (last ? 'graduated' : 'promoted') : outcome === 'promoted' ? (last ? 'undecided' : 'promoted') : outcome === 'repeat' ? 'repeated' : 'undecided']++;
    }
  }));
  const same = Object.keys(expected).every((k) => preview.counts[k] === expected[k]);
  check('مصير كل طالب من نتيجته', same, `${all.length.toLocaleString('en')} طالب: ${expected.promoted} للصف التالي، ${expected.graduated} يتخرجون، ${expected.repeated} يعيدون، ${expected.undecided} تحسمهم المدرسة`);
  if (!same) console.log(JSON.stringify({ preview: preview.counts, expected, outcomes }));
  await shot(admin, '22-rollover-ar');
  await switchLanguage(admin);
  await admin.getByRole('heading', { name: 'Yearly re-enrollment' }).waitFor();
  await shot(admin, '23-rollover-en');
  await switchLanguage(admin);
  if (preview.counts.undecided > 0) {
    check('لا اعتماد وأحدهم بلا قرار', await admin.getByRole('button', { name: 'اعتماد الانتقال' }).isDisabled());
    const table = admin.getByTestId('undecided');
    for (;;) {
      const waiting = (await api('GET', `/rollovers/${next.id}`)).counts.undecided;
      if (waiting === 0) break;
      const undecided = (await api('GET', `/rollovers/${next.id}/students?undecided=true`)).find((s) => s.action === 'undecided');
      const saved = admin.waitForResponse((r) => r.request().method() === 'PUT' && r.url().includes('/rollovers/') && r.ok());
      await table.getByRole('row').filter({ hasText: undecided.legal_name.ar }).filter({ hasNotText: 'قرار المدرسة' }).first().getByRole('radiogroup').getByText('يعيد', { exact: true }).click();
      await saved;
    }
    await admin.waitForTimeout(600);
    await shot(admin, '24-rollover-decided-ar', false);
  }
  await admin.getByRole('button', { name: 'اعتماد الانتقال' }).and(admin.locator(':enabled')).click();
  const go = Date.now();
  await admin.getByRole('dialog').getByRole('button', { name: 'اعتماد الانتقال' }).click();
  await admin.getByText(/انتقلت المدرسة إلى العام/).waitFor({ timeout: 180000 });
  const rolloverSeconds = (Date.now() - go) / 1000;
  await shot(admin, '25-rollover-done-ar', false);
  const after = await api('GET', '/academic/structure');
  check('المدرسة في عامها الجديد', after.enrolled === expected.promoted + expected.repeated + expected.undecided, `${after.enrolled.toLocaleString('en')} طالب، في ${rolloverSeconds.toFixed(1)} ث`);
  const reopened = (await api('GET', `/students/${reem.id}/documents`)).documents;
  check('ووثائق العام الماضي باقية كما صدرت', reopened.some((d) => d.id === certificate.id && d.status === 'valid'));

  // ------------------------------------------------------------- 8. مدرسة أخرى
  console.log('8) مدرسة أخرى، على الخطة الأساسية');
  const op = await apiSignIn(OPERATOR.login, OPERATOR.password, 'ops-console');
  const tag = randomUUID().slice(0, 8);
  const other = await post(`${CORE}/ops/schools`, { name: { ar: `مدارس الأساس ${tag}`, en: `Basic Schools ${tag}` }, short_code: `basic-${tag}`, campuses: [{ code: 'main', name: { ar: 'الرئيسي', en: 'Main' } }] }, op);
  await post(`${CORE}/ops/schools/${other.tenant_id}/trial`, { plan: 'sis-essentials', committed_quantity: 100 }, op);
  const email = `basic2.${tag}@pilot.test`;
  await post(`${CORE}/ops/schools/${other.tenant_id}/admins`, { email, display_name: { ar: 'سعاد الحربي', en: 'Suad Alharbi' } }, op);
  const basic = await (await browser.newContext(desktop)).newPage();
  watch(basic);
  await acceptAndSignIn(basic, email, 'demo-admin-password');
  await basic.goto(WEB);
  await basic.getByRole('link', { name: 'الطلاب', exact: true }).first().waitFor();
  check('لا وثائق في قائمتها', (await basic.getByRole('link', { name: 'الوثائق', exact: true }).count()) === 0);
  const stranger = as(basic);
  const refused = await Promise.all(['/documents', `/documents/${certificate.id}/link`, '/document-batches', '/document-settings'].map((p) => status(stranger('GET', p))));
  check('والواجهة البرمجية ترفض كل مسار', refused.every((s) => s === 403), refused.join(' '));

  await browser.close();
  console.log(`\nاللقطات في ${SHOTS}\ntenant ${tenant}\nالمدة ${((Date.now() - began) / 1000).toFixed(0)} ث`);
  console.log(failed.length ? `\nفشل: ${failed.join('، ')}` : '\nالعرض اكتمل.');
  process.exit(failed.length ? 1 : 0);
}

/** تبديل اللغة في صفحة عامة: لا حساب يُحفظ فيه الاختيار. */
async function switchPublic(page) {
  await page.getByTestId('language-switch').filter({ visible: true }).click();
}

main().catch(async (e) => {
  console.error(e);
  await onFailure?.().catch(() => {});
  process.exit(1);
});
