import i18n from 'i18next';
import { initReactI18next } from 'react-i18next';
import ar from './ar.json';
import en from './en.json';

export type Locale = 'ar' | 'en';

const storageKey = 'edu.locale';

export const directionOf = (locale: Locale): 'rtl' | 'ltr' => (locale === 'ar' ? 'rtl' : 'ltr');

/** العربية أولًا، إلا إن اختار المستخدم غيرها من قبل أو كان متصفحه بالإنجليزية. */
export function initialLocale(): Locale {
  const saved = localStorage.getItem(storageKey);
  if (saved === 'ar' || saved === 'en') return saved;
  return navigator.language.toLowerCase().startsWith('en') ? 'en' : 'ar';
}

export function applyLocale(locale: Locale): void {
  localStorage.setItem(storageKey, locale);
  document.documentElement.lang = locale;
  document.documentElement.dir = directionOf(locale);
  void i18n.changeLanguage(locale);
}

void i18n.use(initReactI18next).init({
  resources: { ar: { translation: ar }, en: { translation: en } },
  lng: initialLocale(),
  fallbackLng: 'ar',
  keySeparator: false,
  nsSeparator: false,
  interpolation: { escapeValue: false, prefix: '{', suffix: '}' },
});

export const currentLocale = (): Locale => (i18n.language === 'en' ? 'en' : 'ar');

/** نص بلغتين من الخادم: لغة الواجهة، وإن غابت فالأخرى. */
export function localized(text: { ar?: string | null; en?: string | null } | null | undefined, locale: Locale): string {
  if (!text) return '';
  return (locale === 'en' ? text.en || text.ar : text.ar || text.en) ?? '';
}

export default i18n;
