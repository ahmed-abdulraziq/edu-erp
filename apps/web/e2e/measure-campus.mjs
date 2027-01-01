// زمن شاشات موظف مقصور على فرع، ومعه زمن المدير على الشاشات نفسها، في مدرسة كبيرة من عرض سابق:
//   cd apps/web && node e2e/measure-campus.mjs <tenant> <admin email>
// يدعو موظفًا جديدًا بدور للقراءة على أول فرع، ولا يغيّر غير ذلك.
import { apiSignIn, check, CORE, failed, invitationLink, json, post, SIS, sleep, wait } from './support.mjs';
import { psql } from './school-fees.mjs';

const [tenant, email] = process.argv.slice(2);
if (!/^[0-9a-f-]{36}$/.test(tenant ?? '') || !email) throw new Error('node e2e/measure-campus.mjs <tenant> <admin email>');
const PASSWORD = 'demo-admin-password';
const admin = await apiSignIn(email, PASSWORD, 'staff-portal');

const campus = (await json(`${CORE}/campuses`, { headers: { Authorization: `Bearer ${admin}` } }))[0];
const mark = Date.now().toString(36);
const role = await post(`${CORE}/roles`, { name: { ar: `قياس ${mark}`, en: mark }, permissions: ['sis.student.read', 'sis.attendance.read', 'sis.results.read', 'sis.fees.read'] }, admin);
const employee = `measure.${mark}@pilot.test`;
await post(`${CORE}/staff/invitations`, { email: employee, display_name: { ar: 'موظفة قياس', en: 'Measure' }, role: role.code, campus_id: campus.id, kind: 'staff', locale: 'ar' }, admin);
await post(`${CORE}/auth/invitations/accept`, { token: new URL(await invitationLink(employee)).searchParams.get('token'), password: PASSWORD });
const near = await apiSignIn(employee, PASSWORD, 'staff-portal');

const student = psql(`SELECT e.student_id FROM student.enrollment e JOIN student.placement p ON p.enrollment_id = e.id AND p.valid_to IS NULL
  WHERE e.tenant_id = '${tenant}' AND p.campus_unit_id = '${campus.id}' AND EXISTS (SELECT 1 FROM fees.invoice_line l WHERE l.student_id = e.student_id) LIMIT 1`);
const day = psql(`SELECT max(session_date) FROM attendance.session WHERE tenant_id = '${tenant}'`);
const SCREENS = [
  ['لوحة المدرسة: الطلاب', '/students/summary'],
  ['لوحة المدرسة: التحصيل', '/fees/summary'],
  ['قائمة الطلاب', '/students?page_size=50'],
  ['بحث باسم', `/students?q=${encodeURIComponent('محمد')}`],
  ['ملف طالب', `/students/${student}`],
  ['رسوم طالب', `/students/${student}/fees`],
  ['نتائج طالب', `/students/${student}/results`],
  ['حضور اليوم', `/attendance/sections?date=${day}`],
  ['حد الغياب', '/attendance/absence-limits'],
  ['الفواتير', '/fees/invoices?page_size=50'],
  ['حسابات أولياء الأمور', `/fees/accounts?q=${encodeURIComponent('محمد')}`],
  ['تقرير الأعداد', '/reports/students'],
  ['تقرير الحضور', '/reports/attendance'],
  ['تقرير التحصيل', '/reports/collection'],
  ['تقرير المتأخرات', '/reports/arrears'],
];

async function time(path, token) {
  const options = { headers: { Authorization: `Bearer ${token}` } };
  await wait(() => json(`${SIS}${path}`, options).catch(() => undefined), 70, 2);
  const times = [];
  for (let i = 0; i < 20; i++) {
    const at = performance.now();
    await json(`${SIS}${path}`, options).catch(async (e) => { if (!/429/.test(String(e))) throw e; await sleep(5000); });
    times.push(performance.now() - at);
  }
  times.sort((a, b) => a - b);
  return { p50: times[9], p95: times[18] };
}

console.log(`الفرع: ${campus.name.ar}`);
for (const [name, path] of SCREENS) {
  const school = await time(path, admin);
  const branch = await time(path, near);
  check(`${name}: p95 تحت 300 م.ث`, branch.p95 < 300, `الفرع p50 ${branch.p50.toFixed(0)}، p95 ${branch.p95.toFixed(0)} م.ث. المدير p95 ${school.p95.toFixed(0)}`);
}
process.exit(failed.length ? 1 : 0);
