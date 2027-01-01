// عقود العام: مجموعة بثلاث مدارس في عقد واحد، ومدرسة بعقدها. وكل يوم مرحلة كل عقد وفواتيره كما في دفتر الاشتراك المستقل بالهللة.
import { core, expected, product } from '../subscription/compare.mjs';
import { price, shares, Subscription, withTax } from '../subscription/ledger.mjs';
import { cleared, CORE, hire, http, today, until } from '../stack/world.mjs';
import { check, same, say } from '../stack/checks.mjs';
import { riyals } from './ledger.mjs';

const START = '2026-08-23';
const PARTY = { commercial_registration: '4030099999', street: 'شارع التحلية', building_number: '2210', district: 'الروضة', city: 'جدة', postal_zone: '23434' };
const TERMS = { plan: 'sis-complete', starts_on: START, term_years: 1 };

/** عقد واحد: حساب يدفع، ومدرسة أو أكثر يغطيها. */
export class Contract {
  constructor(op, account, name, schools, installments) { Object.assign(this, { op, account, name, schools, installments }); }

  async signed(students) {
    for (const s of this.schools) await cleared(s.id);
    this.students = students;
    this.sub = new Subscription({ plan: TERMS.plan, students: students.reduce((a, b) => a + b, 0), installments: this.installments, start: START, signed: today });
    await this.compare();
    this.split('الفاتورة الأولى', this.sub.invoices[0].net, students);
    say(`عقد ${this.name}: ${students.join(' + ')} طالبًا، ${riyals(price(TERMS.plan, this.sub.now.students))} ر.س قبل الضريبة${this.installments === 2 ? ' على قسطين' : ''}`);
  }

  /** سطور آخر فاتورة: حصة كل مدرسة. */
  split(what, net, students) {
    const lines = core(`SELECT l.tenant_id, round(sum(l.amount) * 100)::bigint FROM commerce.saas_invoice_line l WHERE l.invoice_id = (SELECT i.id FROM commerce.saas_invoice i JOIN commerce.customer_account a ON a.id = i.customer_account_id
      JOIN org.tenant t ON t.organization_id = a.organization_id WHERE t.id = '${this.account}' ORDER BY i.number DESC LIMIT 1) GROUP BY 1`).split('\n').map((l) => l.split('|'));
    const byId = Object.fromEntries(lines);
    same(`${what}: حصص ${this.name}`, this.schools.map((s) => Number(byId[s.id] ?? 0)), shares(net, students));
  }

  async compare() {
    let now;
    await until('التطابق', () => { now = product().get(this.schools[0].id); return now === expected(this.sub, today); }, 20).catch(() => {});
    check(`اشتراك ${this.name}`, now === expected(this.sub, today), `\n      المنتج ${now}\n      الدفتر ${expected(this.sub, today)}`);
  }

  view() { return this.op.ops('GET', `/schools/${this.account}/subscription`); }

  /** تحويل بنكي يسجله فريقنا لكل ما عليها. */
  async pay() {
    const bills = (await this.view()).subscription.invoices.filter((b) => b.outstanding > 0);
    for (const b of bills) await this.op.ops('POST', `/schools/${this.account}/invoices/${b.id}/transfer`, { amount: b.outstanding, reference: `FT${b.id.slice(-8)}`, received_on: today, note: null });
    check(`${this.name} لها ما تدفعه`, bills.length > 0);
    same(`${this.name} بلا مستحقات`, (await this.view()).subscription.invoices.filter((b) => b.outstanding > 0).length, 0);
    say(`${this.name} دفعت ${bills.length > 1 ? `${bills.length} فواتير` : 'فاتورة'}: ${bills.map((b) => riyals(withTax(Math.round((b.total ?? b.outstanding) * 100 / 1.15)))).join('، ')} ر.س`);
  }

  /** الطلاب المقيدون في كل مدرسة كما في دفاترها. */
  enrolled() { return this.schools.map((s) => [...s.ledger.students.values()].filter((x) => !x.left).length); }

  /** أجزاء الرسائل النصية التي أرسلتها مدارس العقد قبل يوم، من سجل الإرسال. والدفتر يحسب ما يلزم عنها. */
  messages(before) {
    return Number(core(`SELECT coalesce(sum(m.sms_parts), 0) FROM notify.message m WHERE m.tenant_id IN (${this.schools.map((s) => `'${s.id}'`).join(', ')}) AND m.channel = 'sms' AND m.status IN ('sent', 'delivered')
      AND m.template_code !~ '^(auth|billing)\\.|^admissions\\.code$' AND m.sent_at >= '${START} 00:00+03' AND m.sent_at < '${before} 00:00+03'`));
  }
}

/** المجموعة: ثلاث مدارس مرتبطة بها ووافقت على فهرس العائلات، ومديرها. */
export async function openGroup(op, { key, name, schools, students }) {
  const group = await op.ops('POST', '/groups', { name, short_code: key });
  const id = group.tenant_id;
  for (const s of schools) await op.ops('POST', `/groups/${id}/schools`, { school_tenant_id: s.id, link_type: 'owned', document_ref: `GRP-${s.key}` });
  for (const s of schools) {
    const token = await s.admin.token();
    const { group: g } = await http('GET', `${CORE}/school-group`, { token });
    await http('PUT', `${CORE}/school-group/sharing`, { token, body: { details: false, family_index: true, version: g.version } });
    s.ledger.family = schools.map((x) => x.ledger);
  }
  await op.ops('PUT', `/groups/${id}/billing-details`, { ...PARTY, name: `${name.ar} للتعليم`, vat_number: '399999999900003' });
  await op.ops('POST', `/groups/${id}/contract`, { ...TERMS, installments: 2, discount_kind: null, document_ref: 'CT-GROUP', schools: schools.map((s, i) => ({ tenant_id: s.id, students: students[i], assisted_setup: false })) });
  const contract = new Contract(op, id, name.ar, schools, 2);
  await contract.signed(students);
  const mail = `group@${key}.test`;
  contract.boss = await hire(mail, 'year-group-password', () => op.ops('POST', `/groups/${id}/admins`, { email: mail, display_name: { ar: 'مدير المجموعة', en: 'Group manager' } }));
  return contract;
}

export async function signAlone(op, school, students) {
  await op.ops('PUT', `/schools/${school.id}/billing-details`, { ...PARTY, name: `${school.name.ar} للتعليم`, vat_number: null });
  await op.ops('POST', `/schools/${school.id}/contract`, { ...TERMS, installments: 1, students, assisted_setup: false, discount_kind: null });
  const contract = new Contract(op, school.id, school.name.ar, [school], 1);
  await contract.signed([students]);
  return contract;
}

/** لوحة المجموعة: مجموع دفاتر مدارسها. */
export async function dashboard(contract) {
  const { boss, schools } = contract;
  const mine = schools.map(({ ledger }) => [ledger.students.values().filter((s) => !s.left).toArray().length, ledger.arrears(today).overdue, ledger.arrears(today).guardians]);
  let theirs;
  await until('لوحة المجموعة', async () => {
    const d = await boss.call('GET', '/group/dashboard');
    theirs = schools.map((s) => { const f = d.schools.find((x) => x.school_id === s.id).figures; return [f.students.enrolled, Math.round(f.fees.overdue * 100), f.fees.overdue_guardians]; });
    const sum = (i) => theirs.reduce((a, b) => a + b[i], 0);
    same('مجموع اللوحة مجموع مدارسها', [d.totals.students.enrolled, Math.round(d.totals.fees.overdue * 100)], [sum(0), sum(1)]);
    return JSON.stringify(theirs) === JSON.stringify(mine);
  }, 20).catch(() => {});
  same('لوحة المجموعة: الطلاب والمتأخرات وأولياء أمورها', theirs, mine);
  say(`لوحة المجموعة: ${mine.reduce((a, b) => a + b[0], 0)} طالبًا، ومتأخرات ${riyals(mine.reduce((a, b) => a + b[1], 0))} ر.س`);
}
