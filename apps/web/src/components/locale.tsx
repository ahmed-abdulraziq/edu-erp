import { Button, useDirection } from '@mantine/core';
import { createContext, useCallback, useContext, useEffect, useMemo, useState, type ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { opsApi, staffApi, studentApi } from '../api/client';
import { sessions } from '../auth/session';
import { applyLocale, currentLocale, directionOf, type Locale } from '../i18n';

interface LocaleState {
  locale: Locale;
  setLocale: (locale: Locale) => void;
}

const LocaleContext = createContext<LocaleState>({ locale: 'ar', setLocale: () => undefined });

/** اللغة واتجاه الصفحة معًا، وتُحفظ لغة المستخدم في حسابه (لغة رسائله) إن كان داخلًا. */
export function LocaleProvider({ children }: { children: ReactNode }) {
  const [locale, setState] = useState<Locale>(currentLocale());
  const { setDirection } = useDirection();

  useEffect(() => {
    applyLocale(locale);
    setDirection(directionOf(locale));
  }, [locale, setDirection]);

  const setLocale = useCallback((next: Locale) => {
    setState(next);
    for (const api of [staffApi, opsApi, studentApi]) {
      if (sessions.get(api.app)) void api.core.PUT('/auth/me/locale', { body: { locale: next } }).catch(() => undefined);
    }
  }, []);

  const value = useMemo(() => ({ locale, setLocale }), [locale, setLocale]);
  return <LocaleContext.Provider value={value}>{children}</LocaleContext.Provider>;
}

export const useLocale = () => useContext(LocaleContext);

export function LanguageSwitch({ variant = 'default', color = 'gray' }: { variant?: 'default' | 'subtle'; color?: string }) {
  const { t } = useTranslation();
  const { locale, setLocale } = useLocale();
  const next: Locale = locale === 'ar' ? 'en' : 'ar';
  return (
    <Button
      variant={variant}
      color={color}
      c={color === 'gray' ? undefined : color}
      size="sm"
      onClick={() => setLocale(next)}
      aria-label={t('lang.switchLabel')}
      lang={next}
      data-testid="language-switch"
    >
      {t('lang.switch')}
    </Button>
  );
}
