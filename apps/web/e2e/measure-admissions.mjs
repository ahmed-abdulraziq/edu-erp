// زمن نقاط القبول على مدرسة فيها 2,000 طلب، بعد عرض المرحلة 3 (يطبع tenant في آخره):
//   cd apps/web && node e2e/measure-admissions.mjs <tenant>
// ينسخ الطلبات في القاعدة المحلية ثم يحذف ما نسخه.
import { apiSignIn, check, failed, json, SIS, wait } from './support.mjs';
import { psql } from './school-fees.mjs';

const tenant = process.argv[2];
if (!/^[0-9a-f-]{36}$/.test(tenant ?? '')) throw new Error('node e2e/measure-admissions.mjs <tenant>');
const slug = psql(`SELECT slug FROM admission.settings WHERE tenant_id = '${tenant}'`);
const suffix = slug.split('-').at(-1);
const token = await apiSignIn(`admissions.${suffix}@pilot.test`, 'demo-admin-password', 'staff-portal');
const copies = `tenant_id = '${tenant}' AND note = 'measure'`;
psql(`INSERT INTO admission.application (id, tenant_id, academic_year_id, grade_id, phone, locale, legal_name, birth_date, gender, nationality, id_type, id_number, guardian_name, relationship, payer, status, number, submitted_at, retention_days, note)
  SELECT gen_random_uuid(), tenant_id, academic_year_id, grade_id, '+9665' || lpad((n % 1500)::text, 8, '0'), locale, legal_name, birth_date, gender, nationality, id_type, lpad(n::text, 10, '1'), guardian_name, relationship, 'applicant', 'submitted', 'ADM-2026-9' || lpad(n::text, 5, '0'), now() - n * interval '1 minute', 90, 'measure'
  FROM (SELECT * FROM admission.application WHERE tenant_id = '${tenant}' AND submitted_at IS NOT NULL ORDER BY created_at LIMIT 1) a, generate_series(1, 2000) n;
  ANALYZE admission.application`);

try {
  const auth = { headers: { Authorization: `Bearer ${token}` } };
  const one = psql(`SELECT id FROM admission.application WHERE ${copies} LIMIT 1`);
  for (const [name, path, options] of [
    ['الصفحة العامة', `/apply/${slug}`, {}],
    ['قائمة الطلبات', '/admissions?status=submitted', auth],
    ['بحث في الطلبات', `/admissions?status=submitted&q=${encodeURIComponent('المطيري')}`, auth],
    ['طلب واحد', `/admissions/${one}`, auth],
  ]) {
    await wait(() => json(`${SIS}${path}`, options).catch(() => undefined), 70, 2); // إحماء، وقد يكون العرض استهلك حد الدقيقة
    const times = [];
    for (let i = 0; i < 100; i++) {
      const at = performance.now();
      await json(`${SIS}${path}`, options);
      times.push(performance.now() - at);
    }
    times.sort((a, b) => a - b);
    check(`${name}: p95 تحت 300 م.ث`, times[94] < 300, `p50 ${times[49].toFixed(0)}، p95 ${times[94].toFixed(0)} م.ث`);
  }
} finally {
  psql(`DELETE FROM admission.application WHERE ${copies}`);
}
process.exit(failed.length ? 1 : 0);
