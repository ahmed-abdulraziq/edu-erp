// يعيش الاشتراك يومًا بيوم على الخدمات الحقيقية (يشغّله run.sh). كل يوم: مرحلة كل مدرسة وفواتيرها كما في الدفتر المستقل بالهللة،
// لا فاتورة ناقصة ولا زائدة ولا مكررة. وفي أيام بعينها يفعل الناس ما يفعلونه: يدفعون، ويرقّون، ويتأخرون، ويخرجون ببياناتهم.
import { execFileSync } from 'node:child_process';
import { closeSync, mkdirSync, openSync, readSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { addDays, EXAMPLES, price, riyals, Subscription, withTax } from './ledger.mjs';
import { Families } from '../stack/school.mjs';
import { cleared, clockTo, CORE, hire, http, MAIL, pg, Person, setToday, SIS, sis, sleep, today, until } from '../stack/world.mjs';

const OUT = process.env.SEM_OUT;
const core = (sql) => pg('edu_core', sql);
const started = performance.now();
const failed = [];
let checks = 0;
const check = (label, ok, detail = '') => {
  checks++;
  if (!ok) { failed.push(`${today} ${label}: ${detail}`); console.log(`  ✗ ${label}: ${detail}`); }
  return ok;
};
const say = (text) => console.log(`${today}  ${text}`);
const same = (label, product, ledger) => check(label, JSON.stringify(product) === JSON.stringify(ledger), `المنتج ${JSON.stringify(product)}، والدفتر ${JSON.stringify(ledger)}`);
/** ما رد به الخادم: رمز الخطأ، أو الحالة إن نجح. */
const answer = async (method, url, options) => {
  const response = await http(method, url, { ...options, raw: true });
  const text = await response.text();
  return response.ok ? 'ok' : JSON.parse(text || '{}').code ?? String(response.status);
};
const signed = async (who) => ({ token: await who.token() });

class Operator extends Person {
  async token() {
    if (Date.now() > this.until) {
      const { signIn } = await import('../stack/world.mjs');
      this.value = await signIn(this.login, this.password, 'ops-console');
      this.until = Date.now() + 8 * 60_000;
    }
    return this.value;
  }
  async ops(method, path, body) { return http(method, `${CORE}/ops${path}`, { body, token: await this.token() }); }
}

const TRIAL = 90; // التجربة حتى 100 طالب

class School {
  constructor({ key, name, latin, students, prefix, seed, vat }) {
    Object.assign(this, { key, name: { ar: name, en: latin }, vat });
    this.people = new Families(seed, prefix);
    const all = [];
    while (all.length < students) all.push(...this.people.family().children);
    this.children = all.slice(0, students);
  }

  async open(op) {
    const created = await op.ops('POST', '/schools', { name: this.name, short_code: this.key, campuses: [{ code: 'main', name: { ar: 'المبنى الرئيسي', en: 'Main' } }] });
    this.id = created.tenant_id;
    await op.ops('POST', `/schools/${this.id}/trial`, { plan: 'sis-complete', committed_quantity: 100 });
    const mail = (role) => `${role}@${this.key}.test`;
    this.owner = await hire(mail('owner'), 'subscription-owner-1', () => op.ops('POST', `/schools/${this.id}/admins`, { email: mail('owner'), display_name: { ar: 'نوال الحربي', en: 'Nawal Alharbi' } }));
    if (!this.children.length) return;
    this.registrar = await hire(mail('registrar'), 'subscription-staff-1', async () => http('POST', `${CORE}/staff/invitations`, { body: { email: mail('registrar'), display_name: { ar: 'مشرف التسجيل', en: 'Registrar' }, role: 'registrar' }, token: await this.owner.token() }));
    const { owner } = this;
    await until('وصول المدرسة إلى إدارة الطلاب', async () => { try { return (await owner.call('GET', '/fees/settings')).configured; } catch { return false; } });
    const structure = await owner.call('POST', '/academic/structure/template', { stages: null });
    this.grades = structure.stages.flatMap((s) => s.grades).sort((a, b) => a.order - b.order);
    this.year = await owner.call('POST', '/academic/years', { code: '2026-2027', starts_on: '2026-08-23', ends_on: '2027-06-24' });
    await owner.call('POST', `/academic/years/${this.year.id}/status`, { status: 'open' });
    await this.join(this.children.slice(0, TRIAL));
    this.phone = `0${this.children[0].phone.slice(1)}`;
  }

  /** ملف طلاب من المدرسة. */
  async join(children) {
    const { owner } = this;
    const rows = children.map((c) => [c.name, c.id, c.saudi ? 'سعودي' : 'مصري', c.birth, c.male ? 'ذكر' : 'أنثى', this.grades[c.grade].name.ar, `${this.grades[c.grade].code}-${c.male ? 'ب' : 'أ'}`, c.guardian, 'أب', `0${c.phone.slice(1)}`]);
    let file = await owner.upload('/imports/students', [['اسم الطالب', 'رقم الهوية', 'الجنسية', 'تاريخ الميلاد', 'الجنس', 'الصف', 'الفصل', 'ولي الأمر', 'القرابة', 'الجوال'], ...rows]);
    if (file.missing_sections.length) file = await owner.call('POST', `/imports/students/${file.id}/sections`, { capacity: 40 });
    await owner.call('POST', `/imports/students/${file.id}/commit`, {});
  }

  /** فواتير رسوم حقيقية بسلسلة فاتورة: هي ما يبقى بعد حذف المدرسة. */
  async fees() {
    const { owner } = this;
    const setup = await owner.call('GET', `/fees/years/${this.year.id}/setup`);
    await owner.call('PUT', `/fees/years/${this.year.id}/setup`, { ...setup, approve: true, grades: this.grades.map((g) => ({ grade_id: g.id, amounts: [{ item_code: 'tuition', amount: 14_000 + g.order * 500 }] })) });
    await owner.call('PUT', '/einvoice/seller', { registration_name: this.name.ar, vat_number: '399999999900003', commercial_registration: '1010010000', street: 'طريق الملك فهد', building_number: '1234', district: 'العليا', city: 'الرياض', postal_zone: '12211' });
  }

  async sign(op, terms) {
    await op.ops('PUT', `/schools/${this.id}/billing-details`, { name: `${this.name.ar} للتعليم`, vat_number: this.vat, commercial_registration: '4030099999', street: 'شارع التحلية', building_number: '2210', district: 'الروضة', city: 'جدة', postal_zone: '23434' });
    await op.ops('POST', `/schools/${this.id}/contract`, { starts_on: '2026-08-23', term_years: 1, installments: 1, assisted_setup: false, discount_kind: null, ...terms });
    await cleared(this.id);
    if (this.children.length > TRIAL) await this.join(this.children.slice(TRIAL)); // من زاد على حد التجربة يدخل بعد العقد
    this.sub = new Subscription({ plan: terms.plan, students: terms.students, installments: terms.installments ?? 1, start: '2026-08-23', signed: today });
  }

  async register(child) {
    const structure = await this.registrar.call('GET', '/academic/structure');
    const grade = structure.stages.flatMap((s) => s.grades).find((g) => g.id === this.grades[child.grade].id);
    return answer('POST', `${SIS}/students`, {
      ...await signed(this.registrar),
      body: {
        legal_name: { ar: child.name, en: 'Student' }, birth_date: child.birth, gender: child.male ? 'male' : 'female', nationality: child.saudi ? 'SA' : 'EG', id_type: child.saudi ? 'national_id' : 'iqama', id_number: child.id,
        grade_id: grade.id, section_id: grade.sections.find((s) => s.enrolled < s.capacity && s.gender === (child.male ? 'boys' : 'girls'))?.id ?? null, enrolled_on: today,
        guardians: [{ name: { ar: child.guardian }, phone: `0${child.phone.slice(1)}`, relationship: 'father', is_financially_responsible: true, is_authorized_pickup: true, is_primary_contact: true }],
      },
    });
  }

  /** المرحلة تصل إدارة الطلاب بحدث، بعد النواة بلحظة. */
  arrived(state) { return until(`وصول المرحلة ${state} إلى إدارة الطلاب`, () => sis(`SELECT count(*) FROM ref.entitlement WHERE tenant_id = '${this.id}' AND lifecycle_state <> '${state}'`) === '0'); }

  view() { return this.owner.token().then((token) => http('GET', `${CORE}/subscription`, { token })); }
  async guardian() {
    await http('POST', `${CORE}/auth/otp`, { body: { phone: this.phone } });
    const code = await until('رمز ولي الأمر', async () => (await http('GET', `${CORE}/dev/messages?to=${encodeURIComponent(`+966${this.phone.slice(1)}`)}`)).find((m) => m.parameters?.code)?.parameters.code);
    return (await http('POST', `${CORE}/connect/token`, { form: new URLSearchParams({ grant_type: 'urn:edu-erp:grant-type:otp', client_id: 'guardian-app', phone: this.phone, code }) })).access_token;
  }

  /** البطاقة كما يدفع بها المتصفح: صفحتنا، ثم نموذج البوابة، ثم تحقق البنك، ثم العودة. */
  async payByCard(bill, save) {
    const { url } = await http('POST', `${CORE}/subscription/invoices/${bill.id}/card`, { body: { save_card: save }, token: await this.owner.token() });
    const page = await (await fetch(url)).text();
    const init = JSON.parse(page.match(/Moyasar\.init\((\{.*?\})\);/s)[1]);
    const payment = await http('POST', `${CORE}/dev/moyasar/form/payments`, { body: { publishable_api_key: init.publishable_api_key, amount: init.amount, currency: 'SAR', description: 'x', callback_url: init.callback_url, save_card: save, number: '4111111111111111', metadata: init.metadata } });
    const bank = await http('POST', `${CORE}/dev/moyasar/3ds/${payment.id}`, { form: new URLSearchParams({ outcome: 'paid' }), raw: true });
    const back = await fetch(bank.headers.get('location'), { redirect: 'manual' });
    check('العودة من البنك إلى صفحة الاشتراك', back.headers.get('location').endsWith('/subscription?payment=paid'), back.headers.get('location'));
  }
}

// ------------------------------------------------------------- المقارنة اليومية
const product = () => new Map(core(`
  SELECT c.tenant_id, s.state, p.code, s.committed_quantity::int, COALESCE((
    SELECT string_agg(concat_ws(':', i.reason, round(i.subtotal_amount * 100), round(i.total_amount * 100), i.due_on, i.e_invoice_status), ' ' ORDER BY i.number)
    FROM commerce.saas_invoice i WHERE i.customer_account_id = s.customer_account_id), '')
  FROM commerce.subscription s JOIN commerce.subscription_coverage c ON c.subscription_id = s.id JOIN commerce.plan p ON p.id = s.plan_id`).split('\n').map((row) => { const [id, ...rest] = row.split('|'); return [id, rest.join('|')]; }));
const expected = (school) => {
  const { state, plan, students, invoices } = school.sub.on(today);
  return `${state}|${plan}|${students}|${invoices.map((i) => `${i.reason}:${i.net}:${withTax(i.net)}:${i.due}:cleared`).join(' ')}`;
};
/** آخر يوم أتمّ فيه كل محرك دورة بدأت فيه، من سجل خدمته: فالأيام لا تسبق المحرك على جهاز بطيء. */
const engines = [['core', 'engine'], ['sis', 'reminders']].map(([service, job]) => ({ file: join(OUT, `${service}.log`), done: new RegExp(`The ${job} job finished its round of (\\S+)Z`, 'g'), at: 0, last: '' }));
function rounds() {
  for (const e of engines) {
    const file = openSync(e.file, 'r');
    const chunk = Buffer.alloc(1 << 20);
    for (let n; (n = readSync(file, chunk, 0, chunk.length, e.at)) > 0;) {
      const end = chunk.lastIndexOf(10, n - 1) + 1; // أسطر كاملة وحدها
      if (end === 0) break;
      for (const m of chunk.subarray(0, end).toString().matchAll(e.done)) e.last = m[1];
      e.at += end;
    }
    closeSync(file);
  }
  return engines.every((e) => e.last >= `${today}T06:00:00`); // 9 صباحًا بتوقيت الرياض
}

async function compare(schools) {
  let now;
  await until('التطابق', () => { now = product(); return schools.every((s) => now.get(s.id) === expected(s)); }, 8).catch(() => {});
  for (const s of schools) check(`اشتراك ${s.name.ar}`, now.get(s.id) === expected(s), `\n      المنتج ${now.get(s.id)}\n      الدفتر ${expected(s)}`);
}
/** ما لمدرسة في كل جدول، بعدده وبصمته: لتُقارن قبل حذف جارتها وبعده. */
function fingerprint(school) {
  return ['edu_core', 'edu_sis'].map((db) => {
    const tables = pg(db, "SELECT c.oid::regclass FROM pg_class c JOIN pg_attribute a ON a.attrelid = c.oid AND a.attname = 'tenant_id' AND NOT a.attisdropped WHERE c.relkind IN ('r', 'p') AND NOT c.relispartition AND c.oid <> 'platform.outbox'::regclass ORDER BY 1").split('\n');
    return pg(db, tables.map((t) => `SELECT '${t} ' || count(*) || ':' || coalesce(md5(string_agg(t::text, '|' ORDER BY t::text)), '-') FROM ${t} t WHERE tenant_id = '${school.id}'`).join(' UNION ALL '));
  }).join('\n');
}

// ------------------------------------------------------------- الشاشات (SHOTS=1)
const SHOTS = join(OUT, '..', '1b-stage6');
let browser;
async function shoot(name, path, who, { app = 'staff', locale = 'ar', phone = false, act } = {}) {
  if (!process.env.SHOTS) return;
  if (!browser) {
    mkdirSync(SHOTS, { recursive: true });
    const { createRequire } = await import('node:module');
    browser = await createRequire(join(process.cwd(), 'apps/web/package.json'))('playwright').chromium.launch({ executablePath: process.env.CHROMIUM_PATH || undefined });
  }
  const context = await browser.newContext({ viewport: phone ? { width: 390, height: 844 } : { width: 1440, height: 900 }, deviceScaleFactor: 2, locale: locale === 'ar' ? 'ar-SA' : 'en-US', timezoneId: 'Asia/Riyadh' });
  await context.addInitScript(([key, token, until, lang]) => {
    sessionStorage.setItem(`edu.session.${key}`, JSON.stringify({ accessToken: token, expiresAt: until }));
    localStorage.setItem('edu.locale', lang);
  }, [app, await who.token(), Date.now() + 8 * 60_000, locale]);
  const page = await context.newPage();
  page.setDefaultTimeout(20_000);
  try {
    await page.goto(`${process.env.WEB_URL}${path}`);
    await page.waitForLoadState('networkidle');
    if (act) await act(page);
    await page.waitForTimeout(400);
    await page.screenshot({ path: join(SHOTS, `${name}.png`), fullPage: true });
  } catch (e) {
    await page.screenshot({ path: join(SHOTS, `failed-${name}.png`) });
    check(`لقطة ${name}`, false, e.message);
  }
  await context.close();
}

// ------------------------------------------------------------- العام
async function main() {
  setToday('2026-08-16');
  const op = new Operator('ops@edu-erp.local', 'dev-only-operator');
  await op.ops('PUT', '/billing/seller', { seller: { name: 'شركة منصة المدارس', vat_number: '399999999900003', commercial_registration: '1010010000', street: 'طريق الملك فهد', building_number: '1234', district: 'العليا', city: 'الرياض', postal_zone: '12211' }, otp: '123456' });
  // تدفع: 230 طالبًا والتزامها 210. تتأخر: 120. تنتهي: 90 وفواتير رسوم. والرابعة مدرسة تدريبنا، ومنها زميلنا الثاني
  const pays = new School({ key: 'wafa', name: 'مدارس الوفاء', latin: 'Al-Wafa Schools', students: 230, prefix: '31', seed: 31, vat: '311111111100003' });
  const late = new School({ key: 'amal', name: 'مدرسة الأمل', latin: 'Al-Amal School', students: 120, prefix: '32', seed: 32, vat: null });
  const ends = new School({ key: 'rowad', name: 'مدرسة الرواد', latin: 'Al-Rowad School', students: 90, prefix: '33', seed: 33, vat: '322222222200003' });
  const training = new School({ key: 'training', name: 'مدرسة التدريب', latin: 'Training School', students: 0, prefix: '34', seed: 34, vat: null });
  for (const s of [pays, late, ends, training]) await s.open(op);
  core(`INSERT INTO identity.platform_operator (person_id, granted_by) SELECT person_id, person_id FROM identity.person_identifier WHERE value_normalized = '${training.owner.login}'`);
  const second = new Operator(training.owner.login, training.owner.password);
  const schools = [pays, late, ends];
  say(`ثلاث مدارس في تجربتها: ${schools.map((s) => `${s.name.ar} ${s.children.length}`).join('، ')}`);

  // الأرقام المنشورة في نموذج التسعير، من شاشة العقد نفسها ومن الدفتر
  for (const [students, essentials, complete] of EXAMPLES) {
    for (const [plan, published] of [['sis-essentials', essentials], ['sis-complete', complete]]) {
      const quote = await op.ops('POST', `/schools/${pays.id}/contract/quote`, { plan, students, starts_on: '2026-08-23', term_years: 1, installments: 1, assisted_setup: false });
      same(`سعر ${plan} لـ ${students}`, [quote.net, quote.total, price(plan, students) / 100], [published, withTax(published * 100) / 100, published]);
    }
  }
  say('عشرة أمثلة من نموذج التسعير خرجت بأرقامها نفسها');
  await shoot('01-contract', `/ops/schools/${pays.id}`, op, { app: 'ops', act: async (page) => {
    await page.getByLabel('العدد الملتزم').fill('600');
    await page.getByRole('combobox', { name: 'السداد' }).click();
    await page.getByRole('option', { name: 'على قسطين' }).click();
    await page.getByTestId('quote').waitFor();
    await page.waitForTimeout(800);
  } });

  await pays.sign(op, { plan: 'sis-essentials', students: 210, installments: 2 });
  await late.sign(op, { plan: 'sis-complete', students: 120 });
  await ends.sign(op, { plan: 'sis-complete', students: 90 });
  await ends.fees();
  await compare(schools);
  say(`وُقّعت ثلاثة عقود، واعتُمدت فاتورة كل منها: ${schools.map((s) => riyals(withTax(s.sub.invoices[0].net))).join('، ')} ر.س`);

  const agenda = new Map();
  const plan = (day, run) => agenda.set(day, [...(agenda.get(day) ?? []), run]);
  const bills = async (s) => (await s.view()).invoices;
  const open = async (s) => (await bills(s)).filter((b) => b.outstanding > 0);
  const reading = () => until('قراءة اليوم من كل مدرسة', () => core(`SELECT count(*) FROM commerce.usage_snapshot WHERE metric = 'enrolled_students' AND measured_on = '${today}' AND value > 0`) === '3');
  const inbox = (s) => core(`SELECT DISTINCT template_code FROM notify.message WHERE tenant_id = '${s.id}' AND template_code LIKE 'billing.%' AND channel = 'email' ORDER BY 1`).split('\n').map((t) => t.replace('billing.', ''));

  // ----------------------------------------------------------- التي تدفع
  plan('2026-08-20', async () => {
    await pays.payByCard((await open(pays))[0], true);
    same('سُددت بالبطاقة', [(await open(pays)).length, (await pays.view()).card.last_four], [0, '1111']);
    say('مدارس الوفاء دفعت قسطها الأول بالبطاقة وحفظتها');
    const bill = (await open(ends))[0];
    await op.ops('POST', `/schools/${ends.id}/invoices/${bill.id}/transfer`, { amount: bill.outstanding, reference: 'FT26232XK41', received_on: today, note: null });
    same('تحويل سجله فريقنا', (await open(ends)).length, 0);
    same('المدفوعة لا تُدفع مرتين', await answer('POST', `${CORE}/ops/schools/${ends.id}/invoices/${bill.id}/transfer`, { ...await signed(op), body: { amount: 1, reference: 'FT26232XK41', received_on: today } }), 'exceeds_outstanding');
    say('مدرسة الرواد دفعت بتحويل بنكي سجله فريقنا');
  });
  const countDay = addDays('2026-08-23', 45);
  plan(countDay, async () => { await reading(); pays.sub.counted(230); }); // والأمل للقراءة فقط يومها: تُعد حين تعود
  plan(addDays(countDay, 1), async () => {
    say(`عُدّ الطلاب: الوفاء 230 والتزامها 210، ففاتورة زيادة واحدة ${riyals(withTax(pays.sub.invoices.find((i) => i.reason === 'count').net))} ر.س. وغيرها بلا فاتورة`);
  });
  plan('2026-10-11', async () => {
    same('التسجيل بعد الحد لا يُمنع', await pays.register(pays.people.family(1).children[0]), 'ok');
    await shoot('02-school', '/subscription', pays.owner);
  });
  plan(addDays(countDay, 16), async () => {
    await until('السحب الآلي لفاتورة الزيادة', async () => (await open(pays)).filter((b) => b.reason === 'count').length === 0);
    const [count] = (await bills(pays)).filter((b) => b.reason === 'count');
    same('سُحبت من البطاقة المحفوظة يوم استحقاقها', count.payments.map((p) => [p.method, p.received_on]), [['card', today]]);
    say('سُحبت فاتورة الزيادة من البطاقة المحفوظة في يومها');
  });
  plan('2027-01-10', async () => {
    const offer = await http('GET', `${CORE}/subscription/upgrade?plan=sis-complete`, { token: await pays.owner.token() });
    const net = pays.sub.upgrade(today, 'sis-complete');
    same('عرض الترقية', [Math.round(offer.net * 100), Math.round(offer.total * 100)], [net, withTax(net)]);
    await http('POST', `${CORE}/subscription/upgrade`, { body: { plan: 'sis-complete' }, token: await pays.owner.token() });
    pays.owner.until = 0; // الصلاحيات في رمز الدخول: تتبدل مع أول تجديد له، والبوابة تجدده بعد الترقية فورًا
    await until('القبول الإلكتروني يُفتح', async () => (await http('GET', `${CORE}/auth/me`, { token: await pays.owner.token() })).features.includes('sis.admissions'));
    say(`الوفاء رقّت إلى المتكاملة: فرق ${offer.months_left} أشهر ${riyals(withTax(net))} ر.س`);
  });
  plan('2027-02-23', async () => {
    await until('القسط الثاني', async () => (await open(pays)).length === 0);
    say('سُحب القسط الثاني وحده');
  });
  plan('2027-06-24', async () => {
    const { next } = await pays.view();
    same('عرض التجديد بآخر قراءة', [next.students, next.plan, Math.round(next.net * 100)], [231, 'sis-complete', price('sis-complete', 231)]);
    pays.sub.renew(231);
    say(`عرض التجديد وصل قبل 60 يومًا: 231 طالبًا، ${riyals(price('sis-complete', 231))} ر.س قبل الضريبة`);
  });
  plan('2027-08-23', async () => {
    await until('سداد التجديد', async () => (await open(pays)).length === 0);
    await compare(schools);
    const year = pays.sub.invoices.filter((i) => i.on < '2027-07-01').reduce((sum, i) => sum + i.net, 0);
    say(`الوفاء جددت وسُحبت فاتورتها. فُوترت عن عامها الأول ${riyals(year)} ر.س قبل الضريبة في أربع فواتير`);
  });

  // ----------------------------------------------------------- التي تتأخر ثم تعود
  const due = '2026-08-31';
  late.sub.late(due);
  const stage = Object.fromEntries(late.sub.stages.map((s) => [s.state, s.on]));
  let before;
  plan(stage.grace, async () => {
    same('السماح: كل شيء يعمل', await late.register(late.people.family(1).children[0]), 'ok');
    const token = await late.guardian();
    before = [await http('GET', `${SIS}/my/children`, { token }), (await http('GET', `${CORE}/auth/me`, { token })).subscription_state];
    same('ولي الأمر لا يرى مرحلة', before[1], null);
    const count = () => Number(core(`SELECT count(DISTINCT created_at::date) FROM notify.message WHERE tenant_id = '${late.id}' AND template_code = 'billing.overdue' AND channel = 'email'`));
    await until('رسالة التأخر', () => count() === 1);
    say('الأمل لم تدفع: سماح 30 يومًا وكل شيء يعمل');
    await shoot('03-grace-home', '/', late.owner);
    await shoot('04-grace', '/subscription', late.owner, { act: async (page) => { await page.getByRole('button', { name: /^ادفع .*ر\.س$/ }).first().click(); await page.getByRole('dialog').waitFor(); } });
  });
  plan(stage.read_only, async () => {
    // يومان قد يخرجان معًا لأن اليوم هنا أقل من ثانية: الأيام من سجل الخطوات، والرسائل بعددها. ورسالة تعثرت تعود بعد دقيقة
    const reminders = () => core(`SELECT (SELECT count(DISTINCT c.day) FROM commerce.collection_step c JOIN commerce.subscription_coverage v USING (subscription_id) WHERE v.tenant_id = '${late.id}' AND c.template = 'billing.overdue'),
      (SELECT count(*) FROM notify.message WHERE tenant_id = '${late.id}' AND template_code = 'billing.overdue' AND channel = 'email')`);
    await until('رسائل السماح', () => reminders() === '30|30', 80).catch(() => {});
    same('تذكير كل يوم في السماح', reminders(), '30|30');
    await late.arrived('read_only');
    same('تسجيل طالب ممنوع', await late.register(late.people.family(1).children[0]), 'subscription_read_only');
    same('القراءة باقية', await answer('GET', `${SIS}/students`, await signed(late.registrar)), 'ok');
    same('والدعوة ممنوعة في النواة', await answer('POST', `${CORE}/staff/invitations`, { ...await signed(late.owner), body: { email: 'x@amal.test', display_name: { ar: 'موظف' }, role: 'registrar' } }), 'subscription_read_only');
    const token = await late.guardian();
    same('ولي الأمر يرى ما كان يراه', [await http('GET', `${SIS}/my/children`, { token }), (await http('GET', `${CORE}/auth/me`, { token })).subscription_state], before);
    const child = before[0][0];
    same('وطلبه يُرد برسالة محايدة', await answer('POST', `${SIS}/my/children/${child.id}/document-requests`, { token, body: { kind: 'enrollment', addressed_to: 'السفارة' } }), 'service_paused');
    say('الأمل للقراءة فقط: كل كتابة مرفوضة، والقراءة كما هي، وولي الأمر لا يعرف شيئًا');
    await shoot('05-read-only-staff', '/students', late.registrar);
    await shoot('06-ops-school', `/ops/schools/${late.id}`, op, { app: 'ops' });
  });
  plan(stage.suspended, async () => {
    await late.arrived('suspended');
    same('الموظف لا يفتح شيئًا', await answer('GET', `${SIS}/students`, await signed(late.registrar)), 'subscription_suspended');
    same('المالك أيضًا لا يفتح غير صفحته', await answer('GET', `${SIS}/students`, await signed(late.owner)), 'subscription_suspended');
    same('وولي الأمر: غير متاحة الآن', await answer('GET', `${SIS}/my/children`, { token: await late.guardian() }), 'service_paused');
    const zip = await exported(late);
    same('المالك يأخذ بياناته كاملة وهو معلَّق', lines(zip, 'data/student/student.csv'), late.children.length + 1);
    say('الأمل معلَّقة: لا يعمل إلا الدفع والتصدير');
    await shoot('07-suspended', '/', late.owner);
    await shoot('08-suspended-phone', '/', late.owner, { phone: true });
    await shoot('09-suspended-teacher', '/', late.registrar, { phone: true });
  });
  plan('2026-12-20', async () => {
    const { sadad } = (await open(late))[0];
    check('رقم السداد يتجدد وحده', sadad?.expires_on >= today, JSON.stringify(sadad));
    const paid = performance.now();
    await http('POST', `${CORE}/dev/moyasar/bank`, { form: new URLSearchParams({ number: sadad.number }), raw: true });
    late.sub.back(today);
    late.sub.counted(121, today); // سُجل طالب في السماح، قبل يوم العد. والسعر حده الأدنى فلا فاتورة
    await late.arrived('active');
    const took = ((performance.now() - paid) / 1000).toFixed(1);
    same('التسجيل عاد', await late.register(late.people.family(1).children[0]), 'ok');
    same('ولي الأمر عاد', await answer('GET', `${SIS}/my/children`, { token: await late.guardian() }), 'ok');
    await compare(schools);
    say(`الأمل دفعت بسداد من تطبيق البنك، فعادت كلها بعد ${took} ث، وبياناتها كما تركتها`);
    same('رسائل المالك', inbox(late), ['active', 'due_soon', 'invoice', 'overdue', 'paid', 'read_only', 'suspended']);
  });
  plan('2027-05-02', async () => { // لا تجدد هي أيضًا: عام واحد يكفي لقصتها، ثم تنتهي بعد الثالثة
    await http('PUT', `${CORE}/subscription/renewal`, { body: { renew: false, plan: null, students: null }, token: await late.owner.token() });
    late.sub.fall([[late.sub.end, 'read_only']]);
  });
  plan('2027-09-05', async () => { // ثم تعود بعقد جديد على بياناتها
    await op.ops('POST', `/schools/${late.id}/contract`, { plan: 'sis-complete', students: 122, starts_on: today, term_years: 2, installments: 1, assisted_setup: false });
    late.sub.contract({ plan: 'sis-complete', students: 122, start: today, signed: today, discount: 5 });
    const { net } = late.sub.invoices.at(-1);
    await late.arrived('active');
    same('التسجيل عاد بعقد جديد', await late.register(late.people.family(1).children[0]), 'ok');
    const bill = (await open(late))[0];
    await op.ops('POST', `/schools/${late.id}/invoices/${bill.id}/transfer`, { amount: bill.outstanding, reference: 'FT27248QQ07', received_on: today });
    say(`الأمل انتهى عقدها فعادت بعقد سنتين بخصم 5%: ${riyals(net)} ر.س، على بياناتها نفسها`);
  });
  plan('2027-10-07', () => reading()); // عامها الثاني: 231 كما جددت، فلا زيادة
  plan('2027-10-20', async () => { await reading(); late.sub.counted(123); });

  // ----------------------------------------------------------- التي تنتهي
  plan('2027-05-01', async () => {
    await shoot('10-no-renewal', '/subscription', ends.owner, { act: async (page) => { await page.getByRole('button', { name: 'تغيير الخطة أو عدم التجديد' }).click(); await page.getByRole('dialog').getByText('لا يتجدد').click(); } });
    await http('PUT', `${CORE}/subscription/renewal`, { body: { renew: false, plan: null, students: null }, token: await ends.owner.token() });
    ends.sub.ends();
    say('الرواد أوقفت التجديد');
  });
  plan('2027-08-22', () => { // قبل نهاية العقد بيوم: رسائل الرسوم وحدها تُحسب، لا رموز الدخول ولا رسائلنا عن الاشتراك
    const [messages, parts] = core(`SELECT count(*), sum(sms_parts) FROM notify.message WHERE tenant_id = '${ends.id}' AND channel = 'sms' AND template_code LIKE 'fees.%' AND status IN ('sent', 'delivered') AND sent_at >= '2026-08-23 00:00+03'`).split('|').map(Number);
    const sent = Number(sis(`SELECT count(*) FROM fees.guardian_message WHERE tenant_id = '${ends.id}' AND status = 'sent' AND finished_at >= '2026-08-23 00:00+03'`));
    same('رسالة نصية لكل إشعار رسوم', messages, sent);
    const extra = ends.sub.settled(parts);
    check('الرواد تجاوزت رسائلها المشمولة', extra > 0, parts);
    say(`الرواد أرسلت ${parts} رسالة، والمشمول 900: ${extra} زائدة، ففاتورتها ${riyals(extra * 12)} ر.س قبل الضريبة`);
  });
  plan('2027-09-01', async () => { // سداد فاتورة الرسائل لا يعيد عقدًا انتهى
    const [bill, ...rest] = await open(ends);
    same('فاتورة الرسائل وحدها مفتوحة', rest.length, 0);
    await op.ops('POST', `/schools/${ends.id}/invoices/${bill.id}/transfer`, { amount: bill.outstanding, reference: 'FT27244RM02', received_on: today });
    same('سُددت', (await open(ends)).length, 0);
  });
  let taxDocuments;
  plan('2027-08-24', async () => {
    await ends.arrived('read_only');
    same('بعد نهاية العقد: قراءة فقط', await ends.register(ends.people.family(1).children[0]), 'subscription_read_only');
    say('الرواد انتهى عقدها: قراءة فقط، بلا فترة سماح');
  });
  plan(addDays('2027-08-23', 125), async () => { // في مدة الاحتفاظ
    const zip = await exported(ends);
    taxDocuments = Number(sis(`SELECT count(*) FROM einvoice.zatca_document WHERE tenant_id = '${ends.id}'`));
    check('للمدرسة فواتير ضريبية أصدرتها لأولياء الأمور', taxDocuments >= 100, taxDocuments);
    same('في الاحتفاظ يخرج المالك ببياناته', [lines(zip, 'data/student/student.csv'), entries(zip, 'einvoices/') >= taxDocuments], [ends.children.length, true]);
    same('ولا حذف قبل نهايته', await answer('POST', `${CORE}/ops/schools/${ends.id}/deletion`, { ...await signed(op), body: { short_code: 'rowad' } }), 'retention_not_ended');
    say(`الرواد في الاحتفاظ: أخذ المالك ملفها كاملًا (${ends.children.length} طالبًا و${taxDocuments} فاتورة ضريبية)، والحذف مرفوض`);
    await shoot('11-ended', '/', ends.owner);
  });
  plan('2028-06-18', async () => {
    same('موعد الحذف كما في الدفتر', ends.sub.deletable, today);
    await reading(); // قراءة اليوم تصل قبل اللقطة، لا بين اللقطتين
    const others = [fingerprint(pays), fingerprint(late)];
    const files = Number(sis(`SELECT count(*) FROM files.file WHERE tenant_id = '${ends.id}'`));
    const people = Number(core(`SELECT count(DISTINCT person_id) FROM identity.profile WHERE tenant_id = '${ends.id}'`));
    same('مدارس انتهى احتفاظها تنتظر فريقنا', (await op.ops('GET', '/subscriptions')).filter((r) => r.retention_over).map((r) => r.short_code).sort(), ['rowad', 'training']);
    await shoot('12-billing', '/ops/billing', op, { app: 'ops' });
    await shoot('13-delete-ask', `/ops/schools/${ends.id}/deletion`, op, { app: 'ops', act: async (page) => page.getByLabel(/اكتب رمز المدرسة/).fill('rowad') });
    const body = { short_code: 'rowad' };
    await op.ops('POST', `/schools/${ends.id}/deletion`, body);
    same('من طلب لا يوافق', await answer('POST', `${CORE}/ops/schools/${ends.id}/deletion/approve`, { ...await signed(op), body }), 'same_person');
    await shoot('14-delete-approve', `/ops/schools/${ends.id}/deletion`, second, { app: 'ops', act: async (page) => page.getByLabel(/اكتب رمز المدرسة/).fill('rowad') });
    await second.ops('POST', `/schools/${ends.id}/deletion/approve`, body);
    const { request } = await until('الحذف', async () => { const v = await op.ops('GET', `/schools/${ends.id}/deletion`); return v.request.status === 'done' && v; }, 60);
    ends.sub.stages.push({ on: today, state: 'terminated' });
    same('الشهادة بأعدادها', [request.students, request.files, request.archived_documents, request.people], [ends.children.length, files, taxDocuments, people]);
    const last = (await http('GET', `${MAIL}/api/v1/search?query=${encodeURIComponent('to:"owner@rowad.test"')}`)).messages[0];
    same('آخر بريد للمالك: بدأ حذف البيانات', last.Subject.startsWith('بدأ حذف بيانات') || last.Subject.startsWith('Deletion of'), true);
    const pdf = Buffer.from(await (await http('GET', `${CORE}/ops/schools/${ends.id}/deletion/certificate`, { token: await op.token(), raw: true })).arrayBuffer());
    check('شهادة الحذف PDF', pdf.subarray(0, 4).toString() === '%PDF', '');
    writeFileSync(join(OUT, 'certificate.pdf'), pdf);
    const archive = save('archive.zip', await (await http('GET', `${SIS}/ops/schools/${ends.id}/einvoice-archive`, { token: await op.token(), raw: true })).arrayBuffer());
    check('أرشيف الفواتير باقٍ', entries(archive, '') >= taxDocuments, `${entries(archive, '')}`);
    same('لا طالب ولا ملف ولا رسالة', [sis(`SELECT count(*) FROM student.student WHERE tenant_id = '${ends.id}'`), sis(`SELECT count(*) FROM files.file WHERE tenant_id = '${ends.id}'`), core(`SELECT count(*) FROM identity.profile WHERE tenant_id = '${ends.id}'`)], ['0', '0', '0']);
    same('مالكها لا يدخل', await answer('POST', `${CORE}/auth/password`, { body: { login: ends.owner.login, password: ends.owner.password } }), 'invalid_credentials');
    [pays, late].forEach((school, i) => {
      const before = others[i].split('\n');
      same(`${school.name.ar} كما كانت، صفًا صفًا`, fingerprint(school).split('\n').filter((line) => !before.includes(line)), []);
    });
    say(`الرواد حُذفت بموافقة شخصين: ${request.rows.toLocaleString('en')} صفًا. الشهادة ${request.certificate_number}، و${request.archived_documents} فاتورة في الأرشيف حتى ${request.archive_until}`);
    await shoot('15-deleted', `/ops/schools/${ends.id}/deletion`, op, { app: 'ops' });
    await shoot('16-school-en', '/subscription', pays.owner, { locale: 'en' });
  });

  const LAST = '2028-06-18';
  let mark = performance.now();
  for (setToday(addDays(today, 1)); today <= LAST; setToday(addDays(today, 1))) {
    await clockTo(today, '09:00');
    await until('دورة المحركين', rounds, 60);
    await compare(schools);
    for (const run of agenda.get(today) ?? []) await run();
    if (today === LAST) break;
    if (today.endsWith('-01') && process.env.LAPS) { console.log(today, `${((performance.now() - mark) / 1000).toFixed(0)}s`); mark = performance.now(); }
    if (failed.length > 8) break;
    if (agenda.has(today)) await compare(schools);
  }

  // ----------------------------------------------------------- ما بعد القصة
  same('لا خطوة فوترة تكررت', core('SELECT count(*) FROM (SELECT 1 FROM commerce.billing_step GROUP BY subscription_id, kind, period_start, seq HAVING count(*) > 1) x'), '0');
  same('لا رسالة فوترة لغير مالكي الحساب', core("SELECT count(*) FROM notify.message m WHERE m.template_code LIKE 'billing.%' AND m.recipient_person_id NOT IN (SELECT person_id FROM identity.person_identifier WHERE value_normalized LIKE 'owner@%')"), '0');
  same('أرقام فواتيرنا بلا فجوة', core("SELECT bool_and(n = last) FROM (SELECT count(*) n, max(split_part(number, '-', 3)::int) last FROM commerce.saas_invoice GROUP BY split_part(number, '-', 2)) x"), 't');
  const waiting = () => [sis('SELECT count(*) FROM platform.outbox WHERE published_at IS NULL'), core('SELECT count(*) FROM platform.outbox WHERE published_at IS NULL')];
  await until('نشر كل الأحداث', () => waiting().every((n) => n === '0')).catch(() => {});
  same('لا حدث لم يُنشر', waiting(), ['0', '0']);
  await browser?.close();
  const seconds = Math.round((performance.now() - started) / 1000);
  writeFileSync(join(OUT, 'summary.json'), JSON.stringify({ from: '2026-08-16', to: today, checks, differences: failed.length, seconds, invoices: Object.fromEntries(schools.map((s) => [s.key, s.sub.invoices.map((i) => ({ ...i, net: i.net / 100, total: withTax(i.net) / 100 }))])) }, null, 1));
  console.log(failed.length ? `\nفروق (${failed.length} من ${checks} فحصًا):\n${failed.slice(0, 30).join('\n')}` : `\nالقصة اكتملت بلا فرق: ${checks} فحصًا في ${seconds} ث.`);
  process.exit(failed.length ? 1 : 0);
}

// ------------------------------------------------------------- ملف التصدير
function save(name, bytes) {
  const path = join(OUT, name);
  writeFileSync(path, Buffer.from(bytes));
  return path;
}
async function exported(school) {
  const { id } = await school.owner.call('POST', '/data/exports', {});
  const done = await until('التصدير', async () => (await school.owner.call('GET', '/data/exports')).find((e) => e.id === id && e.status === 'done'), 60);
  const { path } = await school.owner.call('POST', `/data/exports/${id}/parts/${done.parts[0].part}/link`, {});
  return save(`export-${school.key}.zip`, await (await http('GET', `${SIS}/${path}`, { raw: true })).arrayBuffer());
}
const lines = (zip, name) => execFileSync('unzip', ['-p', zip, name]).toString().trim().split('\n').length - 1;
const entries = (zip, prefix) => execFileSync('unzip', ['-Z1', zip]).toString().split('\n').filter((n) => n && n.startsWith(prefix)).length;

main().catch((e) => {
  console.error(e);
  for (const f of failed.slice(0, 20)) console.error(f);
  process.exit(1);
});
