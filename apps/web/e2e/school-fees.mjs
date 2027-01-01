// رسوم مدرسة العرض وحسابها المستقل، وأخطاء ملفها المزروعة، والمستند كما تقرؤه أداة الهيئة: مشترك بين عروض الشريحة 1أ.
import { execFileSync } from 'node:child_process';
import { mkdirSync, rmSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { COLUMN } from './support.mjs';

export const ROOT = join(import.meta.dirname, '..', '..', '..');
export const NATIONALITY = COLUMN.id + 1;
export const GUARDIAN_NAME = COLUMN.phone - 2;
// مبالغ كل مرحلة بترتيبها: الدراسية، والكتب، والأنشطة، والزي
export const FEES = [[12000, 400, 600, 350], [15000, 500, 800, 400], [18000, 650, 900, 450], [21000, 800, 1000, 450]];

export const psql = (sql, database = 'edu_sis') => execFileSync('docker', ['exec', 'edu-erp-postgres-1', 'psql', '-U', 'postgres', '-d', database, '-Atc', sql]).toString().trim();

/** القسط الأول كما تقوله القواعد المعتمدة، محسوبًا بالهللة من الملف نفسه بلا أي كود من الخدمة. */
export function expected(rows, grades, stageOf) {
  const order = (r) => grades.find((g) => g.name.ar === r[COLUMN.grade]).order;
  const total = { invoices: 0, subtotal: 0, discount: 0, tax: 0 };
  const byPhone = new Map();
  for (const family of Map.groupBy(rows, (r) => r[COLUMN.phone]).values()) {
    let sum = 0;
    [...family].sort((a, b) => order(b) - order(a)).forEach((r, i) => {
      const [tuition, books, activities, uniform] = FEES[stageOf(r)].map((x) => x * 100);
      const saudi = r[COLUMN.id][0] === '1';
      const lines = [[tuition * 0.4, i === 0 ? 0 : i === 1 ? 10 : 15, saudi ? 0 : 15], [books, 0, 15], [activities * 0.4, 0, 15], [uniform, 0, 15]];
      for (const [amount, percent, rate] of lines) {
        const discount = Math.round((amount * percent) / 100);
        const tax = Math.round(((amount - discount) * rate) / 100);
        total.subtotal += amount;
        total.discount += discount;
        total.tax += tax;
        sum += amount - discount + tax;
      }
    });
    total.invoices++;
    byPhone.set(family[0][COLUMN.phone], sum / 100);
  }
  for (const key of ['subtotal', 'discount', 'tax']) total[key] /= 100;
  return { ...total, total: Math.round((total.subtotal - total.discount + total.tax) * 100) / 100, byPhone };
}

/** المستند كما وُقّع، في مجلد تقرؤه أداة الهيئة: شهادته من داخله، وتجزئة ما قبله من السجل. */
export function forOfficialTool(name, xml, icv, tenant) {
  const dir = join(ROOT, 'artifacts', 'einvoice', name);
  rmSync(dir, { recursive: true, force: true });
  mkdirSync(dir, { recursive: true });
  writeFileSync(join(dir, `${name}.xml`), xml);
  writeFileSync(join(dir, 'test-certificate.pem'), `-----BEGIN CERTIFICATE-----\n${xml.match(/<ds:X509Certificate>([^<]+)</)[1]}\n-----END CERTIFICATE-----\n`);
  writeFileSync(join(dir, 'pih.txt'), psql(`SELECT invoice_hash FROM einvoice.zatca_document WHERE tenant_id = '${tenant}' AND icv = ${icv - 1}`));
  return dir;
}

/** أخطاء معروفة في أماكن معروفة، ومعها قيمتها الصحيحة. */
export function breakRows(rows) {
  const broken = new Map();
  const spoil = (row, column, value) => {
    broken.set(row, { column, right: rows[row][column] });
    rows[row][column] = value;
  };
  const saudi = (from) => { let r = from; while (rows[r][COLUMN.id][0] !== '1' || broken.has(r)) r++; return r; };
  for (let i = 0; i < 4; i++) { const r = saudi(100 + i * 311); spoil(r, COLUMN.id, `2${rows[r][COLUMN.id].slice(1)}`); }
  for (let i = 0; i < 4; i++) spoil(150 + i * 301, COLUMN.phone, '');
  for (let i = 0; i < 3; i++) spoil(210 + i * 290, COLUMN.grade, 'الثالث عشر');
  for (let i = 0; i < 3; i++) spoil(255 + i * 280, COLUMN.birth, '2016-13-40');
  { const r = saudi(1500); const other = saudi(r + 40); broken.set(other, { column: COLUMN.id, right: rows[other][COLUMN.id] }); rows[other][COLUMN.id] = rows[r][COLUMN.id]; }
  return broken; // والمكرر خطآن: صفه والصف الأصلي
}
