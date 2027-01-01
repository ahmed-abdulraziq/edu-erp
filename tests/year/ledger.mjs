// دفتر مستقل: يحسب ما يجب أن يكون على كل ولي أمر من قواعد الرسوم المكتوبة (docs/phase1-ar.md، القسم 4.3) وحدها،
// بالهللة وبلا قراءة أي رقم من المنتج. المحاكاة تكتب فيه ما فعله الناس، وتقارن أرقام المنتج به.

const cents = (riyals) => Math.round(riyals * 100);
export const riyals = (halalas) => halalas / 100;
/** تقريب النصف إلى أعلى لأقرب هللة؛ كل المبالغ هنا موجبة. */
const part = (amount, percent) => Math.round((amount * percent) / 100);
const addMonths = (day, n) => {
  const [y, m, d] = day.split('-').map(Number);
  const last = new Date(Date.UTC(y, m - 1 + n + 1, 0)).getUTCDate();
  return new Date(Date.UTC(y, m - 1 + n, Math.min(d, last))).toISOString().slice(0, 10);
};
export const addDays = (day, n) => new Date(Date.parse(`${day}T00:00:00Z`) + n * 86_400_000).toISOString().slice(0, 10);
const daysBetween = (a, b) => Math.round((Date.parse(b) - Date.parse(a)) / 86_400_000);

/** خطط تقسيط عام يبدأ في سنة: كما في القالب. */
export const plansOf = (year) => ({
  termly: [[`${year}-09-15`, 40], [`${year + 1}-01-17`, 30], [`${year + 1}-03-15`, 30]],
  single: [[`${year}-09-15`, 100]],
  monthly: [...Array(10).keys()].map((i) => [addMonths(`${year}-09-15`, i), 10]),
});
const ITEMS = {
  tuition: { education: true, spread: true, order: 0 },
  books: { spread: false, order: 1 },
  activities: { spread: true, order: 2 },
  uniform: { spread: false, order: 3 },
};
/** الأنواع كما اعتُمدت: نسبة كل نوع، وهل يتراكم، وعلى أي بنود. قيمة المنحة من قرارها. */
const GRANTS = {
  merit: { percent: 5, stackable: true, items: ['tuition'] },
  staff: { percent: 50, items: ['tuition'] },
  scholarship: { items: ['tuition', 'activities'] },
};
const REMINDERS = [-3, 0, 7];

export class Ledger {
  /** @param {{cap: number, policy: string, months: number}} rules */
  constructor(rules) {
    this.rules = rules;
    this.family = [this]; // دفاتر مدارس المجموعة التي وافقت على فهرس العائلات، ومنها هذه
    this.students = new Map(); // اسم الطالب ← بياناته
    this.guardians = new Map(); // جوال ولي الأمر ← حسابه
    this.reminders = { 'fees.reminder_before': 0, 'fees.reminder_due': 0, 'fees.reminder_overdue': 0 };
    this.creditNotes = [];
    this.days = new Map(); // دفعات كل يوم بطريقتها
  }

  /** عام دراسي برسومه ومواعيده. ما يخص العام السابق من خطة وخصم ممنوح ينتهي معه، والحساب يبقى. */
  open(year) {
    this.year = { ...year, plans: plansOf(Number(year.startsOn.slice(0, 4))) };
    for (const s of this.students.values()) Object.assign(s, { plan: 'termly', grants: {}, billed: new Set() });
  }

  account(phone) {
    if (!this.guardians.has(phone)) this.guardians.set(phone, { phone, invoices: [], free: 0, refunded: 0, paid: 0 });
    return this.guardians.get(phone);
  }

  enroll(student) {
    this.students.set(student.name, { plan: 'termly', grants: {}, billed: new Set(), left: null, ...student });
    this.account(student.phone);
  }

  /** الإخوة المسجلون في مدارس المجموعة بترتيب الصف من الأكبر، ثم الأسن إن جمعهما صف بعد إعادة. */
  rank(student) {
    const family = this.family.flatMap((ledger) => [...ledger.students.values()]).filter((s) => s.phone === student.phone && !s.left).sort((a, b) => b.grade - a.grade || a.birth.localeCompare(b.birth));
    return family.indexOf(student) + 1;
  }

  /** نسبة الخصم على كل بند: المتراكم مجموعًا حتى الحد، أو أكبر ما لا يتراكم، أيهما أكبر أثرًا على العام. */
  discounts(student) {
    const rank = this.rank(student);
    const fees = this.year.fees[student.grade];
    const zero = () => Object.fromEntries(Object.keys(ITEMS).map((i) => [i, 0]));
    const stacked = zero();
    stacked.tuition += rank === 2 ? 10 : rank > 2 ? 15 : 0;
    const candidates = [stacked];
    for (const [code, value] of Object.entries(student.grants)) {
      const grant = GRANTS[code];
      const rates = grant.stackable ? stacked : zero();
      for (const item of grant.items) rates[item] += grant.percent ?? value;
      if (!grant.stackable) candidates.push(rates);
    }
    for (const item of Object.keys(stacked)) stacked[item] = Math.min(stacked[item], this.rules.cap);
    const worth = (rates) => Object.entries(rates).reduce((sum, [item, r]) => sum + (fees[item] ?? 0) * r, 0);
    return candidates.reduce((best, c) => (worth(c) > worth(best) ? c : best));
  }

  /** سطور الطالب في قسط: البند الموزّع فرقُ تراكميين، فمجموع الأقساط هو السنوي بالهللة. */
  lines(student, seq) {
    const plan = this.year.plans[student.plan];
    const before = plan.slice(0, seq).reduce((sum, [, p]) => sum + p, 0);
    const rates = this.discounts(student);
    return Object.entries(ITEMS).flatMap(([item, { education, spread }]) => {
      const yearly = cents(this.year.fees[student.grade][item] ?? 0);
      const amount = spread ? part(yearly, before + plan[seq][1]) - part(yearly, before) : seq === 0 ? yearly : 0;
      if (!amount) return [];
      const net = amount - part(amount, rates[item]);
      const vat = education && student.saudi ? 0 : 15;
      return [{ student: student.name, item, net, vat, tax: part(net, vat), credited: 0, creditedTax: 0 }];
    });
  }

  addInvoice(phone, invoice, day) {
    const account = this.account(phone);
    const total = invoice.lines.reduce((sum, l) => sum + l.net + l.tax, 0);
    const added = { phone, year: this.year?.code, issuedOn: day, total, credited: 0, paid: 0, reminded: new Set(), order: account.invoices.length, ...invoice };
    account.invoices.push(added);
    this.settle(account);
    return added;
  }

  /** يصدر ما يستحق في اليوم الموعود لكل طالب لم يُفوتر له، فاتورة لكل ولي أمر. الفائت يستحق يوم صدوره. */
  issue(dueOn, day) {
    const families = new Map();
    for (const student of this.students.values()) {
      if (student.left) continue;
      const seq = this.year.plans[student.plan].findIndex(([due]) => due === dueOn);
      if (seq < 0 || student.billed.has(seq)) continue;
      const lines = this.lines(student, seq);
      student.billed.add(seq);
      const family = families.get(student.phone) ?? { firstSeq: seq + 1, lines: [] };
      families.set(student.phone, { firstSeq: Math.min(family.firstSeq, seq + 1), lines: [...family.lines, ...lines] });
    }
    return [...families].map(([phone, { firstSeq, lines }]) => this.addInvoice(phone, { kind: 'installment', firstSeq, dueOn: dueOn < day ? day : dueOn, lines }, day));
  }

  /** الأقساط التي دخلت مدة الإصدار (قبل الاستحقاق بـ 14 يومًا). */
  autoIssue(day) { return this.inLead(day).flatMap((due) => this.issue(due, day)); }

  inLead(day, leadDays = 14) {
    const dues = [...new Set(Object.values(this.year.plans).flat().map(([due]) => due))].sort();
    return dues.filter((due) => due >= day && addDays(due, -leadDays) <= day);
  }

  opening(phone, amount, dueOn, day) {
    return this.addInvoice(phone, { kind: 'opening', dueOn, lines: [{ student: null, item: 'opening', net: cents(amount), vat: 0, tax: 0, credited: 0, creditedTax: 0 }] }, day);
  }

  static open(invoice) { return invoice.total - invoice.credited - invoice.paid; }

  /** لا يبقى رصيد دائن وعلى ولي الأمر فاتورة مفتوحة: الأقدم استحقاقًا أولًا. */
  settle(account) {
    for (const invoice of [...account.invoices].sort((a, b) => a.dueOn.localeCompare(b.dueOn) || a.order - b.order)) {
      const amount = Math.min(account.free, Math.max(0, Ledger.open(invoice)));
      invoice.paid += amount;
      account.free -= amount;
    }
  }

  pay(phone, amount, method, day, chosen) {
    const account = this.account(phone);
    account.paid += amount;
    const first = chosen ? Math.min(amount, Math.max(0, Ledger.open(chosen))) : 0;
    if (chosen) chosen.paid += first;
    account.free += amount - first;
    this.settle(account);
    const today = this.days.get(day) ?? {};
    today[method] = { receipts: (today[method]?.receipts ?? 0) + 1, amount: (today[method]?.amount ?? 0) + amount };
    this.days.set(day, today);
  }

  refund(phone, amount) {
    const account = this.account(phone);
    account.free -= amount;
    account.refunded += amount;
  }

  /** إشعار دائن على سطور فاتورة: ما دُفع زيادة عن الصافي الجديد يعود رصيدًا. */
  credit(invoice, parts) {
    let total = 0;
    for (const [line, amount] of parts) {
      const rest = line.net - line.credited;
      const tax = amount === rest ? line.tax - line.creditedTax : Math.min(part(amount, line.vat), line.tax - line.creditedTax);
      line.credited += amount;
      line.creditedTax += tax;
      total += amount + tax;
    }
    invoice.credited += total;
    this.creditNotes.push({ invoice, total });
    const account = this.account(invoice.phone);
    const excess = Math.max(0, invoice.paid - (invoice.total - invoice.credited));
    invoice.paid -= excess;
    account.free += excess;
    return total;
  }

  /** أشهر الدراسة حتى اليوم، والجزئي كامل. الأشهر من بداية العام. */
  monthsUntil(day) {
    if (day < this.year.startsOn) return 0;
    let n = 1;
    while (n < this.rules.months && addMonths(this.year.startsOn, n) <= day) n++;
    return n;
  }

  /** خروج طالب. cancel_unissued: لا قسط بعده. prorate_credit: المستحق بالأشهر على كل بند، والفرق إشعار دائن أو فاتورة ختامية. */
  leave(student, on, today, policy = this.rules.policy) {
    const account = this.account(student.phone);
    let final = null;
    if (policy === 'prorate_credit') {
      const months = this.monthsUntil(on);
      const mine = account.invoices.filter((i) => i.kind === 'installment' && i.year === this.year.code).flatMap((i) => i.lines.filter((l) => l.student === student.name).map((line) => [i, line]));
      const unbilled = this.year.plans[student.plan].flatMap((_, seq) => (student.billed.has(seq) ? [] : this.lines(student, seq)));
      const extra = [];
      const notes = new Map();
      for (const item of Object.keys(ITEMS)) {
        const billed = mine.filter(([, l]) => l.item === item);
        const rest = unbilled.filter((l) => l.item === item);
        const yearly = [...billed.map(([, l]) => l), ...rest].reduce((sum, l) => sum + l.net, 0);
        const due = Math.round((yearly * months) / this.rules.months);
        const gross = billed.reduce((sum, [, l]) => sum + l.net, 0);
        let back = gross - billed.reduce((sum, [, l]) => sum + l.credited, 0) - due;
        for (const [invoice, line] of billed.reverse()) {
          const amount = Math.min(back, line.net - line.credited);
          if (amount > 0) {
            notes.set(invoice, [...(notes.get(invoice) ?? []), [line, amount]]);
            back -= amount;
          }
        }
        if (due > gross) extra.push({ ...rest[0], net: due - gross, tax: part(due - gross, rest[0].vat) });
      }
      for (const [invoice, parts] of notes) this.credit(invoice, parts);
      if (extra.length) final = { kind: 'final', dueOn: today, lines: extra };
    }
    student.left = on;
    this.settle(account); // الرصيد المحرَّر على الفواتير المفتوحة أولًا، ثم تصدر الختامية
    if (final) this.addInvoice(student.phone, final, today);
  }

  /** تذكيرات يوم: قبل الاستحقاق بثلاثة أيام، وعنده، وبعده بسبعة. مرة لكل فاتورة ومدة، ولا تذكير يوم الصدور. */
  remind(day) {
    let sent = 0;
    for (const { invoices } of this.guardians.values()) {
      for (const invoice of invoices) {
        if (invoice.issuedOn >= day || Ledger.open(invoice) <= 0) continue;
        const offset = REMINDERS.filter((o) => [day, addDays(day, -1)].includes(addDays(invoice.dueOn, o))).at(-1);
        if (offset === undefined || invoice.reminded.has(offset)) continue;
        invoice.reminded.add(offset);
        this.reminders[offset < 0 ? 'fees.reminder_before' : offset === 0 ? 'fees.reminder_due' : 'fees.reminder_overdue']++;
        sent++;
      }
    }
    return sent;
  }

  outstanding(phone) { return this.account(phone).invoices.reduce((sum, i) => sum + Ledger.open(i), 0); }
  get invoices() { return [...this.guardians.values()].flatMap((g) => g.invoices); }
  totals() {
    const sum = (f) => [...this.guardians.values()].reduce((total, g) => total + f(g), 0);
    return { outstanding: sum((g) => this.outstanding(g.phone)), credit: sum((g) => g.free) };
  }

  /** المتأخرات بأعمارها. */
  arrears(day) {
    const aging = { days30: 0, days60: 0, days90: 0, older: 0 };
    const guardians = new Set();
    for (const invoice of this.invoices) {
      const late = daysBetween(invoice.dueOn, day);
      if (late <= 0 || Ledger.open(invoice) <= 0) continue;
      guardians.add(invoice.phone);
      aging[late <= 30 ? 'days30' : late <= 60 ? 'days60' : late <= 90 ? 'days90' : 'older'] += Ledger.open(invoice);
    }
    return { guardians: guardians.size, overdue: Object.values(aging).reduce((a, b) => a + b), aging };
  }
}
