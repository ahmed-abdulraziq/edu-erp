// دفتر الاشتراك المستقل: يحسب من نموذج التسعير وحده (docs/pricing-ar.md) ما يجب أن يصدر ومتى، وفي أي مرحلة تكون كل مدرسة.
// لا يقرأ من المنتج شيئًا. المبالغ بالهللات أعدادًا صحيحة.
const DAY = 86_400_000;
export const addDays = (day, n) => new Date(Date.parse(`${day}T00:00:00Z`) + n * DAY).toISOString().slice(0, 10);
export const addMonths = (day, n) => { const d = new Date(`${day}T00:00:00Z`); d.setUTCMonth(d.getUTCMonth() + n); return d.toISOString().slice(0, 10); };
export const riyals = (halalas) => (halalas / 100).toLocaleString('en', { minimumFractionDigits: 2, maximumFractionDigits: 2 });

const PLANS = {
  'sis-essentials': { tiers: [[500, 30], [1500, 25], [Infinity, 20]], least: 6_000 },
  'sis-complete': { tiers: [[500, 45], [1500, 38], [Infinity, 30]], least: 9_000 },
};
/** سعر السنة قبل الضريبة: شرائح متدرجة، وحد أدنى. */
export function price(plan, students) {
  const { tiers, least } = PLANS[plan];
  let [total, from] = [0, 0];
  for (const [to, rate] of tiers) {
    total += Math.max(Math.min(students, to) - from, 0) * rate;
    from = to;
  }
  return Math.max(total, least) * 100;
}
/** حصة كل مدرسة من فاتورة المجموعة بنسبة طلابها، والكسر الباقي على الأخيرة. */
export function shares(net, students) {
  const total = students.reduce((a, b) => a + b, 0);
  const parts = students.map((n) => Math.round((net * n) / total));
  parts[parts.length - 1] += net - parts.reduce((a, b) => a + b, 0);
  return parts;
}
export const withTax = (net) => net + Math.round(net * 0.15);

/** الأمثلة المنشورة في نموذج التسعير، كما كُتبت فيه. */
export const EXAMPLES = [[150, 6_000, 9_000], [400, 12_000, 18_000], [600, 17_500, 26_300], [1_200, 32_500, 49_100], [3_000, 70_000, 105_500]];

const SMS = 12; const COUNT_AFTER = 45; const GRACE = 30; const READ_ONLY = 60; const SUSPENDED = 60; const RETENTION = 180;

/** اشتراك واحد: ما وقع له، وما يلزم عنه. */
export class Subscription {
  constructor({ plan, students, installments, start, signed, discount = 0 }) {
    Object.assign(this, { installments, terms: [], invoices: [], stages: [] });
    this.contract({ plan, students, start, signed, discount });
  }
  get now() { return this.terms.at(-1); }

  /** عقد جديد، أو عودة بعقد بعد انتهاء. */
  contract({ plan, students, start, signed, discount = 0 }) {
    this.stages.push({ on: signed, state: 'active' });
    this.terms.push({ on: signed, plan, students });
    this.period(start, signed, start > addDays(signed, 15) ? start : addDays(signed, 15), discount);
  }

  period(start, on, due, discount = 0) {
    Object.assign(this, { start, end: addMonths(start, 12) });
    const list = price(this.now.plan, this.now.students);
    const all = list - Math.round((list * discount) / 100);
    const first = this.installments === 1 ? all : Math.round(all / 2);
    this.invoices.push({ on, reason: 'installment', net: first, due });
    const middle = addMonths(start, 6);
    if (this.installments === 2) this.invoices.push({ on: addDays(middle, -30), reason: 'installment', net: all - first, due: middle });
  }

  /** في اليوم التالي للعد: من زاد يدفع الفرق عن السنة كلها، ومن نقص لا يُرد له شيء. ومعه ما زاد من رسائلها حتى يومها. */
  counted(students, { on = addDays(this.start, COUNT_AFTER + 1), messages = 0 } = {}) {
    const more = students > this.now.students ? price(this.now.plan, students) - price(this.now.plan, this.now.students) : 0;
    if (students > this.now.students) this.terms.push({ ...this.now, on, students });
    this.billed = Subscription.extra(messages, this.now.students);
    const net = more + this.billed * SMS;
    if (net > 0) this.invoices.push({ on, reason: 'count', net, due: addDays(on, 15) });
  }

  /** ما زاد من رسائلها على عشر لكل طالب في السنة. */
  static extra(messages, students) { return Math.max(messages - students * 10, 0); }

  /** بعد آخر يوم من سنتها: ما زاد من رسائلها ولم يُفوتر مع العد، بـ 0.12 ريال للرسالة. */
  settled(messages, end = this.end) {
    const extra = Math.max(Subscription.extra(messages, this.terms.filter((t) => t.on < end).at(-1).students) - (this.billed ?? 0), 0);
    if (extra > 0) this.invoices.push({ on: end, reason: 'settlement', net: extra * SMS, due: addDays(end, 15) });
    return extra;
  }

  /** ترقية فورية: فرق الخطتين عن الأشهر الباقية، والشهر الذي بدأ محسوب. */
  upgrade(on, plan) {
    let gone = 0;
    while (addMonths(this.start, gone + 1) <= on) gone++;
    const net = Math.round(((price(plan, this.now.students) - price(this.now.plan, this.now.students)) * (12 - gone)) / 12);
    this.invoices.push({ on, reason: 'upgrade', net, due: addDays(on, 15) });
    this.terms.push({ ...this.now, on, plan });
    return net;
  }

  /** فاتورة السنة التالية قبل 30 يومًا من بدايتها، بالعدد المعروض قبل 60 يومًا. */
  renew(students) {
    this.terms.push({ ...this.now, on: this.end, students });
    this.period(this.end, addDays(this.end, -30), this.end);
  }

  /** ما بعد الاستحقاق بلا سداد، أو بعد آخر يوم في عقد لا يتجدد. */
  late(due) {
    const from = addDays(due, 1);
    this.fall([[from, 'grace'], [addDays(from, GRACE), 'read_only'], [addDays(from, GRACE + READ_ONLY), 'suspended'], [addDays(from, GRACE + READ_ONLY + SUSPENDED), 'cancelled']]);
  }
  ends() {
    this.fall([[this.end, 'read_only'], [addDays(this.end, READ_ONLY), 'suspended'], [addDays(this.end, READ_ONLY + SUSPENDED), 'cancelled']]);
    this.deletable = addDays(this.end, READ_ONLY + SUSPENDED + RETENTION);
  }
  fall(stages) { for (const [on, state] of stages) this.stages.push({ on, state }); }
  /** سُدد ما عليها: تعود في يومها، ولا يقع ما كان بعده. */
  back(on) { this.stages = this.stages.filter((s) => s.on < on).concat({ on, state: 'active' }); }

  on(day) {
    const last = (list) => list.filter((x) => x.on <= day).at(-1);
    return { state: last(this.stages).state, ...last(this.terms), invoices: this.invoices.filter((i) => i.on <= day).sort((a, b) => a.on.localeCompare(b.on)) };
  }
}
