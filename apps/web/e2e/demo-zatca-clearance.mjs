// فاتورة اشتراكنا لمدرسة على بيئة المطورين لدى الهيئة (developer-portal): تسجيل منشأتنا برمزها العام، ثم اعتماد فاتورة ضريبية كاملة وإشعار دائن.
// يحتاج النواة على البيئة نفسها: Billing__EInvoiceEnvironment=sandbox، ووصولًا إلى gw-fatoora.zatca.gov.sa.
// لا تدخل التكامل المستمر: واجهة خارجية تتعطل دون علاقة بكودنا.
//
//   cd apps/web && npm run demo:zatca-clearance
import { execFileSync } from 'node:child_process';
import { randomUUID } from 'node:crypto';
import { apiSignIn, check, CORE, failed, OPERATOR, post, wait } from './support.mjs';

const OTP = '123345'; // رمز بيئة المطورين المعلن في وثائق الهيئة، وليس سرًا
const psql = (sql) => execFileSync('docker', ['exec', 'edu-erp-postgres-1', 'psql', '-U', 'postgres', '-d', 'edu_core', '-Atc', sql]).toString().trim();
const party = (name, vat_number, commercial_registration) => ({ name, vat_number, commercial_registration, street: 'طريق الملك فهد', building_number: '2322', district: 'الملقا', city: 'الرياض', postal_zone: '13521' });

async function main() {
  const suffix = randomUUID().slice(0, 8);
  const op = await apiSignIn(OPERATOR.login, OPERATOR.password, 'ops-console');
  const put = async (path, body) => {
    const response = await fetch(`${CORE}${path}`, { method: 'PUT', headers: { Authorization: `Bearer ${op}`, 'Content-Type': 'application/json' }, body: JSON.stringify(body) });
    if (!response.ok) throw new Error(`PUT ${path}: ${response.status} ${await response.text()}`);
    return response.json();
  };
  const seller = await put('/ops/billing/seller', { seller: party('Edu Trial Platform', '399999999900003', '1010010000'), otp: OTP });
  check('منشأتنا مسجلة: شهادة التزام، وثلاثة مستندات فحص، وشهادة إنتاج', seller.registered && seller.environment === 'sandbox', `تنتهي ${seller.certificate_ends_at?.slice(0, 10)}`);

  // مدرستان: برقم ضريبي، وبسجل تجاري وحده
  for (const [label, vat] of [['برقم ضريبي', '399999999800003'], ['بسجل تجاري وحده', null]]) {
    const school = await post(`${CORE}/ops/schools`, {
      name: { ar: `مدرسة تجربة الاعتماد ${suffix}`, en: `Clearance trial ${suffix}` }, short_code: `clr-${vat ? 'v' : 'c'}-${suffix}`, campuses: [{ code: 'main', name: { ar: 'الفرع الرئيس', en: 'Main campus' } }],
    }, op);
    const at = `${CORE}/ops/schools/${school.tenant_id}`;
    await post(`${at}/trial`, { plan: 'sis-complete', committed_quantity: 600 }, op);
    await put(`/ops/schools/${school.tenant_id}/billing-details`, party('مدارس تجربة الاعتماد', vat, '4030099999'));
    const today = new Date(Date.now() + 3 * 3600e3).toISOString().slice(0, 10);
    const signed = await post(`${at}/contract`, { plan: 'sis-complete', students: 600, starts_on: today, term_years: 2, installments: 2, assisted_setup: true }, op);
    const invoice = signed.subscription.invoices[0];
    const rows = `SELECT icv, status, problem, response, invoice_id, credit_note_id FROM commerce.e_document WHERE invoice_id = '${invoice.id}'`;
    await wait(async () => psql(`SELECT count(*) FROM (${rows}) d WHERE status <> 'pending'`) === '1', 90, 2);
    await post(`${at}/invoices/${invoice.id}/credit`, { amount: 500, reason: 'تعديل متفق عليه', reason_en: 'Agreed adjustment' }, op);
    await wait(async () => psql(`SELECT count(*) FROM (${rows}) d WHERE status <> 'pending'`) === '2', 90, 2);
    console.log(psql(`SELECT CASE WHEN credit_note_id IS NULL THEN 'invoice' ELSE 'credit note' END || ' #' || icv || ' ' || status || ' ' || coalesce(response->>'clearanceStatus', '-') || ' ' || coalesce(response->'validationResults'->>'status', '-') || ' warnings=' || coalesce(jsonb_array_length(response->'validationResults'->'warningMessages'), 0) || coalesce(' ' || problem, '') FROM (${rows}) d ORDER BY icv`).replace(/^/gm, '    '));
    const warnings = psql(`SELECT DISTINCT w->>'code' || ': ' || (w->>'message') FROM (${rows}) d, jsonb_array_elements(d.response->'validationResults'->'warningMessages') w`);
    if (warnings) console.log(warnings);
    check(`الهيئة اعتمدت الفاتورة وإشعارها، ومشتر ${label}`, psql(`SELECT count(*) FROM (${rows}) d WHERE status = 'cleared'`) === '2', invoice.number);
  }
}

try { await main(); } catch (e) { console.error(e.message); failed.push('stopped'); }
console.log(failed.length ? `فشل: ${failed.join('، ')}` : '\nالتجربة اكتملت.');
process.exit(failed.length ? 1 : 0);
