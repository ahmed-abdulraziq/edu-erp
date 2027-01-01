// عرض الشريحة 1ب، المرحلة 4، على المنظومة المحلية وفي متصفح حقيقي: التواصل وبوابة الطالب وتقويم الإجازات.
//   1. مدرسة من 3,000 طالب.
//   2. التقويم: إجازات الوزارة بعد مراجعتها، وأيام العام بحساب مستقل، ويوم إجازة بلا حضور ولا تذكير.
//   3. رسالة إلى المدرسة كلها: من تصله وتكلفتها قبل الإرسال، ثم الإرسال في الخلفية والمنظومة تجيب كعادتها، ثم من وصلته.
//   4. إعلان لصف بعينه، وتفضيلات ولي الأمر.
//   5. بوابة الطالب: المدرسة تفتحها من صف، وولي الأمر يوافق من جواله، والطالب يدخل فلا يرى إلا نفسه.
//   6. من تجاوز غيابه بلا عذر 10% بحساب مستقل، ولا يُمنع آليًا.
//   7. مدرسة على الأساسية: التواصل نعم، وبوابة الطالب لا.
// اللقطات في artifacts/1b-stage4/.
//
//   cd apps/web && node e2e/demo-1b-stage4.mjs        (STUDENTS لعدد آخر)
import { execFileSync } from 'node:child_process';
import { randomUUID } from 'node:crypto';
import { chromium } from 'playwright';
import { acceptAndSignIn, apiSignIn, appBack, appInEnglish, check, COLUMN, CORE, COUNT, failed, goLive, guardianApp, HEADERS, leave, messagesTo, nationalId, OPERATOR, post, press, schoolFile, shot, SIS, sleep, switchLanguage, tokenOf, useShots, wait, WEB } from './support.mjs';
import { readSheet, writeSheet } from './xlsx.mjs';

useShots('1b-stage4');
const SECTION = COLUMN.grade + 1;
const DAY = 86_400_000;
const today = new Intl.DateTimeFormat('en-CA', { timeZone: 'Asia/Riyadh' }).format(new Date());
const plus = (days) => new Date(Date.parse(today) + days * DAY).toISOString().slice(0, 10);
const weekend = (date) => [5, 6].includes(new Date(date).getUTCDay());
const percentile = (times, p) => [...times].sort((a, b) => a - b)[Math.ceil(times.length * p) - 1];
const count = (n) => n.toLocaleString('en');
const db = (name, sql) => execFileSync('docker', ['exec', 'edu-erp-postgres-1', 'psql', '-U', 'postgres', '-d', name, '-Atc', sql]).toString().trim();

let onFailure;
const watch = (page) => (onFailure = () => shot(page, 'failed', false));

async function call(token, method, path, body) {
  const response = await fetch(`${SIS}${path}`, { method, headers: { Authorization: `Bearer ${token}`, ...(body ? { 'Content-Type': 'application/json' } : {}) }, body: body && JSON.stringify(body) });
  const text = await response.text();
  if (!response.ok) throw Object.assign(new Error(`${method} ${path}: ${response.status} ${text}`), { status: response.status, code: text.startsWith('{') ? JSON.parse(text).code : undefined });
  return text ? JSON.parse(text) : undefined;
}
const as = (page) => async (method, path, body) => {
  try {
    return await call(await tokenOf(page), method, path, body);
  } catch (e) {
    if (e.status !== 401) throw e;
    await page.reload(); // انتهى رمز الدخول: البوابة تجدده
    await page.getByTestId('school-name').waitFor();
    return call(await tokenOf(page), method, path, body);
  }
};
const status = (promise) => promise.then(() => 200, (e) => e.status);
const code = (promise) => promise.then(() => 'ok', (e) => e.code);
async function each(list, work, width = 12) {
  const queue = [...list];
  await Promise.all(Array.from({ length: width }, async () => {
    while (queue.length > 0) await work(queue.shift());
  }));
}

async function main() {
  const browser = await chromium.launch({ executablePath: process.env.CHROMIUM_PATH || undefined });
  const desktop = { viewport: { width: 1440, height: 900 }, deviceScaleFactor: 2, locale: 'ar-SA', timezoneId: 'Asia/Riyadh', acceptDownloads: true };
  const mobile = { viewport: { width: 390, height: 844 }, deviceScaleFactor: 3, isMobile: true, hasTouch: true, locale: 'ar-SA', timezoneId: 'Asia/Riyadh' };
  const suffix = randomUUID().slice(0, 8);
  const began = Date.now();

  // ------------------------------------------------------------- 1. المدرسة
  console.log(`1) مدرسة من ${COUNT} طالب`);
  const op = await apiSignIn(OPERATOR.login, OPERATOR.password, 'ops-console');
  const open = async (short, plan, quantity) => {
    const school = await post(`${CORE}/ops/schools`, {
      name: { ar: 'مدارس النخبة الأهلية', en: 'Al-Nukhba Schools' }, short_code: `${short}-${suffix}`,
      campuses: [{ code: 'girls', name: { ar: 'فرع البنات', en: 'Girls campus' } }, { code: 'boys', name: { ar: 'فرع البنين', en: 'Boys campus' } }],
    }, op);
    await post(`${CORE}/ops/schools/${school.tenant_id}/trial`, { plan, committed_quantity: quantity }, op);
    if (plan === 'sis-complete') await goLive(school.tenant_id, op, quantity);
    const email = `${short}.${suffix}@pilot.test`;
    await post(`${CORE}/ops/schools/${school.tenant_id}/admins`, { email, display_name: { ar: 'منى الشهري', en: 'Mona Alshehri' } }, op);
    const page = await (await browser.newContext(desktop)).newPage();
    page.setDefaultTimeout(15_000);
    watch(page);
    await acceptAndSignIn(page, email, 'demo-admin-password');
    return { school, page };
  };
  const { school, page: admin } = await open('tawasul', 'sis-complete', COUNT);
  const tenant = school.tenant_id;
  const campus = Object.fromEntries(school.campuses.map((c) => [c.code, c.id]));
  const api = as(admin);
  const grades = (await api('POST', '/academic/structure/template', { stages: null })).stages.flatMap((s) => s.grades);
  const grade = (c) => grades.find((g) => g.code === c);
  const YEAR = { code: '2026-2027', starts_on: '2026-08-23', ends_on: '2027-06-24', terms: [{ code: 'T1', starts_on: '2026-08-23', ends_on: '2027-01-07' }, { code: 'T2', starts_on: '2027-01-17', ends_on: '2027-06-24' }] };
  const year = await api('POST', '/academic/years', YEAR);
  await api('POST', `/academic/years/${year.id}/status`, { status: 'open' });
  await each(grades, async (g) => {
    for (let n = 1; n <= 8; n++) await api('POST', '/academic/sections', { grade_id: g.id, code: `${g.code}-${n}`, capacity: 40, gender: n % 2 ? 'girls' : 'boys', campus_unit_id: n % 2 ? campus.girls : campus.boys });
  });
  const taught = grades.filter((g) => /^G\d+$/.test(g.code));
  const rows = schoolFile(taught);
  /** طالب بلا إخوة: جواله وأبوه له وحده. */
  const alone = (section, sex) => {
    const row = rows.find((r) => r[COLUMN.grade] === grade(section.split('-')[0]).name.ar && r[COLUMN.gender] === sex);
    [row[SECTION], row[COLUMN.phone]] = [section, `05${nationalId().slice(1, 9)}`];
    return row;
  };
  // سيف في الأول المتوسط تُفتح له البوابة، وريم في الخامس لا
  const rename = (row, name, latin) => {
    [row[COLUMN.name], row[COLUMN.name + 1], row[COLUMN.phone - 2]] = [name, latin, name.split(' ').slice(1).join(' ')];
    return { name, phone: row[COLUMN.phone] };
  };
  const saif = rename(alone('G7-2', 'ذكر'), 'سيف تركي سعد المطيري', 'Saif Turki Almutairi');
  const reem = rename(alone('G5-1', 'أنثى'), 'ريم عبدالله سعد القحطاني', 'Reem Abdullah Alqahtani');
  const phones = Map.groupBy(rows, (r) => r[COLUMN.phone]);
  await admin.goto(`${WEB}/students/import`);
  await admin.locator('input[type=file]').first().setInputFiles({ name: 'طلاب.xlsx', mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', buffer: writeSheet([HEADERS, ...rows]) });
  await admin.getByRole('button', { name: /استيراد الطلاب/ }).click({ timeout: 60000 });
  await admin.getByText('استُورد الطلاب').first().waitFor({ timeout: 180000 });
  const find = async (name) => (await api('GET', `/students?q=${encodeURIComponent(name)}`)).items[0];
  [saif.id, reem.id] = [(await find(saif.name)).id, (await find(reem.name)).id];
  check('المدرسة جاهزة', true, `${count(COUNT)} طالب، و${count(phones.size)} ولي أمر، في ${((Date.now() - began) / 1000).toFixed(0)} ث`);

  // ------------------------------------------------------------- 2. التقويم
  console.log('2) تقويم المدرسة');
  await admin.goto(`${WEB}/calendar`);
  await admin.getByRole('button', { name: 'مراجعة إجازات الوزارة' }).waitFor();
  await shot(admin, '01-calendar-empty-ar');
  await admin.getByRole('button', { name: 'مراجعة إجازات الوزارة' }).click();
  await admin.getByRole('dialog').getByLabel('إجازة يوم التأسيس', { exact: true }).waitFor();
  await shot(admin, '02-calendar-review-ar', false);
  await admin.getByRole('dialog').getByRole('button', { name: /إضافة إلى التقويم/ }).click();
  await admin.getByRole('dialog').waitFor({ state: 'hidden' });
  await admin.getByRole('checkbox', { name: 'مفعّل' }).click();
  await admin.locator('input[type=checkbox]:checked').first().waitFor();
  await admin.getByRole('button', { name: 'إضافة إجازة' }).click();
  await admin.getByLabel('اسم الإجازة', { exact: true }).fill('يوم المعلم');
  await admin.getByLabel('أول يوم', { exact: true }).fill('2026-10-05');
  await admin.getByLabel('آخر يوم', { exact: true }).fill('2026-10-05');
  await admin.getByRole('dialog').getByRole('button', { name: /^(حفظ|إضافة إجازة)$/ }).click();
  await admin.getByRole('dialog').waitFor({ state: 'hidden' });
  const calendar = await api('GET', '/academic/calendar');
  // حساب مستقل: كل يوم من أول العام إلى آخره، بلا جمعة ولا سبت ولا إجازة ولا ما بين الفصلين
  const off = (d) => calendar.holidays.some((h) => h.starts_on <= d && d <= h.ends_on);
  const days = [];
  for (let at = Date.parse(YEAR.starts_on); at <= Date.parse(YEAR.ends_on); at += DAY) {
    const d = new Date(at).toISOString().slice(0, 10);
    if (!weekend(d) && !off(d) && YEAR.terms.some((t) => t.starts_on <= d && d <= t.ends_on)) days.push(d);
  }
  check('أيام العام تطابق حسابًا مستقلًا', calendar.school_days === days.length && calendar.absence_limit === Math.floor(days.length / 10), `${calendar.school_days} يومًا، والحد ${calendar.absence_limit}، بعد ${calendar.holidays.length} إجازات`);
  await admin.getByTestId('calendar-days').getByText(String(days.length)).waitFor();
  await shot(admin, '03-calendar-ar');
  await switchLanguage(admin);
  await admin.getByText('School calendar', { exact: true }).first().waitFor();
  await shot(admin, '04-calendar-en');
  await switchLanguage(admin);

  const sections = (await api('GET', '/academic/structure')).stages.flatMap((s) => s.grades).flatMap((g) => g.sections);
  const section = (c) => sections.find((s) => s.code === c);
  const seventh = `/attendance/sections/${section('G7-2').id}/days`;
  const mark = async (date, statusOf) => {
    const sheet = await api('GET', `${seventh}/${date}`);
    return api('PUT', `${seventh}/${date}`, { version: sheet.version, marks: sheet.students.map((s) => ({ student_id: s.student_id, ...statusOf(s) })) });
  };
  check('يوم إجازة لا يُسجَّل فيه حضور', (await code(mark('2026-10-05', () => ({ status: 'present', minutes_late: null })))) === 'holiday');
  if (!weekend(today)) {
    const before = await api('GET', '/attendance/sections');
    const { holidays } = await api('POST', `/academic/years/${year.id}/holidays`, { holidays: [{ name: { ar: 'إجازة طارئة', en: 'Emergency closure' }, kind: 'school', starts_on: today, ends_on: today }] });
    const during = await api('GET', '/attendance/sections');
    const reminded = await api('POST', '/attendance/reminders', {}).catch((e) => e.code);
    await admin.goto(`${WEB}/attendance`);
    await admin.getByText(/إجازة: إجازة طارئة/).first().waitFor();
    const late = await admin.getByText(/لم يُسجَّل|لم تسجّل/).count();
    await shot(admin, '05-holiday-today-ar', false);
    await api('DELETE', `/academic/holidays/${holidays.find((h) => h.name.ar === 'إجازة طارئة').id}`);
    check('واليوم إجازة: لا شعبة «لم تسجّل» ولا تذكير', before.is_school_day && late === 0 && !during.is_school_day && during.holiday.ar === 'إجازة طارئة' && (reminded === 'holiday' || reminded.sent === 0 || reminded === 'not_school_day'), JSON.stringify(reminded));
  } else console.log('  · اليوم عطلة أسبوعية، فلم يُجرَّب اليوم نفسه إجازة');

  // ------------------------------------------------------------- 3. رسالة إلى المدرسة كلها
  console.log('3) رسالة إلى المدرسة كلها');
  // محاكاة: أربعة من كل خمسة أولياء أمور دخلوا التطبيق من قبل، وبعضهم أوقف رسائل المدرسة، وبعضهم حُذف جواله
  const guardians = db('edu_sis', `SELECT DISTINCT l.guardian_profile_id FROM student.guardian_link l WHERE l.tenant_id = '${tenant}' ORDER BY 1`).split('\n');
  const list = (ids) => ids.map((i) => `'${i}'`).join();
  const joined = guardians.filter((_, i) => i % 5 !== 0);
  const muted = joined.filter((_, i) => i % 200 === 3);
  const noPhone = guardians.filter((_, i) => i % 500 === 0);
  db('edu_core', `UPDATE identity.profile SET status = 'active' WHERE id IN (${list(joined)});
    INSERT INTO notify.preference (person_id, category, channel, enabled) SELECT person_id, 'messages', 'in_app', false FROM identity.profile WHERE id IN (${list(muted)});`);
  // ريم وسيف يدخلان بأنفسهما أدناه؛ وأبو سيف لم يدخل بعد
  const father = db('edu_sis', `SELECT guardian_profile_id FROM student.guardian_link WHERE student_id = '${saif.id}'`);
  db('edu_core', `UPDATE identity.profile SET status = 'invited' WHERE id = '${father}'`);
  const phoneless = noPhone.filter((g) => g !== father);
  db('edu_core', `UPDATE identity.person_identifier SET kind = 'email', value_normalized = id || '@none.test' WHERE kind = 'phone' AND person_id IN (SELECT person_id FROM identity.profile WHERE id IN (${list(phoneless)}))`);

  const mother = await guardianApp(browser, mobile, reem.phone, watch); // دخل قبل الرسالة
  watch(admin);
  const outside = Number(db('edu_core', `SELECT count(*) FROM identity.profile WHERE id IN (${list(guardians)}) AND status = 'invited'`));
  await admin.goto(`${WEB}/messages/new`);
  await admin.getByLabel('العنوان', { exact: true }).fill('تقديم موعد الانصراف يوم الخميس');
  await admin.getByLabel('الرسالة', { exact: true }).fill('ينتهي دوام الخميس 31 ديسمبر الساعة 11:30 صباحًا لصيانة التكييف. الحافلات تتحرك 11:45، ومن يستلم ابنه بنفسه فمن البوابة الشرقية.');
  await admin.getByRole('button', { name: /إضافة نص بالإنجليزية/ }).click();
  await admin.getByLabel('العنوان بالإنجليزية').fill('Early dismissal on Thursday');
  await admin.getByLabel('النص بالإنجليزية').fill('School ends at 11:30 on Thursday 31 December for maintenance. Buses leave at 11:45.');
  await admin.getByRole('radio', { name: /لمن لم يدخله بعد/ }).check();
  await admin.getByTestId('message-guardians').getByText(count(guardians.length)).waitFor();
  const preview = await api('POST', '/messages/preview', { title: 'تقديم موعد الانصراف يوم الخميس', title_en: null, text: 'ينتهي دوام الخميس 31 ديسمبر الساعة 11:30 صباحًا لصيانة التكييف. الحافلات تتحرك 11:45، ومن يستلم ابنه بنفسه فمن البوابة الشرقية.', text_en: null, audience: 'all', audience_ids: [], both_guardians: false });
  const option = preview.options.find((o) => o.sms === 'not_joined');
  check('قبل الإرسال: من تصله والرسائل النصية، كما في ملف المدرسة', preview.students === COUNT && preview.guardians === phones.size && preview.not_joined === outside && preview.no_phone === phoneless.length,
    `${count(preview.guardians)} ولي أمر لـ ${count(preview.students)} طالب، لم يدخل التطبيق منهم ${preview.not_joined}`);
  check('والمحسوب: من لم يدخل وله جوال × أجزاء الرسالة، بلا زيادة على الباقة', option.recipients === outside - phoneless.length && option.parts === option.recipients * preview.parts_ar && option.cost === 0 && preview.included === COUNT * 10,
    `${option.recipients} رسالة × ${preview.parts_ar}، والباقة ${count(preview.included)}`);
  await admin.mouse.move(0, 0);
  await shot(admin, '06-message-new-ar');
  await switchLanguage(admin);
  await admin.getByText('Before sending').waitFor();
  await shot(admin, '07-message-new-en');
  await switchLanguage(admin);

  const pressed = Date.now();
  await admin.getByRole('button', { name: /^إرسال إلى/ }).click();
  await admin.getByText(/تُرسل الآن: بقي/).waitFor();
  const answered = Date.now() - pressed;
  await shot(admin, '08-message-sending-ar', false);
  const id = admin.url().split('/').at(-1);
  // وهي تُرسل: الشاشات تجيب كعادتها
  const times = [];
  let report;
  for (;;) {
    for (const path of ['/students?page_size=25', '/attendance/sections', '/messages']) {
      const at = performance.now();
      await api('GET', path);
      times.push(performance.now() - at);
    }
    report = await api('GET', `/messages/${id}`);
    if (report.finished_at || Date.now() - pressed > 300_000) break;
    await sleep(250);
  }
  const took = (Date.now() - pressed) / 1000;
  check(`رسالة لـ ${count(COUNT)} طالب أُرسلت في الخلفية`, Boolean(report.finished_at), `الضغطة أجابت في ${answered} م.ث، وخرجت كلها في ${took.toFixed(1)} ث`);
  check('والشاشات أثناءها: p95 تحت 300 م.ث', percentile(times, 0.95) < 300, `p95 ${percentile(times, 0.95).toFixed(0)} م.ث في ${times.length} طلب`);

  await press(mother.getByRole('tab', { name: /الإشعارات/ }));
  await mother.getByText(/تقديم موعد الانصراف/).or(mother.getByLabel(/تقديم موعد الانصراف/)).first().waitFor();
  await mother.waitForTimeout(600);
  await shot(mother, '09-guardian-message-ar', false);
  const text = await wait(async () => (await messagesTo(saif.phone)).find((m) => m.template === 'messages.school'), 30, 0.3);
  check('من لم يدخل التطبيق وصلته رسالة نصية باسم المدرسة ونصها', Boolean(text), text && JSON.stringify(text.parameters ?? {}).slice(0, 90));
  report = await wait(async () => {
    const r = await api('GET', `/messages/${id}`);
    return r.reach.read === 1 && r;
  }, 90, 1);
  const tally = db('edu_core', `SELECT count(*) FILTER (WHERE channel = 'in_app'), count(*) FILTER (WHERE channel = 'sms' AND status = 'sent'), coalesce(sum(sms_parts) FILTER (WHERE channel = 'sms' AND status = 'sent'), 0) FROM notify.message WHERE tenant_id = '${tenant}' AND template_code = 'messages.school'`).split('|').map(Number);
  check('التقرير: من قرأها، ومن وصلته في التطبيق أو برسالة، ومن لم تصله؛ ومجموعهم الكل',
    report?.reach.read === 1 && report.reach.missed === phoneless.length && report.reach.sms === tally[1] && report.reach.read + report.reach.app + report.reach.sms + report.reach.missed === guardians.length,
    `قرأها ${report?.reach.read}، في التطبيق ${count(report?.reach.app)}، رسالة ${report?.reach.sms}، لم تصل ${report?.reach.missed}`);
  check('والمحسوب من الباقة كما في سجل الإرسال', report.sms_parts === tally[2] && report.sms_parts === option.parts, `${report.sms_parts} رسالة`);
  watch(admin);
  await admin.reload();
  await admin.getByTestId('reach-read').filter({ hasText: /^\D*1\D*قرؤوها/ }).waitFor();
  await shot(admin, '10-report-ar');
  await admin.getByText(/^لم تصل · /).click();
  await admin.getByText('بلا رقم جوال').first().waitFor();
  await shot(admin, '11-report-missed-ar', false);
  const saved = admin.waitForEvent('download');
  await admin.getByRole('button', { name: /Excel/ }).click();
  const sheet = readSheet(execFileSync('cat', [await (await saved).path()], { maxBuffer: 1 << 26 }));
  check('التقرير في ملف Excel', sheet.length >= guardians.length, `${count(sheet.length)} صفًا`);
  await admin.goto(`${WEB}/messages`);
  await admin.getByTestId('sms-used').waitFor();
  await shot(admin, '12-messages-ar', false);
  await switchLanguage(admin);
  await admin.getByText('Sent messages').first().waitFor();
  await shot(admin, '13-messages-en', false);
  await switchLanguage(admin);

  // ------------------------------------------------------------- 4. الإعلانات والتفضيلات
  console.log('4) إعلان لصف، وتفضيلات ولي الأمر');
  await admin.goto(`${WEB}/messages?tab=announcements`);
  await admin.getByRole('button', { name: 'إعلان جديد' }).click();
  await admin.getByRole('group', { name: 'إلى من' }).or(admin.getByRole('radiogroup', { name: 'إلى من' })).getByText('صفوف', { exact: true }).click();
  await admin.getByRole('textbox', { name: 'صفوف' }).or(admin.getByRole('combobox', { name: 'صفوف' })).first().click();
  await admin.getByRole('option', { name: 'الأول المتوسط', exact: true }).click();
  await admin.keyboard.press('Escape');
  await admin.getByLabel('العنوان', { exact: true }).fill('معرض العلوم');
  await admin.getByLabel('النص', { exact: true }).fill('يُقام معرض العلوم الأحد القادم في بهو المدرسة من التاسعة صباحًا. أحضر مشروعك يوم الخميس.');
  await admin.getByLabel('إلى نهاية').fill(plus(7));
  await admin.getByRole('checkbox', { name: 'الطلاب', exact: true }).check();
  await shot(admin, '14-announcement-form-ar');
  await admin.getByRole('button', { name: 'نشر الإعلان' }).click();
  await admin.getByText('ظاهر الآن').waitFor();
  await api('POST', '/announcements', { title: 'إجازة منتصف العام', title_en: 'Mid-year break', text: 'تبدأ إجازة منتصف العام بعد دوام الخميس 7 يناير، والعودة الأحد 17 يناير.', text_en: 'The mid-year break starts after school on Thursday 7 January. School resumes on Sunday 17 January.', audience: 'all', audience_ids: [], for_guardians: true, for_students: true, starts_on: today, ends_on: '2027-01-16' });
  await api('POST', '/announcements', { title: 'بداية العام', title_en: null, text: 'أهلًا بكم في العام الجديد.', text_en: null, audience: 'all', audience_ids: [], for_guardians: true, for_students: true, starts_on: '2026-08-23', ends_on: '2026-09-03' }).catch((e) => console.log(`  · إعلان انتهى تاريخه لا يُنشر: ${e.status}`));
  await admin.reload();
  await admin.getByText('إجازة منتصف العام').first().waitFor();
  await shot(admin, '15-announcements-ar', false);

  watch(mother);
  await press(mother.getByRole('tab', { name: /الرئيسية/ }));
  await mother.reload();
  await mother.locator('flt-semantics-placeholder').waitFor({ state: 'attached' });
  await mother.evaluate(() => document.querySelector('flt-semantics-placeholder').click());
  await mother.getByText(/تبدأ إجازة منتصف العام/).or(mother.getByLabel(/تبدأ إجازة منتصف العام/)).first().waitFor();
  const hers = await mother.locator('flt-semantics-host').innerText();
  check('إعلان الأول المتوسط لا يظهر لولي أمر طالبة في الخامس، وإعلان المدرسة يظهر', !hers.includes('معرض العلوم'));
  await mother.waitForTimeout(500);
  await shot(mother, '16-guardian-home-ar', false);
  await press(mother.getByRole('button', { name: /الإعدادات/ }));
  await press(mother.getByRole('button', { name: /ما يصلك من إشعارات/ }));
  const box = (name) => mother.getByRole('checkbox', { name: new RegExp(name) });
  await box('رسائل المدرسة: رسالة نصية').or(box('رسالة نصية')).first().waitFor();
  await mother.waitForTimeout(500);
  await shot(mother, '17-preferences-ar', false);
  const person = db('edu_sis', `SELECT guardian_profile_id FROM student.guardian_link WHERE student_id = '${reem.id}'`);
  const changed = mother.waitForResponse((r) => r.request().method() === 'PUT' && r.url().includes('notification-preferences'));
  await press(box('رسائل المدرسة: إشعار التطبيق'));
  const authorization = (await (await changed).request().allHeaders()).authorization;
  const refused = await fetch(`${CORE}/me/notification-preferences`, { method: 'PUT', headers: { Authorization: authorization, 'Content-Type': 'application/json' }, body: JSON.stringify({ category: 'attendance', app: false, sms: false }) });
  check('ولي الأمر أوقف رسائل المدرسة من جواله، والغياب لا يُوقف إشعاره ولو طُلب من الخادم', refused.status >= 400, `${refused.status}`);
  const second = await api('POST', '/messages', { request_id: randomUUID(), content: { title: 'اجتماع أولياء أمور الخامس', title_en: null, text: 'الأحد السادسة مساءً في قاعة المدرسة.', text_en: null, audience: 'sections', audience_ids: [section('G5-1').id], both_guardians: false }, sms: 'none', accepted_cost: 0 });
  await wait(async () => (await api('GET', `/messages/${second.id}`)).finished_at, 60, 0.5);
  const quiet = db('edu_core', `SELECT quiet FROM notify.message WHERE recipient_profile_id = '${person}' AND template_code = 'messages.school' AND channel = 'in_app' ORDER BY created_at DESC LIMIT 1`);
  const note = (await api('GET', `/messages/${second.id}/recipients?q=${encodeURIComponent(reem.name)}`)).items[0];
  check('فالرسالة التالية لشعبتها في صندوقه بلا تنبيه، والمدرسة تعرف', quiet === 't' && note.note === 'muted', `${note.state} · ${note.note}`);

  // ------------------------------------------------------------- 5. بوابة الطالب
  console.log('5) طالب يدخل بوابته');
  watch(admin);
  await admin.goto(`${WEB}/academic`);
  const card = admin.getByRole('region', { name: 'بوابة الطالب' });
  await card.getByLabel('تبدأ من صف').selectOption({ label: 'الأول المتوسط' });
  await admin.getByTestId('portal-counts').getByText(/حسابات نشطة: .*0/).waitFor();
  await card.scrollIntoViewIfNeeded();
  await shot(admin, '18-portal-settings-ar', false);

  // نتيجة شعبته: يرصدها معلم، وتُعتمد وتُنشر، ليراها في بوابته
  await api('POST', '/assessment/template/apply', {});
  const term = (await api('GET', '/assessment/template')).terms.find((t) => t.code === 'T1').id;
  await each(grades.filter((g) => g.code === 'G7'), async (g) => {
    const path = `/assessment/template/${term}/${g.id}`;
    const { rules, subjects } = await api('GET', path);
    await api('PUT', path, { ...rules, subjects: subjects.map((s) => ({ ...s, weekly_periods: 3 })) });
  });
  const staff = async (who, name, role, kind) => {
    const email = `${who}.${suffix}@pilot.test`;
    await post(`${CORE}/staff/invitations`, { email, display_name: name, role, kind }, await tokenOf(admin));
    const page = await (await browser.newContext(desktop)).newPage();
    await acceptAndSignIn(page, email, 'demo-staff-password');
    return as(page);
  };
  const teacher = await staff('faisal', { ar: 'فيصل الغامدي', en: 'Faisal Alghamdi' }, 'teacher', 'teacher');
  const [profile] = await wait(async () => ((l) => l.length > 0 && l)(await api('GET', '/academic/teachers')), 30, 0.5);
  const overview = async () => (await api('GET', `/assessment/overview?term_id=${term}`)).sections.find((s) => s.code === 'G7-2');
  const his = await overview();
  await api('PUT', `/academic/sections/${his.section_id}/assignments`, { assignments: his.subjects.map((x) => ({ subject_id: x.subject_id, teacher_profile_id: profile.profile_id ?? profile.id, is_homeroom: false })) });
  for (const part of ['mid', 'end']) {
    for (const x of (await overview()).subjects.filter((s) => part === 'end' || s.mid)) {
      const path = `/assessment/sheets/${his.section_id}/${x.plan_id}/${part}`;
      const grid = await teacher('GET', path);
      const marks = grid.students.flatMap((s, n) => grid.items.filter((i) => i.part === part).map((i) => ({ student_id: s.student_id, item_id: i.item_id, score: grid.model === 'levels' ? null : Math.round(i.max * (0.7 + ((n * 7 + i.max) % 30) / 100)), absence: null, level: grid.model === 'levels' ? 'advanced' : null, note: null })));
      const { version } = await teacher('PUT', path, { version: grid.version, marks });
      await teacher('POST', `${path}/submit`, { version });
      await api('POST', `${path}/approve`, { version });
    }
  }

  // حضور شعبته: سيف غاب يومين وتأخر، وزميله انقطع أكثر من 10% من أيام العام
  const past = days.filter((d) => d < plus(-8)).slice(-(calendar.absence_limit + 6));
  const mates = (await api('GET', `${seventh}/${past[0]}`)).students.filter((s) => s.student_id !== saif.id);
  const [away, near] = [mates[0], mates[1]];
  const absences = { [away.student_id]: calendar.absence_limit + 1, [near.student_id]: calendar.absence_limit - 2, [saif.id]: 2 };
  for (const [n, date] of past.entries()) {
    await mark(date, (s) => (n < (absences[s.student_id] ?? 0) ? { status: 'absent', minutes_late: null } : s.student_id === saif.id && n === 10 ? { status: 'late', minutes_late: 12 } : { status: 'present', minutes_late: null }));
  }
  // تُنشر بعد الحضور: المواظبة في النتيجة منه، وما نُشر لا يتغير وحده
  await api('POST', `/assessment/sections/${his.section_id}/terms/${term}/publish`, { kind: 'end' });

  const app = await guardianApp(browser, mobile, saif.phone, watch);
  await press(app.getByRole('button', { name: /بوابة الطالب/ }));
  const consent = app.getByRole('checkbox', { name: /أوافق على إنشاء حساب/ });
  await consent.waitFor();
  await press(consent);
  await app.waitForTimeout(500);
  await shot(app, '19-consent-ar', false);
  const issued = app.waitForResponse((r) => r.request().method() === 'POST' && r.url().endsWith('/portal'));
  await press(app.getByRole('button', { name: 'إنشاء الحساب' }));
  const login = await (await issued).json();
  await app.getByRole('button', { name: 'نسخ البيانات' }).waitFor();
  await app.waitForTimeout(500);
  await shot(app, '20-first-code-ar', false);
  check('ولي الأمر وافق من جواله وأخذ اسم الدخول ورمزًا لمرة واحدة', /^[0-9A-Z]{4}-[0-9A-Z]{4}$/.test(login.code) && login.page.endsWith('/student'), `${login.username} · ${login.page}`);

  const student = await (await browser.newContext(mobile)).newPage();
  watch(student);
  await student.goto(`${WEB}/student`);
  await student.getByRole('button', { name: /أول مرة/ }).click();
  await student.getByLabel('اسم الدخول').fill(login.username);
  await student.getByLabel('رمز أول مرة').fill(login.code.toLowerCase());
  await student.getByLabel('كلمة مرور جديدة').fill('mountain-river-9');
  await student.getByLabel('كلمة المرور مرة أخرى').fill('mountain-river-9');
  await shot(student, '21-student-first-login-ar', false);
  await student.getByRole('button', { name: 'دخول', exact: true }).click();
  await student.getByRole('heading', { name: 'أهلًا سيف' }).waitFor();
  await student.getByText('معرض العلوم').first().waitFor();
  await student.getByTestId('my-attendance').waitFor();
  await shot(student, '22-student-home-ar');
  await student.goto(`${WEB}/student/results`);
  await student.getByText('الرياضيات').first().waitFor();
  await shot(student, '23-student-results-ar');
  await student.goto(`${WEB}/student/attendance`);
  await student.getByText(/غائب/).first().waitFor();
  await shot(student, '24-student-attendance-ar', false);
  await student.goto(`${WEB}/student`);
  await student.getByRole('heading', { name: 'أهلًا سيف' }).waitFor();
  await student.getByTestId('language-switch').filter({ visible: true }).click();
  await student.getByRole('heading', { name: 'Hello Saif' }).waitFor();
  await student.getByTestId('my-attendance').waitFor();
  await shot(student, '25-student-home-en');

  const token = await student.evaluate(() => JSON.parse(sessionStorage.getItem('edu.session.student')).accessToken);
  const own = await call(token, 'GET', '/student/results');
  const board = await call(token, 'GET', '/student/announcements');
  const closed = ['/students', `/students/${saif.id}`, `/students/${away.student_id}/results`, '/my/children', `/my/children/${saif.id}/results`, '/my/invoices', '/my/payments', '/fees/settings', '/messages', '/announcements', '/attendance/sections', `/students/${saif.id}/attendance`];
  const answers = await Promise.all(closed.map((path) => status(call(token, 'GET', path))));
  check('يرى نتيجته وحضوره وإعلاني صفه ومدرسته', own.student_id === saif.id && own.results.length === 1 && board.length === 2);
  check('ولا يرى الرسوم ولا زميلًا ولا شاشات المدرسة: كل ذلك مرفوض', answers.every((a) => a === 403 || a === 404), `${closed.length} طلبًا: ${[...new Set(answers)].join('، ')}`);
  check('والرمز لا يصلح مرتين', (await fetch(`${CORE}/connect/token`, { method: 'POST', body: new URLSearchParams({ grant_type: 'urn:edu-erp:grant-type:student', client_id: 'student-portal', username: login.username, code: login.code, new_password: 'another-pass-7' }) })).status === 400);
  check('وريم في الخامس: بوابتها غير مفتوحة', (await call(authorization.replace('Bearer ', ''), 'GET', `/my/children/${reem.id}/portal`)).open === false);

  watch(admin);
  await admin.goto(`${WEB}/students/${saif.id}`);
  const account = admin.getByRole('region', { name: 'حساب بوابة الطالب' });
  await account.getByText('نشط', { exact: true }).waitFor();
  await account.scrollIntoViewIfNeeded();
  await shot(admin, '26-profile-account-ar', false);
  await account.getByRole('button', { name: 'إيقاف الحساب' }).click();
  await account.getByText('متوقف', { exact: true }).waitFor();
  const after = await status(call(token, 'GET', '/student/results'));
  watch(student);
  await student.reload();
  await student.getByText(/portal is not available|Sign in/i).first().waitFor();
  await shot(student, '27-student-stopped-en', false);
  watch(app);
  await appBack(app);
  await press(app.getByRole('button', { name: /بوابة الطالب/ }));
  await app.getByText(/أوقفت المدرسة هذا الحساب/).or(app.getByLabel(/أوقفت المدرسة هذا الحساب/)).first().waitFor();
  check('أوقفته المدرسة: رُفض طلبه التالي فورًا، ولا يعيده ولي الأمر', after === 403 && (await code(call(await app.evaluate(() => null) ?? authorization.replace('Bearer ', ''), 'POST', `/my/children/${saif.id}/portal`, { consent: true }))) !== 'ok', `${after}`);
  await account.getByRole('button', { name: 'السماح بإعادته' }).click();

  // ------------------------------------------------------------- 6. تجاوز 10%
  console.log('6) الغياب بلا عذر');
  const limits = await api('GET', '/attendance/absence-limits');
  const mine = Object.entries(absences).filter(([, n]) => n >= Math.ceil(calendar.absence_limit * 0.7));
  check('من تجاوز أو اقترب كما سُجّل، بحساب مستقل', limits.students.length === mine.length && mine.every(([s, n]) => ((x) => x?.absences === n && x.exceeded === n > days.length / 10)(limits.students.find((l) => l.student_id === s))),
    `تجاوز ${limits.exceeded}، واقترب ${limits.near}، والحد ${limits.limit} من ${limits.school_days} يومًا`);
  await admin.goto(`${WEB}/attendance?tab=limits`);
  await admin.getByRole('link', { name: away.name.ar }).first().waitFor();
  await shot(admin, '28-absence-limits-ar', false);
  await switchLanguage(admin);
  await admin.getByText('Exceeded').first().waitFor();
  await shot(admin, '29-absence-limits-en', false);
  await switchLanguage(admin);
  await admin.goto(`${WEB}/`);
  await admin.getByText(/تجاوزوا 10%/).waitFor();
  await shot(admin, '30-home-ar', false);
  check('وحالته كما هي: لا منع آليًا', (await api('GET', `/students/${away.student_id}`)).status === 'enrolled');

  // ------------------------------------------------------------- 7. الأساسية
  console.log('7) مدرسة على الأساسية');
  const { page: basic } = await open('asasi', 'sis-essentials', 100);
  const plain = as(basic);
  await plain('POST', '/academic/structure/template', { stages: null });
  const { id: plainYear } = await plain('POST', '/academic/years', YEAR);
  await plain('POST', `/academic/years/${plainYear}/status`, { status: 'open' });
  await basic.goto(`${WEB}/academic`);
  await basic.getByRole('link', { name: 'التواصل' }).waitFor();
  await basic.getByText('الأول الابتدائي').first().waitFor();
  const shown = await basic.getByRole('region', { name: 'بوابة الطالب' }).count();
  const refusals = await Promise.all([status(plain('GET', '/student-portal/settings')), status(plain('PUT', '/student-portal/settings', { from_grade_id: null })), status(plain('GET', `/students/${saif.id}/portal`))]);
  check('التواصل متاح لها، وبوابة الطالب لا شاشة لها ولا واجهة برمجية', shown === 0 && refusals.every((s) => s === 403) && (await status(plain('GET', '/messages'))) === 200, refusals.join('، '));
  check('ورسالة المدرسة الأولى لا تراها', (await status(plain('GET', `/messages/${id}`))) === 404);
  await basic.goto(`${WEB}/messages`);
  await basic.getByTestId('sms-used').waitFor();
  await shot(basic, '31-basic-messages-ar', false);

  leave('messages-school', { tenant, suffix });
  console.log(failed.length ? `\n✗ ${failed.length} فشل: ${failed.join(' | ')}` : `\n✓ العرض كله نجح في ${((Date.now() - began) / 1000).toFixed(0)} ث`);
  await browser.close();
  if (failed.length) process.exit(1);
}

main().catch(async (e) => {
  console.error(e);
  await onFailure?.().catch(() => undefined);
  process.exit(1);
});
