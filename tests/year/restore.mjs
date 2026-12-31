// تمرين استعادة داخل المحاكاة: مدرسة بأربعة أشهر من التاريخ، ويوم كامل من الفواتير والدفعات بعد النسخة الكاملة، ثم خطأ يمسها.
// تُستعاد نسخة مؤقتة إلى آخر اليوم، وتُنقل المدرسة وحدها، ثم تكمل عملها. وبعد أول إيصال جديد ترفض الأداة العودة.
import { execFileSync, spawnSync } from 'node:child_process';
import { join } from 'node:path';

const ROOT = join(import.meta.dirname, '..', '..');
const TOOL = join(ROOT, 'tools', 'tenant-restore', 'bin', 'Release', 'net10.0', 'edu-tenant-restore.dll');
const IMAGE = process.env.SEM_PG_IMAGE;
const live = (db) => `Host=localhost;Port=${process.env.SEM_PG_PORT};Database=${db};Username=postgres;Password=postgres;Pooling=false`;
const scratch = (db) => `Host=localhost;Port=${process.env.SEM_SCRATCH_PORT};Database=${db};Username=postgres;Password=postgres;Pooling=false`;
const docker = (...args) => execFileSync('docker', args, { stdio: ['ignore', 'pipe', 'pipe'] }).toString().trim();
const tool = (...args) => {
  const run = spawnSync('dotnet', [TOOL, ...args], { encoding: 'utf8', maxBuffer: 64 << 20 });
  return { code: run.status, out: run.stdout, err: run.stderr };
};
const snapshot = (db, tenant) => {
  const { code, out, err } = tool('snapshot', '--db', live(db), '--tenant', tenant);
  if (code !== 0) throw new Error(err || out);
  return JSON.parse(out);
};
const different = (a, b) => Object.keys({ ...a, ...b }).filter((t) => a[t] !== b[t]);

export function backup({ say }) {
  docker('exec', '-e', 'PGPASSWORD=postgres', 'edu-sem-pg', 'env', '-u', 'LD_PRELOAD', 'pg_basebackup', '-U', 'postgres', '-D', '/backup/base', '-X', 'stream', '-c', 'fast');
  say('نسخة كاملة قبل اليوم');
}

export async function drill({ pg, sis, say, check, same, until, each, big, small, sleep }) {
  await until('هدوء الطوابير', () => sis(`SELECT (SELECT count(*) FROM fees.guardian_message WHERE status = 'waiting') + (SELECT count(*) FROM attendance.notice WHERE status = 'waiting')
    + (SELECT count(*) FROM einvoice.zatca_document WHERE status = 'pending') + (SELECT count(*) FROM platform.outbox WHERE published_at IS NULL)`) === '0');
  const day = sis(`SELECT (SELECT count(*) FROM fees.invoice WHERE tenant_id = '${big.id}' AND issued_at > now() - interval '20 hours'), (SELECT count(*) FROM fees.payment WHERE tenant_id = '${big.id}' AND received_at > now() - interval '20 hours')`).split('|');
  await sleep(1100);
  const point = pg('postgres', 'SELECT now()');
  await sleep(1100);
  const before = { sis: snapshot('edu_sis', big.id), core: snapshot('edu_core', big.id) };

  // الخطأ يمس المدرسة، وغيرها يعمل
  sis(`BEGIN; UPDATE student.student SET legal_name = '{"ar":"خطأ"}' WHERE tenant_id = '${big.id}'; DELETE FROM attendance.entry WHERE tenant_id = '${big.id}';
    UPDATE student.guardian_link SET is_financially_responsible = false WHERE tenant_id = '${big.id}'; COMMIT`);
  pg('edu_core', `UPDATE identity.profile SET status = 'ended', valid_to = current_date + 1 WHERE tenant_id = '${big.id}' AND kind = 'staff'`);
  const open = small.ledger.invoices.filter((i) => i.id && i.total - i.credited - i.paid > 0).slice(0, 3);
  for (const invoice of open) await small.payAtTill(invoice, 1);
  await small.closeTill();
  await until('رسائل الإيصالات', () => sis("SELECT count(*) FROM fees.guardian_message WHERE status = 'waiting'") === '0');
  await until('نشر الأحداث', () => sis('SELECT count(*) FROM platform.outbox WHERE published_at IS NULL') === '0');
  const other = { sis: snapshot('edu_sis', small.id), core: snapshot('edu_core', small.id) };
  check('الخطأ غيّر المدرسة', different(before.sis, snapshot('edu_sis', big.id)).length >= 3);

  // نسخة مؤقتة إلى النقطة
  const started = performance.now();
  const segment = pg('postgres', 'SELECT pg_walfile_name(pg_switch_wal())');
  await until('أرشفة السجل', () => pg('postgres', `SELECT coalesce(last_archived_wal >= '${segment}', false) FROM pg_stat_archiver`) === 't');
  docker('run', '--rm', '-v', 'edu-sem-backup:/backup', IMAGE, 'sh', '-c', 'rm -rf /backup/scratch && cp -a /backup/base /backup/scratch && touch /backup/scratch/recovery.signal');
  docker('run', '-d', '--name', 'edu-sem-scratch', '-p', `${process.env.SEM_SCRATCH_PORT}:5432`, '-e', 'PGDATA=/backup/scratch', '-v', 'edu-sem-wal:/archive:ro', '-v', 'edu-sem-backup:/backup', IMAGE,
    '-c', 'max_connections=200', '-c', 'archive_mode=off', '-c', 'restore_command=cp /archive/%f %p', '-c', `recovery_target_time=${point}`, '-c', 'recovery_target_action=promote');
  await until('استعادة النسخة المؤقتة', () => { try { return pg('postgres', 'SELECT NOT pg_is_in_recovery()', process.env.SEM_SCRATCH_PORT) === 't'; } catch { return false; } }, 120);
  const recovered = performance.now();

  for (const db of ['edu_sis', 'edu_core']) {
    const { code, out, err } = tool('restore', '--source', scratch(db), '--target', live(db), '--tenant', big.id);
    same(`استعادة ${db}`, code, 0);
    if (code) console.log(out, err);
  }
  const seconds = ((performance.now() - started) / 1000).toFixed(0);
  same('كل جدول كما كان عند النقطة', [different(before.sis, snapshot('edu_sis', big.id)), different(before.core, snapshot('edu_core', big.id))], [[], []]);
  same('المدرسة الأخرى لم تُمس، وعملها بعد النقطة باقٍ', [different(other.sis, snapshot('edu_sis', small.id)), different(other.core, snapshot('edu_core', small.id))], [[], []]);
  const run = (await big.admin.call('POST', '/fees/reconciliation')).last;
  same('المطابقة بعد الاستعادة', [run.difference_count, Math.round(run.outstanding * 100)], [0, big.ledger.totals().outstanding]);
  await each(big.ledger.guardians.values(), (g) => big.compareGuardian(g.phone));
  drill.point = point;
  const rows = Object.values(before.sis).reduce((s, v) => s + Number(v.split(':')[0]), 0);
  say(`استعادة مدرسة بعد يوم فيه ${day[0]} فاتورة و${day[1]} دفعة: ${rows} صفًا في ${seconds} ث (النسخة المؤقتة ${((recovered - started) / 1000).toFixed(0)} ث)، وتطابق كل حساب`);
}

/** في اليوم التالي أصدرت المدرسة إيصالات: العودة إلى النقطة تمحوها، فتُرفض. */
export function refused({ say, same, big }) {
  const before = snapshot('edu_sis', big.id);
  const { code } = tool('restore', '--source', scratch('edu_sis'), '--target', live('edu_sis'), '--tenant', big.id);
  same('العودة بعد مستند مالي جديد مرفوضة ولا تغيّر شيئًا', [code, different(before, snapshot('edu_sis', big.id))], [3, []]);
  docker('rm', '-f', 'edu-sem-scratch');
  say(`العودة إلى النقطة مرفوضة بعد مستندات اليوم (رمز ${code})`);
}
