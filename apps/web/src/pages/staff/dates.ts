import type { Locale } from '../../i18n';

/** التاريخ بالتقويمين كما في لوحة الشاشات: الميلادي ثم الهجري (أم القرى)، بأرقام لاتينية. */
export function datesOf(date: Date, locale: Locale) {
  const tag = locale === 'ar' ? 'ar-SA' : 'en-GB';
  const gregorian = new Intl.DateTimeFormat(`${tag}-u-ca-gregory-nu-latn`, { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' }).format(date);
  const hijri = new Intl.DateTimeFormat(`${tag}-u-ca-islamic-umalqura-nu-latn`, { day: 'numeric', month: 'long', year: 'numeric' }).format(date);
  return { gregorian, hijri };
}
