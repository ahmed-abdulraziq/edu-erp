// ما في المنتج عن كل اشتراك في سطر، وما يجب أن يكون من الدفتر المستقل بالصيغة نفسها: المرحلة، والخطة، والعدد، وكل فاتورة بمبلغها وموعدها وحالها عند الهيئة.
import { withTax } from './ledger.mjs';
import { pg } from '../stack/world.mjs';

export const core = (sql) => pg('edu_core', sql);

/** كل مدرسة واشتراكها القائم، وآخر سطر يغلب ما قبله. ومدارس المجموعة لها اشتراك واحد. */
export const product = () => new Map(core(`
  SELECT c.tenant_id, s.state, p.code, s.committed_quantity::int, COALESCE((
    SELECT string_agg(concat_ws(':', i.reason, round(i.subtotal_amount * 100), round(i.total_amount * 100), i.due_on, i.e_invoice_status), ' ' ORDER BY i.number)
    FROM commerce.saas_invoice i WHERE i.customer_account_id = s.customer_account_id), '')
  FROM commerce.subscription s JOIN commerce.subscription_coverage c ON c.subscription_id = s.id JOIN commerce.plan p ON p.id = s.plan_id ORDER BY c.valid_to IS NULL`).split('\n').map((row) => { const [id, ...rest] = row.split('|'); return [id, rest.join('|')]; }));

export const expected = (sub, day) => {
  const { state, plan, students, invoices } = sub.on(day);
  return `${state}|${plan}|${students}|${invoices.map((i) => `${i.reason}:${i.net}:${withTax(i.net)}:${i.due}:cleared`).join(' ')}`;
};
