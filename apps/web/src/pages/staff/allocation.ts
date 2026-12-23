import { round2 } from './money';

export interface OpenInvoice {
  id: string;
  number: string;
  outstanding: number;
}

export interface Allocated {
  number: string;
  amount: number;
  left: number;
}

/** كما يوزع الخادم: الفاتورة المختارة أولًا، ثم الأقدم فالأقدم، وما بقي رصيد دائن. القائمة مرتبة من الأقدم. */
export function allocate(invoices: OpenInvoice[], amount: number, chosen: string | null): { parts: Allocated[]; credit: number } {
  const order = [...invoices.filter((i) => i.id === chosen), ...invoices.filter((i) => i.id !== chosen)];
  const parts: Allocated[] = [];
  let left = amount;
  for (const invoice of order) {
    if (left <= 0) break;
    const part = Math.min(left, invoice.outstanding);
    parts.push({ number: invoice.number, amount: part, left: round2(invoice.outstanding - part) });
    left = round2(left - part);
  }
  return { parts, credit: left };
}
