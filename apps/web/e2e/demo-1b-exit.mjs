// معيار الخروج من الشريحة 1ب (docs/phase1b-build-plan-ar.md، القسم 1) في عرض واحد: يشغّل عروض المراحل على المنظومة المحلية واحدًا
// بعد الآخر، ويقرأ نتيجة ما يأخذ وقتًا طويلًا من آخر تشغيل كامل له، ويطبع كل بند ودليله. بند بلا دليل أو بدليل ناقص يُسقط العرض.
//
//   cd apps/web && npm run demo:1b-exit          (نحو نصف ساعة. ONLY=1b-stage5,subscription يشغّل ما سُمّي وحده ويقرأ الباقي من سجله)
//
// الطويل، قبل هذا العرض: tests/year/run.sh وFULL=1 tests/load/pilot.sh وscripts/region-loss-drill.sh.
// واعتماد الهيئة يحتاج النواة على بيئة المطورين: ONLY=zatca-clearance بعد تشغيلها بإعداد Billing__EInvoiceEnvironment=sandbox.
import { spawn } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync, statSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { sleep } from './support.mjs';

const HERE = dirname(fileURLToPath(import.meta.url));
const ROOT = join(HERE, '../../..');
const OUT = join(ROOT, 'artifacts/1b-exit');
mkdirSync(OUT, { recursive: true });

const count = (n) => Number(n).toLocaleString('en');
const demo = (name, ...evidence) => ({ name, evidence, command: ['node', [join(HERE, `demo-${name}.mjs`)]] });
/** أول سطر ✓ فيه هذا النص، وما قيس بعده. */
const proof = (log, text) => log.split('\n').find((l) => l.includes('✓') && l.includes(text))?.trim();
/** نتيجة محفوظة من تشغيل طويل: test يرجع السطور، أو يرمي بما نقص. */
const saved = (path, test) => ({ name: path, saved: join(ROOT, 'artifacts', path), test });
const need = (ok, text) => { if (!ok) throw new Error(text); return `✓ ${text}`; };

const year = saved('year/summary.json', (y) => [
  need(y.differences === 0 && y.to >= '2027-08-23', `عام كامل ${y.from} → ${y.to} لمجموعة ومدرسة مستقلة: ${count(y.checks)} فحصًا مع الدفتر المستقل، والفروق ${y.differences}`),
]);
const CRITERIA = [
  ['1', 'النتائج', [demo('1b-stage1', 'كل نتيجة منشورة تطابق حسابًا مستقلًا', 'إشعار النتيجة وصل جوال ولي الأمر', 'ولي الأمر يفتح نتيجة ابنته'), year]],
  ['2', 'الوثائق', [demo('1b-stage2', 'الشهادة بلغتين', 'الرمز على الورقة يفتح صفحة التحقق', 'معدل مرفوع على الورقة يُكتشف')]],
  ['3', 'القبول', [demo('1b-stage3', 'أُرسل الطلب بمستنداته', 'كل ما كتبه ولي الأمر انتقل كما هو', 'سُجّلت برقمها وصدرت فاتورتها')]],
  ['4', 'التواصل', [demo('1b-stage4', 'أُرسلت في الخلفية', 'التقرير: من قرأها', 'والمحسوب من الباقة')]],
  ['5', 'الرسوم', [demo('1b-stage5', 'دُفع من البنك', 'رد جزئي', 'الكشفان متطابقان')]],
  ['6', 'البيع دون تدخل', [demo('1b-stage7', 'المدرسة أنشأت نفسها', 'سُدد من البنك فبدأ الاشتراك', 'وصدرت فاتورتنا الضريبية'), demo('zatca-clearance', 'الهيئة اعتمدت الفاتورة')]],
  ['7', 'دورة حياة الاشتراك', [{ name: 'subscription', evidence: [], command: ['bash', [join(ROOT, 'tests/subscription/run.sh')]] },
    saved('subscription/summary.json', (s) => [need(s.differences === 0, `من ${s.from} إلى ${s.to} على ساعة متحركة: ${count(s.checks)} فحصًا، والفروق ${s.differences}`)])]],
  ['8', 'المجموعات', [demo('1b-stage8', 'والخطة المتكاملة وُقّعت', 'وخصمها في فاتورتها الأولى', 'والأب يراهما بحساب واحد', 'كل صف من بياناتها باقٍ معها'), year]],
  ['9', 'الأحمال', [saved('load-full/results.json', (r) => {
    const days = { login: 'الدخول', morning: 'صباح الحضور', issue: 'إصدار القسط', due: 'يوم الاستحقاق', results: 'نشر النتائج' };
    const ms = (n) => Math.round(n ?? 0);
    return [
      need(r.size.students >= 240_000, `${r.size.schools} مدرسة و${count(r.size.students)} طالب و${count(r.size.sections)} شعبة`),
      ...Object.entries(days).map(([key, name]) => need(r[key] && r[key].broken.length === 0,
        `${name}: ${[r[key]?.read && r[key].read.count > 0 && `قراءة p95 ${ms(r[key].read['p(95)'])}`, r[key]?.write?.count > 0 && `كتابة p95 ${ms(r[key].write['p(95)'])}`].filter(Boolean).join('، ')} م.ث`)),
    ];
  })]],
  ['—', 'الجاهزية للإطلاق (المرحلة 9)', [demo('1b-stage9', 'أخرجت جوالها الضائع', 'من اطّلع على ملف الطالبة', 'الحذف: طالب غادر', 'أعلنت العطل وحدها'),
    saved('region-loss/summary.json', (d) => [
      need(d.first_payment_after_s < 24 * 3600 && d.lag_ms.max_ms < 15 * 60_000, `فقدان المنطقة: النسخة متأخرة ${d.lag_ms.max_ms} م.ث على الأكثر، وأول دفعة بعد ${d.first_payment_after_s} ث من التشغيل عند المزوّد الثاني`),
    ])]],
];

const run = ([command, args], log) => new Promise((resolve) => {
  const child = spawn(command, args, { cwd: ROOT, env: { ...process.env, SKIP_SDK: process.env.SKIP_SDK ?? '1' } });
  let text = '';
  for (const s of [child.stdout, child.stderr]) s.on('data', (d) => (text += d));
  child.on('exit', (code) => { writeFileSync(log, `${text}\nexit ${code}\n`); resolve(); });
});

const only = process.env.ONLY?.split(',');
const byDefault = (name) => name !== 'zatca-clearance';
for (const step of CRITERIA.flatMap(([, , steps]) => steps).filter((s) => s.command)) {
  if (!(only ? only.includes(step.name) : byDefault(step.name))) continue;
  process.stdout.write(`… ${step.name}`);
  const started = Date.now();
  await run(step.command, join(OUT, `${step.name}.log`));
  console.log(` (${Math.round((Date.now() - started) / 1000)} ث)`);
  await sleep(Math.max(0, 31_000 - (Date.now() - started))); // رمز المصادقة لا يُقبل مرتين
}

const on = (path) => new Intl.DateTimeFormat('en-CA', { timeZone: 'Asia/Riyadh', dateStyle: 'short', timeStyle: 'short', hour12: false }).format(statSync(path).mtime).replace(',', '');
let short = 0;
for (const [n, title, steps] of CRITERIA) {
  console.log(`\n${n}  ${title}`);
  for (const step of steps) {
    const path = step.saved ?? join(OUT, `${step.name}.log`);
    try {
      if (!existsSync(path)) throw new Error('لم يُشغَّل بعد');
      const text = readFileSync(path, 'utf8');
      if (step.test) {
        step.test(JSON.parse(text)).forEach((line) => console.log(`   ${line}`));
      } else {
        const [passed, broken] = [text.split('✓').length - 1, text.split('\n').filter((l) => l.includes('✗'))];
        if (broken.length || !text.trimEnd().endsWith('exit 0')) throw new Error(broken[0]?.trim() ?? 'توقف قبل نهايته');
        console.log(`   ✓ ${step.name}${passed ? `: ${passed} فحصًا` : ''}، ${on(path)}`);
        for (const e of step.evidence) {
          const line = proof(text, e);
          if (!line) throw new Error(`لا دليل فيه: ${e}`);
          console.log(`     ${line.slice(0, 170)}`);
        }
      }
    } catch (e) {
      short++;
      console.log(`   ✗ ${step.name}: ${e.message}`);
    }
  }
}
console.log(short ? `\nناقص: ${short}` : '\nمعيار الخروج من 1ب كامل.');
process.exit(short ? 1 : 0);
