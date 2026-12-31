import { DirectionProvider, MantineProvider } from '@mantine/core';
import type { ReactNode } from 'react';
import { LocaleProvider } from './components/locale';
import { currentLocale, directionOf } from './i18n';
import { cssVariables, resolver, theme } from './theme/theme';

/** المزوّدات المشتركة بين التطبيق والاختبارات: الاتجاه والسمة واللغة. */
export function Root({ children }: { children: ReactNode }) {
  return (
    <DirectionProvider initialDirection={directionOf(currentLocale())} detectDirection={false}>
      <MantineProvider theme={theme} cssVariablesResolver={resolver}>
        <style>{cssVariables}</style>
        <LocaleProvider>{children}</LocaleProvider>
      </MantineProvider>
    </DirectionProvider>
  );
}
