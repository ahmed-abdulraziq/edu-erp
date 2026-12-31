// مدرسة تعيش على الخدمات الحقيقية كما يعيش أهلها، ومعها دفترها المستقل: ما يفعله الناس يُكتب في الاثنين، ثم تُقارن الأرقام.
import { randomUUID } from 'node:crypto';
import { readSheet } from '../../apps/web/e2e/xlsx.mjs';
import { addDays, Ledger, riyals } from './ledger.mjs';
import { Results } from './results.mjs';
import { Families, random as seeded } from '../stack/school.mjs';
import { CORE, each, hire, http, SIS, sis, today, until } from '../stack/world.mjs';
import { check, same, say } from '../stack/checks.mjs';

/** يوم تمرين الاستعادة: يوم إصدار القسط الثاني، ويدفع فيه كثيرون. */
export const RESTORE_DAY = '2027-01-03';

// ------------------------------------------------------------- المدرسة
const FEES = (g) => (g === 0 ? { tuition: 12_350.55, books: 400, activities: 612.35, uniform: 350 } : g <= 6 ? { tuition: 15_275.25, books: 512.5, activities: 800, uniform: 400 }
  : g <= 9 ? { tuition: 18_333.33, books: 650, activities: 925.75, uniform: 450 } : { tuition: 21_499.99, books: 800, activities: 1_000, uniform: 450 });
/** رسوم كل صف في عام: 4% زيادة على ما قبله. */
const feesOf = (n) => Object.fromEntries([...Array(13).keys()].map((g) => [g, Object.fromEntries(Object.entries(FEES(g)).map(([item, amount]) => [item, Math.round(amount * (1 + 0.04 * n) * 100) / 100]))]));
/** العامان: الدراسة بفصليها، وإجازات العام (تواريخ مفترضة). */
export const YEARS = [
  {
    code: '2026-2027', starts_on: '2026-08-23', ends_on: '2027-06-24', terms: [{ code: 'T1', starts_on: '2026-08-23', ends_on: '2027-01-07' }, { code: 'T2', starts_on: '2027-01-17', ends_on: '2027-06-24' }],
    holidays: [['اليوم الوطني', '2026-09-23', '2026-09-23'], ['إجازة الخريف', '2026-11-22', '2026-11-26'], ['يوم التأسيس', '2027-02-22', '2027-02-22'], ['إجازة عيد الفطر', '2027-03-07', '2027-03-13'], ['إجازة عيد الأضحى', '2027-05-14', '2027-05-20']],
  },
  { code: '2027-2028', starts_on: '2027-08-22', ends_on: '2028-06-22', terms: [{ code: 'T1', starts_on: '2027-08-22', ends_on: '2028-01-06' }, { code: 'T2', starts_on: '2028-01-16', ends_on: '2028-06-22' }], holidays: [['اليوم الوطني', '2027-09-23', '2027-09-23']] },
];

export class School {
  /** @param stages مراحلها، وفارغة لكل المراحل. @param first رقم أول أسرة: مدارس المجموعة لا تتكرر فيها الأسماء. */
  constructor({ key, name, families, prefix, seed, policy, cap, stages = null, range = [0, 12], first = 0 }) {
    Object.assign(this, { key, name, policy, cap, prefix, stages });
    this.people = new Families(seed, prefix, { range, first });
    this.random = this.people.random;
    this.families = Array.from({ length: families }, () => this.people.family());
    this.children = this.families.flatMap((f) => f.children);
    this.ledger = new Ledger({ cap, policy, months: 10 });
    this.agenda = new Map(); // يوم ← ما سيحدث فيه
    this.attendance = { sheets: 0, present: 0, absent: 0, late: 0, excused: 0 };
    this.tills = 0;
    this.online = 0;
    this.opens(0);
    this.results = new Results(this);
  }

  /** العام رقم n في الدفتر: رسومه ومواعيده. */
  opens(n) {
    this.nth = n;
    this.termsOfYear = YEARS[n].terms;
    this.ledger.open({ code: YEARS[n].code, startsOn: YEARS[n].starts_on, fees: feesOf(n) });
    this.attendance = { sheets: 0, present: 0, absent: 0, late: 0, excused: 0 };
  }

  plan(day, run) { this.agenda.set(day, [...(this.agenda.get(day) ?? []), run]); }
  get tenant() { return this.id; }

  grade(order) { return this.grades.find((g) => g.order === order); }

  /** مدرسة في تجربتها بلوحتنا، ومديرتها. */
  async create(op) {
    const created = await op.ops('POST', '/schools', { name: this.name, short_code: this.key, campuses: [{ code: 'main', name: { ar: 'المبنى الرئيسي', en: 'Main' } }] });
    this.id = created.tenant_id;
    await op.ops('POST', `/schools/${this.id}/trial`, { plan: 'sis-complete', committed_quantity: 100 });
    const mail = `head@${this.key}.test`;
    this.admin = await hire(mail, 'year-head-password', () => op.ops('POST', `/schools/${this.id}/admins`, { email: mail, display_name: { ar: 'مديرة المدرسة', en: 'Head' } }));
    await until('وصول المدرسة إلى إدارة الطلاب', async () => { try { return (await this.admin.call('GET', '/fees/settings')).configured; } catch { return false; } });
  }

  /** أسبوع التجهيز بعد العقد: كل شيء من ملفات Excel، كما في دليل تجهيز المدرسة. */
  async open() {
    const { admin, children } = this;
    const mail = `cashier@${this.key}.test`;
    this.cashier = await hire(mail, 'year-cashier-password', async () => http('POST', `${CORE}/staff/invitations`, { body: { email: mail, display_name: { ar: 'أمين الصندوق', en: 'Cashier' }, role: 'cashier' }, token: await admin.token() }));

    const structure = await admin.call('POST', '/academic/structure/template', { stages: this.stages });
    this.grades = structure.stages.flatMap((s) => s.grades).sort((a, b) => a.order - b.order);
    this.year = await this.startYear(0);
    await admin.call('POST', `/academic/years/${this.year.id}/status`, { status: 'open' });

    // الطلاب من ملف المدرسة، وفيه خطأ واحد معروف وشعب لا وجود لها بعد
    const section = (c) => `${this.grade(c.grade).code}-${c.male ? 'ب' : 'أ'}`;
    const file = (wrong) => [['اسم الطالب', 'رقم الهوية', 'الجنسية', 'تاريخ الميلاد', 'الجنس', 'الصف', 'الفصل', 'ولي الأمر', 'القرابة', 'الجوال'],
      ...children.map((c, i) => [c.name, wrong && i === 5 ? '1234567890' : c.id, c.saudi ? 'سعودي' : 'مصري', c.birth, c.male ? 'ذكر' : 'أنثى', this.grade(c.grade).name.ar, section(c), c.guardian, 'أب', `0${c.phone.slice(1)}`])];
    const bad = await admin.upload('/imports/students', file(true));
    check('الملف بخطأ معروف يُرفض بسببه', bad.issues.some((i) => i.code === 'invalid_id_number'), JSON.stringify(bad.issues.slice(0, 2)));
    let good = await admin.upload('/imports/students', file(false));
    this.sectionCount = new Set(children.map(section)).size;
    same('الشعب الناقصة في الملف', good.missing_sections.length, this.sectionCount);
    good = await admin.call('POST', `/imports/students/${good.id}/sections`, { capacity: 30 });
    same('الملف سليم بعد إنشاء الشعب', good.errors, 0);
    if (good.errors) console.log(JSON.stringify(good.issues.slice(0, 2)), good.missing_sections.slice(0, 3));
    await admin.call('POST', `/imports/students/${good.id}/commit`, {});
    for (const c of children) this.ledger.enroll({ ...c });
    await this.learnIds();

    // الرسوم والفوترة والبوابة
    await this.setFees();
    await admin.call('PUT', '/einvoice/seller', { registration_name: this.name.ar, vat_number: '399999999900003', commercial_registration: '1010010000', street: 'طريق الملك فهد', building_number: '1234', district: 'العليا', city: 'الرياض', postal_zone: '12211' });
    await this.choosePlans([...this.ledger.students.values()].filter((s) => s.plan !== 'termly'));

    await admin.call('PUT', '/fees/gateway', { secret_key: `sk_test_${this.key}_year_simulation` });

    // خصومات ممنوحة: التفوق يُجمع مع الإخوة، والموظفون والمنحة يُقارنان بهما
    const list = [...this.ledger.students.values()];
    await each(list.filter((_, i) => i % 23 === 4), (s) => this.grant(s, 'merit'));
    await each(list.filter((_, i) => i % 41 === 7), (s) => this.grant(s, 'staff'));
    await each(list.filter((_, i) => i % 97 === 11), (s) => this.grant(s, 'scholarship', 40));

    // أرصدة النظام السابق
    const owing = this.families.filter((f, i) => i % 8 === 3 && children.includes(f.children[0])).map((f, i) => [f, 750 + i * 312.45]);
    const balances = [['رقم الهوية', 'الاسم', 'الرصيد'], ...owing.map(([f, amount]) => [f.children[0].id, f.children[0].name, amount.toFixed(2)])];
    const reply = await admin.upload('/fees/opening-balances/check', balances);
    same('فحص الأرصدة الافتتاحية', [reply.issues.length, reply.ready.length], [0, owing.length]);
    await admin.upload('/fees/opening-balances', balances, { due_on: '2026-10-01' });
    await this.invoicesArrived(owing.map(([f, amount]) => this.ledger.opening(f.phone, Number(amount.toFixed(2)), '2026-10-01', today)));
    await this.results.setUp();
    say(`${this.name.ar}: ${children.length} طالبًا لـ ${this.ledger.guardians.size} ولي أمر في ${this.sectionCount} شعبة من ملفها، و${owing.length} رصيدًا افتتاحيًا`);
  }

  /** عام دراسي بفصليه وإجازاته. */
  async startYear(n) {
    const { holidays, ...year } = YEARS[n];
    const made = await this.admin.call('POST', '/academic/years', year);
    await this.admin.call('POST', `/academic/years/${made.id}/holidays`, { holidays: holidays.map(([ar, starts_on, ends_on]) => ({ name: { ar }, kind: 'official', starts_on, ends_on })) });
    return made;
  }

  /** رسوم العام المفتوح في الدفتر، معتمدة. */
  async setFees() {
    const setup = await this.admin.call('GET', `/fees/years/${this.year.id}/setup`);
    await this.admin.call('PUT', `/fees/years/${this.year.id}/setup`, {
      ...setup, approve: true, options: { ...setup.options, discount_cap_percent: this.cap, withdrawal_policy: this.policy },
      grades: this.grades.map((g) => ({ grade_id: g.id, amounts: Object.entries(this.ledger.year.fees[g.order]).map(([item_code, amount]) => ({ item_code, amount })) })),
    });
  }

  async choosePlans(students) {
    const { plans } = await this.admin.call('GET', `/fees/years/${this.year.id}/setup`);
    await each(students, (s) => this.admin.call('PUT', `/students/${s.id}/fees/plan`, { plan_id: plans.find((p) => p.code === s.plan).id }));
  }

  async learnIds() {
    const all = [];
    for (let page = 1; ; page++) {
      const part = await this.admin.call('GET', `/students?page=${page}&page_size=100`);
      all.push(...part.items);
      if (!part.items.length || all.length >= part.total) break;
    }
    for (const s of all) {
      const mine = this.ledger.students.get(s.legal_name.ar);
      if (!mine) continue;
      Object.assign(mine, { id: s.id, section: s.section_id, guardianId: s.financial_guardian?.profile_id ?? mine.guardianId });
      if (mine.guardianId) this.ledger.account(mine.phone).id = mine.guardianId;
    }
  }

  async grant(student, code, value = null) {
    await this.admin.call('POST', `/students/${student.id}/fees/discounts`, { type_code: code, value });
    student.grants[code] = value ?? true;
  }

  // ----------------------------------------------------------- ما يفعله الناس
  /** فواتير صدرت: تُطابق واحدة واحدة، ثم يقرر كل ولي أمر متى وكيف يدفع. */
  async invoicesArrived(issued) {
    if (!issued.length) return;
    const listed = [];
    for (let page = 1; ; page++) {
      const part = await this.admin.call('GET', `/fees/invoices?year_id=${this.year.id}&page=${page}&page_size=200`);
      listed.push(...part.items);
      if (!part.items.length || listed.length >= part.total) break;
    }
    const known = new Set(this.ledger.invoices.map((i) => i.id).filter(Boolean));
    const fresh = listed.filter((i) => !known.has(i.id));
    for (const invoice of issued) {
      const names = [...new Set(invoice.lines.map((l) => l.student))];
      const match = fresh.find((i) => !i.taken && i.due_on === invoice.dueOn && i.is_final === (invoice.kind === 'final') && i.is_opening_balance === (invoice.kind === 'opening')
        && (invoice.kind === 'opening' ? Math.round(i.total * 100) === invoice.total : i.students.length === names.length && i.students.every((s) => names.includes(s.ar))));
      if (!check('لكل فاتورة في الدفتر فاتورة في المنتج', match, `${names} ${invoice.dueOn} ${riyals(invoice.total)}`)) continue;
      match.taken = true;
      Object.assign(invoice, { id: match.id, number: match.number });
      same(`إجمالي ${match.number}`, Math.round(match.total * 100), invoice.total);
      this.decide(invoice);
    }
    same('لا فاتورة زائدة', fresh.filter((i) => !i.taken).map((i) => i.number), []);
  }

  decide(invoice) {
    const r = this.random;
    const day = (from, to) => this.schoolDay(addDays(invoice.dueOn, r.int(from, to)));
    const soon = (d) => (d <= today ? this.schoolDay(addDays(today, 1)) : d);
    const roll = invoice.kind === 'opening' ? 0.4 + r() * 0.6 : r(); // لا رسالة صدور للرصيد الافتتاحي
    if (today === RESTORE_DAY && roll < 0.4) this.plan(today, () => (roll < 0.2 ? this.payOnline(invoice) : this.payAtTill(invoice, 1))); // يوم مزدحم قبل الاستعادة
    else if (roll < 0.38) this.plan(soon(addDays(invoice.dueOn, r.int(-12, 2))), () => this.payOnline(invoice, r.chance(0.12)));
    else if (roll < 0.62) this.plan(soon(day(-8, 1)), () => this.payAtTill(invoice, 1));
    else if (roll < 0.76) {
      this.plan(soon(day(-2, 0)), () => this.payAtTill(invoice, 0.5));
      this.plan(soon(day(18, 40)), () => this.payAtTill(invoice, 1));
    } else if (roll < 0.86) this.plan(soon(day(8, 35)), () => (r.chance(0.5) && invoice.kind !== 'opening' ? this.payOnline(invoice) : this.payAtTill(invoice, 1)));
    else if (roll < 0.94) this.plan(soon(day(-5, 0)), () => this.payAtTill(invoice, 'over'));
    // والباقي لا يدفع
  }

  schoolDay(day) {
    let d = day;
    while ([5, 6].includes(new Date(`${d}T00:00:00Z`).getUTCDay())) d = addDays(d, 1);
    return d;
  }

  /** من رابط الرسالة بلا دخول: صفحة البوابة، ثم إشعارها، ثم الإيصال. */
  async payOnline(invoice, failsFirst = false) {
    const left = Ledger.open(invoice);
    if (left < 100) return;
    const messages = await http('GET', `${CORE}/dev/messages?to=${encodeURIComponent(`+966${invoice.phone.slice(1)}`)}`);
    const link = messages.find((m) => m.tenant === this.id && m.parameters.number === invoice.number && m.parameters.link)?.parameters.link;
    if (!check('رابط الدفع وصل في رسالة الفاتورة', link, invoice.number)) return;
    const token = link.split('/pay/')[1];
    const pay = async (outcome) => {
      const { url } = await http('POST', `${SIS}/pay/${token}/checkout`);
      await http('POST', url, { form: new URLSearchParams({ method: 'mada', outcome }), raw: true });
    };
    if (failsFirst) await pay('failed');
    await pay('paid');
    const page = await until('تسجيل الدفعة الإلكترونية', async () => { const p = await http('POST', `${SIS}/pay/${token}/refresh`); return p.outstanding === 0 && p; });
    check('الفاتورة سُددت من الرابط', page.outstanding === 0);
    this.ledger.pay(invoice.phone, left, 'online', today, invoice);
    this.online++;
  }

  async payAtTill(invoice, share) {
    const left = Ledger.open(invoice);
    if (left <= 0) return;
    const amount = share === 'over' ? Math.ceil(left / 100_000) * 100_000 + 50_000 : share === 1 ? left : Math.round(left * share);
    const method = this.random.pick(['cash', 'mada', 'mada', 'bank_transfer']);
    const chosen = this.random.chance(0.5) ? invoice : undefined; // وإلا فالأقدم أولًا
    await this.openTill();
    await this.cashier.call('POST', '/fees/payments', { request_id: randomUUID(), guardian_id: this.ledger.account(invoice.phone).id, amount: riyals(amount), method, invoice_id: chosen?.id ?? null, reference: method === 'bank_transfer' ? `TR${invoice.number}` : null });
    this.ledger.pay(invoice.phone, amount, method, today, chosen);
    if (method === 'cash') this.till.cash += amount;
  }

  async openTill() {
    this.till ??= { cash: 0, opened: this.cashier.call('POST', '/fees/till', { opening_float: 300 }) };
    await this.till.opened;
  }

  async closeTill() {
    if (!this.till) return;
    const { open } = await this.cashier.call('GET', '/fees/till');
    same('النقد المتوقع في الخزينة', Math.round(open.expected_cash * 100), 30_000 + this.till.cash);
    const short = this.tills % 17 === 9 ? 5 : 0; // عجز خمسة ريالات بملاحظة، كما يحدث
    await this.cashier.call('POST', '/fees/till/close', { counted_cash: riyals(30_000 + this.till.cash) - short, note: short ? 'نقص خمسة ريالات في العد' : null });
    this.tills++;
    this.till = null;
  }

  async register(guardian, child, enrolledOn = today) {
    const g = this.grade(child.grade);
    const existing = this.ledger.account(guardian.phone).id;
    const structure = await this.admin.call('GET', '/academic/structure');
    const section = structure.stages.flatMap((s) => s.grades).find((x) => x.id === g.id).sections.find((s) => s.gender === (child.male ? 'boys' : 'girls') && s.enrolled < s.capacity);
    const person = existing ? { profile_id: existing } : { name: { ar: guardian.name }, phone: `0${guardian.phone.slice(1)}` };
    await this.admin.call('POST', '/students', {
      legal_name: { ar: child.name, en: 'Student' }, birth_date: child.birth, gender: child.male ? 'male' : 'female', nationality: child.saudi ? 'SA' : 'EG', id_type: child.saudi ? 'national_id' : 'iqama', id_number: child.id,
      grade_id: g.id, section_id: section?.id ?? null, enrolled_on: enrolledOn, guardians: [{ ...person, relationship: 'father', is_financially_responsible: true, is_authorized_pickup: true, is_primary_contact: true }],
    });
    this.ledger.enroll({ ...child, plan: 'termly' });
    await this.learnIds();
    this.rosters = null;
    say(`${this.name.ar}: تسجيل ${child.name} ${existing ? '(أخ لمسجَّلين)' : ''}`);
    return this.ledger.students.get(child.name);
  }

  /** من التحق بعد موعد قسط يصدر له بطلب المالية، ويستحق يوم صدوره. */
  async issueLate(dueOn) {
    const url = `/fees/years/${this.year.id}/issuing`;
    const preview = await this.admin.call('GET', `${url}/preview?due_on=${dueOn}`);
    const mine = this.ledger.issue(dueOn, today);
    same('معاينة الإصدار المتأخر', [preview.invoices, Math.round(preview.total * 100)], [mine.length, mine.reduce((s, i) => s + i.total, 0)]);
    await this.admin.call('POST', url, { due_on: dueOn, invoices: preview.invoices, total: preview.total });
    await this.invoicesArrived(mine);
  }

  async leave(student, { on = today, policy, transfer } = {}) {
    if (!student || student.left) return;
    const body = { effective_date: on, fee_policy: policy ?? null };
    await this.admin.call('POST', `/students/${student.id}/${transfer ? 'transfer' : 'withdrawal'}`, transfer ? { ...body, destination_name: 'مدارس الأفق' } : { ...body, reason_code: 'relocation', note: null });
    const before = this.ledger.invoices.length;
    this.ledger.leave(student, on, today, policy);
    Object.assign(student, { transferred: !!transfer, leftYear: this.ledger.year.code });
    this.rosters = null;
    const final = this.ledger.invoices.filter((i) => !i.id && i.kind === 'final');
    await this.invoicesArrived(final);
    say(`${this.name.ar}: ${transfer ? 'نقل' : 'انسحاب'} ${student.name}${this.ledger.invoices.length > before ? ' بفاتورة ختامية' : ''}`);
    await this.compareGuardian(student.phone);
  }

  /** ينتقل إلى مدرسة أخرى في المجموعة: تطلبه مدرسته، وتقبله الأخرى بصف وشعبة، فيخرج هنا ويُسجَّل هناك في اللحظة نفسها. */
  async moveTo(other, student) {
    const profile = await this.admin.call('GET', `/students/${student.id}`);
    const asked = await this.admin.call('POST', `/students/${student.id}/move`, { school_id: other.id, guardian_profile_id: profile.guardians[0].profile_id, note: 'ينتقل إلى المبنى الأقرب' });
    const grade = other.grade(student.grade);
    const { sections } = (await other.admin.call('GET', '/academic/structure')).stages.flatMap((s) => s.grades).find((g) => g.id === grade.id);
    const { move } = await other.admin.call('GET', `/student-moves/${asked.id}`);
    const { student_id: id } = await other.admin.call('POST', `/student-moves/${asked.id}/accept`, { version: move.version, grade_id: grade.id, section_id: sections.find((s) => s.gender === (student.male ? 'boys' : 'girls'))?.id ?? null, first_day: today });
    this.ledger.leave(student, today, today);
    Object.assign(student, { transferred: true, leftYear: this.ledger.year.code });
    const { name, phone, guardian, grade: order, male, saudi, birth } = student;
    other.ledger.enroll({ name, phone, guardian, grade: order, male, saudi, birth, id });
    await this.invoicesArrived(this.ledger.invoices.filter((i) => !i.id && i.kind === 'final'));
    await other.learnIds();
    [this.rosters, other.rosters] = [null, null];
    say(`${this.name.ar}: ${name} ينتقل إلى ${other.name.ar}`);
    await this.compareGuardian(phone);
    return other.ledger.students.get(name);
  }

  /** أول طالب بخطة وحال: لاختيار حالات خروج مختلفة. */
  find(test) { return [...this.ledger.students.values()].find((s) => !s.left && !s.chosen && test(s, this.ledger.account(s.phone)) && (s.chosen = true)); }

  async correct() {
    const invoice = this.ledger.invoices.find((i) => i.kind === 'installment' && i.id && Ledger.open(i) > 60_000 && !i.credited);
    const { lines } = await this.admin.call('GET', `/fees/invoices/${invoice.id}`);
    const line = invoice.lines.find((l) => l.item === 'tuition' && l.student === invoice.lines[0].student);
    const theirs = lines.find((l) => l.item.ar === 'الرسوم الدراسية' && Math.round((l.amount - l.discount) * 100) === line.net);
    const amount = 33_333;
    await this.admin.call('POST', `/fees/invoices/${invoice.id}/credit-notes`, { request_id: randomUUID(), reason_code: 'correction', note: 'خطأ في الاحتساب', lines: [{ invoice_line_id: theirs.id, amount: riyals(amount) }], release: false });
    this.ledger.credit(invoice, [[line, amount]]);
    this.ledger.settle(this.ledger.account(invoice.phone));
    say(`${this.name.ar}: إشعار دائن بتصحيح على ${invoice.number}`);
    await this.compareGuardian(invoice.phone);
  }

  async refund() {
    const account = [...this.ledger.guardians.values()].find((g) => g.free > 0);
    if (!account) return;
    const { credit, payments } = await this.admin.call('GET', `/fees/accounts/${account.id}/refundable`);
    same('الرصيد القابل للرد', Math.round(credit * 100), account.free);
    for (const p of payments) {
      await this.admin.call('POST', `/fees/payments/${p.payment_id}/refunds`, { request_id: randomUUID(), amount: p.available, way: 'bank_transfer', reason: 'رصيد زائد', reference: 'TR-2027' });
    }
    say(`${this.name.ar}: رد رصيد ${riyals(account.free)} ر.س`);
    this.ledger.refund(account.phone, account.free);
    await this.compareGuardian(account.phone);
  }

  // ----------------------------------------------------------- الحضور
  isSchoolDay(day) {
    return this.results.termOf(day) && !YEARS[this.nth].holidays.some(([, from, to]) => from <= day && day <= to);
  }

  async attend() {
    if (!this.isSchoolDay(today)) return;
    if (!this.rosters) {
      this.rosters = (await this.admin.call('GET', `/attendance/sections?date=${today}`)).sections.map((x) => x.section_id);
    }
    const totals = this.attendance;
    await each(this.rosters, async (section) => {
      const sheet = await this.admin.call('GET', `/attendance/sections/${section}/days/${today}`);
      if (!sheet.students.length) return;
      const random = seeded(Number(today.replaceAll('-', '')) + this.rosters.indexOf(section)); // الشعب تُسجَّل معًا، والنتيجة نفسها كل مرة
      const marks = sheet.students.map((s) => {
        const roll = random();
        const status = roll < 0.04 ? 'absent' : roll < 0.07 ? 'late' : roll < 0.08 ? 'excused' : 'present';
        return { student_id: s.student_id, status, minutes_late: status === 'late' ? random.int(3, 40) : null };
      });
      const saved = await this.admin.call('PUT', `/attendance/sections/${section}/days/${today}`, { version: null, marks });
      const absent = marks.find((m) => m.status === 'absent');
      if (absent && random.chance(0.1)) { // وصل بعد الحصة الأولى
        Object.assign(absent, { status: 'late', minutes_late: 45 });
        await this.admin.call('PUT', `/attendance/sections/${section}/days/${today}`, { version: saved.version, marks });
        this.corrected = (this.corrected ?? 0) + 1;
      }
      totals.sheets++;
      for (const m of marks) {
        totals[m.status]++;
        if (m.status === 'absent') this.results.absent(m.student_id, today);
      }
    }, 4);
  }

  // ----------------------------------------------------------- العام الجديد
  /** إعادة التسجيل: مصير كل طالب من نتيجته، والمدرسة تحسم ما لم تحسمه النتيجة ومن لن يعود، ثم تنتقل كلها. */
  async turnYear() {
    const { admin, ledger, results } = this;
    const next = await this.startYear(1);
    await admin.call('POST', `/academic/years/${next.id}/copy-sections`);
    const [here, lastGrade] = [[...ledger.students.values()].filter((s) => !s.left), this.grades.at(-1).order];
    const fate = (s) => {
      const outcome = s.grade < 1 ? 'passed' : results.fates[s.id]; // التمهيدي بلا نجاح ورسوب. والأول والثاني فيهما مادتان بالدرجات
      const up = s.grade === lastGrade ? 'graduate' : 'promote';
      return outcome === 'passed' ? up : outcome === 'promoted' ? (up === 'graduate' ? 'undecided' : 'promote') : outcome === 'repeat' ? 'repeat' : 'undecided';
    };
    const listed = await admin.call('GET', `/rollovers/${next.id}/students`);
    same('مصير كل طالب من نتيجته', Object.fromEntries(listed.map((x) => [x.id, x.action]).sort()), Object.fromEntries(here.map((s) => [s.id, fate(s)]).sort()));
    const [gone, waiting] = [here.filter((s, i) => i % 53 === 20 && fate(s) === 'promote'), here.filter((s) => fate(s) === 'undecided')];
    const choices = [...gone.map((s) => ({ student_id: s.id, action: 'leave' })), ...waiting.map((s) => ({ student_id: s.id, action: 'repeat' }))];
    const preview = choices.length ? await admin.call('PUT', `/rollovers/${next.id}/students`, { items: choices }) : await admin.call('GET', `/rollovers/${next.id}`);
    const final = (s) => (gone.includes(s) ? 'leave' : waiting.includes(s) ? 'repeat' : fate(s));
    const count = (action) => here.filter((s) => final(s) === action).length;
    this.turned = { promoted: count('promote'), repeated: count('repeat'), graduated: count('graduate'), leaving: count('leave'), undecided: 0 };
    same('أعداد إعادة التسجيل', preview.counts, this.turned);
    await admin.call('POST', `/rollovers/${next.id}/approve`, { counts: preview.counts });
    for (const s of here) {
      const action = final(s);
      if (action === 'promote') s.grade++;
      if (action === 'graduate' || action === 'leave') Object.assign(s, { left: YEARS[0].ends_on, leftYear: YEARS[0].code, graduated: action === 'graduate' });
    }
    this.year = next;
    this.opens(1);
    this.rosters = null;
    await this.learnIds();
    say(`${this.name.ar}: العام الجديد، ${Object.entries(this.turned).map(([k, v]) => `${k} ${v}`).join('، ')}`);
  }

  /** رسوم العام الجديد وخططه وخصوماته: ما مُنح لعام لا يُحمل إلى غيره. */
  async newFees() {
    await this.setFees();
    const here = [...this.ledger.students.values()].filter((s) => !s.left);
    const monthly = here.filter((_, i) => i % 9 === 5);
    for (const s of monthly) s.plan = 'monthly';
    await this.choosePlans(monthly);
    await each(here.filter((_, i) => i % 29 === 8), (s) => this.grant(s, 'merit'));
    await each(here.filter((_, i) => i % 43 === 9), (s) => this.grant(s, 'staff'));
  }

  // ----------------------------------------------------------- المقارنة بالدفتر
  async compareGuardian(phone) {
    const account = this.ledger.account(phone);
    const theirs = await this.admin.call('GET', `/fees/accounts/${account.id}`);
    same(`حساب ${phone} (${this.key})`, [Math.round(theirs.outstanding * 100), Math.round(theirs.credit * 100)], [this.ledger.outstanding(phone), account.free]);
    return theirs;
  }

  /** نتيجة المطابقة الليلية: بلا فرق، وإجمالياها كإجماليي الدفتر بعد عمل أمس. */
  async reconciled() {
    await until('المطابقة الليلية', () => sis(`SELECT count(*) FROM fees.reconciliation WHERE tenant_id = '${this.id}' AND local_day = '${today}' AND trigger = 'schedule'`) !== '0');
    const [differences, outstanding, credit] = sis(`SELECT differences, round(outstanding * 100), round(credit * 100) FROM fees.reconciliation WHERE tenant_id = '${this.id}' AND local_day = '${today}' ORDER BY started_at LIMIT 1`).split('|').map(Number);
    if (differences) console.log(sis(`SELECT d.* FROM fees.reconciliation_difference d WHERE d.tenant_id = '${this.id}' LIMIT 5`));
    same(`مطابقة ${today} (${this.key})`, { differences, outstanding, credit }, { differences: 0, ...this.ledger.totals() });
  }

  /** إقفال: كل حساب وكشف وتقرير ومستند كما في الدفتر. */
  async close(what) {
    const { ledger, admin } = this;
    say(`${what}: ${this.name.ar}`);
    await this.closeTill();
    const manual = (await admin.call('POST', '/fees/reconciliation')).last;
    same('مطابقة يوم الإقفال', manual.difference_count, 0);

    // كل ولي أمر: حسابه وكشفه
    await each(ledger.guardians.values(), async (g) => {
      await this.compareGuardian(g.phone);
      const statement = await admin.call('GET', `/reports/statement/${g.id}?from=${addDays(today, -300)}&to=${today}`);
      same(`كشف حساب ${g.phone}`, Math.round(statement.closing_balance * 100), ledger.outstanding(g.phone) - g.free);
    });

    // التقارير
    const billed = ledger.invoices.filter((i) => i.year === ledger.year.code);
    for (const slot of [...new Set(billed.map((i) => i.firstSeq).filter(Boolean))].sort((a, b) => a - b)) {
      const report = await admin.call('GET', `/reports/collection?installment=${slot}`);
      const mine = billed.filter((i) => i.firstSeq === slot);
      const sum = (f) => mine.reduce((s, i) => s + f(i), 0);
      same(`تقرير تحصيل القسط ${slot}`, [report.totals.invoices, Math.round(report.totals.billed * 100), Math.round(report.totals.collected * 100)], [mine.length, sum((i) => i.total - i.credited), sum((i) => i.paid)]);
    }
    const arrears = await admin.call('GET', '/reports/arrears?page_size=200');
    const late = ledger.arrears(today);
    same('تقرير المتأخرات', [arrears.guardians, Math.round(arrears.overdue * 100), ...Object.values(arrears.aging).map((v) => Math.round(v * 100))], [late.guardians, late.overdue, ...Object.values(late.aging)]);
    const excel = readSheet(Buffer.from(await (await http('GET', `${SIS}/reports/arrears/excel?locale=ar`, { token: await admin.token(), raw: true })).arrayBuffer()));
    check('المتأخرات في ملف Excel بالإجمالي نفسه', excel.some((row) => row.some((c) => Math.round(Number(c) * 100) === late.overdue)), String(riyals(late.overdue)));
    await each([...ledger.days].filter(([day]) => !this.closed?.has(day)), async ([day, methods]) => {
      const report = await admin.call('GET', `/reports/cash?date=${day}`);
      const theirs = Object.fromEntries(report.methods.filter((m) => m.receipts && m.method !== 'online').map((m) => [m.method, [m.receipts, Math.round(m.amount * 100)]]));
      const total = Object.values(methods).reduce((s, m) => [s[0] + m.receipts, s[1] + m.amount], [0, 0]);
      same(`التحصيل اليومي ${day}`, [report.receipts, Math.round(report.total * 100), Math.round(report.online_total * 100)], [...total, methods.online?.amount ?? 0]);
      if (methods.cash) same(`نقد ${day}`, theirs.cash, [methods.cash.receipts, methods.cash.amount]);
    });
    this.closed = new Set(ledger.days.keys());
    const students = [...ledger.students.values()];
    const gone = students.filter((s) => s.left && s.leftYear === ledger.year.code);
    const heads = (await admin.call('GET', '/reports/students')).totals;
    same('أعداد الطلاب', [heads.enrolled, heads.male, heads.saudi, heads.withdrawn, heads.transferred],
      [students.filter((s) => !s.left).length, students.filter((s) => !s.left && s.male).length, students.filter((s) => !s.left && s.saudi).length, gone.filter((s) => !s.transferred).length, gone.filter((s) => s.transferred).length]);
    const attendance = today < YEARS[this.nth].starts_on ? this.attendance : (await admin.call('GET', `/reports/attendance?from=${YEARS[this.nth].starts_on}&to=${today}`)).totals;
    const kinds = ['sheets', 'present', 'absent', 'late', 'excused'];
    same('تقرير الحضور', kinds.map((k) => attendance[k]), kinds.map((k) => this.attendance[k]));

    // المستندات: ترقيم بلا فجوة، وسلسلة فاتورة كاملة مبلَّغة، ورسائل كل حدث
    const numbers = (table, column, where = 'true') => sis(`SELECT sum(n), sum(last) FROM (SELECT count(*) AS n, max(right(${column}, 6)::int) AS last FROM ${table} WHERE tenant_id = '${this.id}' AND ${where} GROUP BY left(${column}, -6)) x`).split('|').map(Number);
    const payments = [...ledger.days.values()].flatMap((d) => Object.values(d)).reduce((s, m) => s + m.receipts, 0);
    same('الفواتير بلا فجوة', numbers('fees.invoice', 'number', "status = 'issued'"), [ledger.invoices.length, ledger.invoices.length]);
    same('الإيصالات بلا فجوة', numbers('fees.payment', 'receipt_number', "status = 'succeeded'"), [payments, payments]);
    same('الإشعارات الدائنة بلا فجوة', numbers('fees.credit_note', 'number'), [ledger.creditNotes.length, ledger.creditNotes.length]);
    const taxable = ledger.invoices.filter((i) => i.kind !== 'opening').length + ledger.creditNotes.length;
    await until('إبلاغ الهيئة بكل المستندات', () => sis(`SELECT count(*) FROM einvoice.zatca_document WHERE tenant_id = '${this.id}' AND status = 'pending'`) === '0');
    same('سلسلة فاتورة', sis(`SELECT count(*), max(icv), count(*) FILTER (WHERE status = 'reported'), count(DISTINCT uuid) FROM einvoice.zatca_document WHERE tenant_id = '${this.id}'`).split('|').map(Number), Array(4).fill(taxable));
    const templates = Object.fromEntries(sis(`SELECT template_code, count(*) FROM fees.guardian_message WHERE tenant_id = '${this.id}' GROUP BY 1`).split('\n').map((l) => [l.split('|')[0], Number(l.split('|')[1])]));
    same('التذكيرات', Object.keys(ledger.reminders).map((t) => templates[t] ?? 0), Object.values(ledger.reminders));
    same('رسائل الفواتير والإيصالات', [templates['fees.invoice_issued'], templates['fees.receipt']], [ledger.invoices.filter((i) => i.kind !== 'opening').length, payments]);
    same('لا رسالة عالقة', sis(`SELECT (SELECT count(*) FROM fees.guardian_message WHERE tenant_id = '${this.id}' AND status NOT IN ('sent', 'skipped')) + (SELECT count(*) FROM attendance.notice WHERE tenant_id = '${this.id}' AND status NOT IN ('sent', 'skipped'))`), '0');
    const t = ledger.totals();
    const summary = {
      school: this.name.ar, students: students.length, guardians: ledger.guardians.size, invoices: ledger.invoices.length, billed: riyals(ledger.invoices.reduce((s, i) => s + i.total, 0)), credit_notes: ledger.creditNotes.length, credited: riyals(ledger.creditNotes.reduce((s, n) => s + n.total, 0)),
      payments, online: this.online, collected: riyals([...ledger.guardians.values()].reduce((s, g) => s + g.paid, 0)), outstanding: riyals(t.outstanding), credit: riyals(t.credit), left: students.filter((s) => s.left).length,
      tills: this.tills, attendance: this.attendance, reminders: ledger.reminders, messages: templates,
    };
    console.log(`    ${JSON.stringify(summary)}`);
    return summary;
  }
}

