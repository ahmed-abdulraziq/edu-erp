/** المبالغ بأرقام لاتينية وفواصل آلاف: الصحيح بلا كسور كما في لوحة الشاشات، وما فيه هللات بخانتين. */
export function money(value: number): string {
  const digits = Number.isInteger(Math.round(value * 100) / 100) ? 0 : 2;
  const text = new Intl.NumberFormat('en-US', { minimumFractionDigits: digits, maximumFractionDigits: digits }).format(Math.abs(value));
  return value < 0 ? `\u2066−${text}\u2069` : `\u2066${text}\u2069`;
}

export const round2 = (value: number) => Math.round((value + Number.EPSILON) * 100) / 100;

export const timeOf = (iso: string) => new Intl.DateTimeFormat('en-GB', { hour: '2-digit', minute: '2-digit' }).format(new Date(iso));
