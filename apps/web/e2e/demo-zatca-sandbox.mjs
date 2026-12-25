// تجربة بيئة المطورين لدى الهيئة (developer-portal)، بمدرسة صغيرة خيالية: تسجيل برمزها العام، ثم إبلاغ فواتير وإشعار دائن.
// يحتاج إدارة الطلاب على البيئة نفسها: EInvoice__Environment=sandbox، ووصولًا إلى gw-fatoora.zatca.gov.sa.
// لا تدخل التكامل المستمر: واجهة خارجية تتعطل دون علاقة بكودنا.
//
//   cd apps/web && node e2e/demo-zatca-sandbox.mjs
import { execFileSync } from 'node:child_process';
import { randomUUID } from 'node:crypto';
import { chromium } from 'playwright';
import { acceptAndSignIn, apiSignIn, check, COLUMN, CORE, failed, goLive, HEADERS, nationalId, OPERATOR, post, schoolFile, SIS, tokenOf, wait, WEB } from './support.mjs';
import { writeSheet } from './xlsx.mjs';

const OTP = '123345'; // رمز بيئة المطورين المعلن في وثائق الهيئة، وليس سرًا
const DUE = '2026-09-15';
const psql = (sql) => execFileSync('docker', ['exec', 'edu-erp-postgres-1', 'psql', '-U', 'postgres', '-d', 'edu_sis', '-Atc', sql]).toString().trim();

async function main() {
  const browser = await chromium.launch({ executablePath: process.env.CHROMIUM_PATH || undefined });
  const suffix = randomUUID().slice(0, 8);
  const op = await apiSignIn(OPERATOR.login, OPERATOR.password, 'ops-console');
  const school = await post(`${CORE}/ops/schools`, {
    name: { ar: `مدرسة تجربة الفوترة ${suffix}`, en: `E-invoice trial ${suffix}` }, short_code: `zatca-${suffix}`,
    campuses: [{ code: 'main', name: { ar: 'الفرع الرئيس', en: 'Main campus' } }],
  }, op);
  await post(`${CORE}/ops/schools/${school.tenant_id}/trial`, { plan: 'sis-complete', committed_quantity: 13 }, op);
  await goLive(school.tenant_id, op, 13);
  const email = `head.${suffix}@pilot.test`;
  await post(`${CORE}/ops/schools/${school.tenant_id}/admins`, { email, display_name: { ar: 'مدير التجربة', en: 'Trial admin' } }, op);
  const admin = await (await browser.newContext({ locale: 'ar-SA', timezoneId: 'Asia/Riyadh' })).newPage();
  await acceptAndSignIn(admin, email, 'demo-admin-password');
  const api = async (method, path, body) => {
    const response = await fetch(`${SIS}${path}`, { method, headers: { Authorization: `Bearer ${await tokenOf(admin)}`, 'Content-Type': 'application/json' }, body: body && JSON.stringify(body) });
    if (!response.ok) throw new Error(`${method} ${path}: ${response.status} ${await response.text()}`);
    return response.json();
  };
  const grades = (await api('POST', '/academic/structure/template', { stages: null })).stages.flatMap((s) => s.grades);
  const year = await api('POST', '/academic/years', { code: '2026-2027', starts_on: '2026-08-23', ends_on: '2027-06-24' });
  await api('POST', `/academic/years/${year.id}/status`, { status: 'open' });
  for (const g of grades) await api('POST', '/academic/sections', { grade_id: g.id, code: `${g.code}-1`, capacity: 32, gender: 'girls', campus_unit_id: school.campuses[0].id });
  const rows = schoolFile(grades).slice(0, 13); // طالبة في كل صف
  rows.slice(0, 3).forEach((r) => { // ثلاث أخوات سعوديات، فالفاتورة الواحدة تحمل ثلاثة أرقام هوية
    r[COLUMN.id] = nationalId('1');
    r[COLUMN.id + 1] = 'سعودية';
    r[COLUMN.phone] = rows[0][COLUMN.phone];
    r[COLUMN.phone - 2] = 'عبدالله سعد القحطاني';
  });
  await admin.goto(`${WEB}/students/import`);
  await admin.locator('input[type=file]').first().setInputFiles({ name: 'school.xlsx', mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', buffer: writeSheet([HEADERS, ...rows]) });
  await admin.getByRole('button', { name: /استيراد الطلاب/ }).click({ timeout: 60000 });
  await admin.getByText('استُورد الطلاب').first().waitFor({ timeout: 60000 });
  const setup = await api('GET', `/fees/years/${year.id}/setup`);
  const amounts = [12000, 400, 600, 350];
  await api('PUT', `/fees/years/${year.id}/setup`, {
    version: setup.version, approve: true, options: setup.options, items: setup.items, discount_types: setup.discount_types, plans: setup.plans,
    grades: setup.grades.map((g) => ({ ...g, amounts: setup.items.map((item, i) => ({ item_code: item.code, amount: amounts[i] ?? 100 })) })),
  });

  console.log('التسجيل لدى بيئة المطورين');
  const saved = await api('PUT', '/einvoice/seller', { registration_name: 'Edu Trial School', vat_number: '399999999900003', commercial_registration: '1010010000', street: 'King Fahd Road', building_number: '2322', district: 'Al Malqa', city: 'Riyadh', postal_zone: '13521' });
  check('المدرسة غير مسجلة قبل الرمز', saved.environment === 'sandbox' && saved.problem === 'not_registered');
  const registered = await api('POST', '/einvoice/registration', { otp: OTP });
  check('التسجيل: شهادة التزام، وثلاثة مستندات فحص، وشهادة إنتاج', registered.problem === null, `تنتهي ${registered.certificate_expires_at}`);

  console.log('الإصدار والإبلاغ');
  const preview = await api('GET', `/fees/years/${year.id}/issuing/preview?due_on=${DUE}`);
  const issued = await api('POST', `/fees/years/${year.id}/issuing`, { due_on: DUE, invoices: preview.invoices, total: preview.total });
  const list = (await api('GET', `/fees/invoices?year_id=${year.id}&q=${encodeURIComponent('عبدالله سعد القحطاني')}`)).items;
  const family = await api('GET', `/fees/invoices/${list[0].id}`);
  const books = family.lines.filter((l) => l.tax_rate === 15)[0];
  await api('POST', `/fees/invoices/${family.id}/credit-notes`, { request_id: randomUUID(), reason_code: 'correction', note: 'Trial', lines: [{ invoice_line_id: books.id, amount: books.amount }], release: false });
  const status = await wait(async () => { const s = await api('GET', '/einvoice/status'); return s.pending_count === 0 && s; }, 90, 2);
  const documents = psql(`SELECT icv || ' ' || status || ' ' || coalesce(response->>'reportingStatus', '-') || ' ' || coalesce(response->'validationResults'->>'status', '-') || ' warnings=' || coalesce(jsonb_array_length(response->'validationResults'->'warningMessages'), 0) || coalesce(' ' || last_error, '') FROM einvoice.zatca_document WHERE tenant_id = '${school.tenant_id}' ORDER BY icv`);
  console.log(documents.replace(/^/gm, '    '));
  check('الهيئة قبلت الفواتير كلها والإشعار الدائن', status?.reported_count === issued.invoices + 1 && status.rejected_count === 0, `${status?.reported_count} مستند`);
  const warnings = psql(`SELECT DISTINCT w->>'code' || ': ' || (w->>'message') FROM einvoice.zatca_document d, jsonb_array_elements(d.response->'validationResults'->'warningMessages') w WHERE tenant_id = '${school.tenant_id}'`);
  if (warnings) console.log(warnings);
  const ids = psql(`SELECT count(*) FROM fees.invoice WHERE id = '${family.id}'`);
  check('ومنها فاتورة ثلاث أخوات بثلاثة أرقام هوية', ids === '1' && family.students.length === 3, family.number);
  await browser.close();
}

try { await main(); } catch (e) { console.error(e.message); failed.push('stopped'); }
console.log(failed.length ? `فشل: ${failed.join('، ')}` : '\nالتجربة اكتملت.');
process.exit(failed.length ? 1 : 0);
