// الفحوص كما تكتبها المحاكاتان: كل فرق يُسجَّل بيومه وبما في المنتج وما في الدفتر، والتشغيل يكمل ليُرى أين يبدأ وإلى أين يمتد.
import { today } from './world.mjs';

export const failed = [];
export const tally = { checks: 0 };
export const check = (label, ok, detail = '') => {
  tally.checks++;
  if (!ok) {
    failed.push(`${today} ${label}: ${detail}`);
    if (failed.length <= 30) console.log(`  ✗ ${label}: ${detail}`);
  }
  return ok;
};
export const say = (text) => console.log(`${today}  ${text}`);
export const same = (label, product, ledger) => check(label, JSON.stringify(product) === JSON.stringify(ledger), `المنتج ${JSON.stringify(product)}، والدفتر ${JSON.stringify(ledger)}`);
