/** المبالغ بأرقام لاتينية وفواصل آلاف: الصحيح بلا كسور كما في لوحة الشاشات، وما فيه هللات بخانتين. */
export function money(value: number): string {
  const digits = Number.isInteger(Math.round(value * 100) / 100) ? 0 : 2;
  const text = new Intl.NumberFormat('en-US', { minimumFractionDigits: digits, maximumFractionDigits: digits }).format(Math.abs(value));
  return value < 0 ? `\u2066−${text}\u2069` : `\u2066${text}\u2069`;
}

export const round2 = (value: number) => Math.round((value + Number.EPSILON) * 100) / 100;

export const timeOf = (iso: string) => new Intl.DateTimeFormat('en-GB', { hour: '2-digit', minute: '2-digit', timeZone: 'Asia/Riyadh' }).format(new Date(iso));

/** بعد كم يوم أو قبل كم، بصيغة اللغة وجمعها الصحيح. */
export function daysFromNow(iso: string, locale: 'ar' | 'en'): { days: number; text: string } {
  const today = new Intl.DateTimeFormat('en-CA', { timeZone: 'Asia/Riyadh' }).format(new Date());
  const days = Math.round((Date.parse(iso) - Date.parse(today)) / 86_400_000);
  return { days, text: new Intl.RelativeTimeFormat(`${locale}-u-nu-latn`, { numeric: 'auto' }).format(days, 'day') };
}

/** مبلغ يكتبه الموظف: أرقام لاتينية أو عربية، بفواصل أو بدونها. فارغ أو غير صحيح: لا شيء. */
export function parseMoney(text: string): number | null {
  const latin = text.replace(/[٠-٩]/g, (d) => String('٠١٢٣٤٥٦٧٨٩'.indexOf(d))).replace(/٫/g, '.').replace(/[,٬\s]/g, '');
  return /^\d{1,8}(\.\d{1,2})?$/.test(latin) ? Number(latin) : null;
}
