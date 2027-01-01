import { Alert, Box, Group, Paper, Text, Title } from '@mantine/core';
import type { ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { Logo } from '../../../components/common';
import { LanguageSwitch, useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { tokens } from '../../../theme/tokens';
import { isolate } from '../../staff/ui';
import type { PageInfo } from './session';

/** أعلى الصفحة شعار المدرسة واسمها، والمحتوى بعرض جوال ولو في شاشة كبيرة. */
export function ApplyFrame({ page, section, children }: { page?: PageInfo; section: string; children: ReactNode }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  return (
    <Box mih="100vh">
      <Box component="header" bg={tokens.color.surface} style={{ borderBottom: `1px solid ${tokens.color.border}` }}>
        <Group maw={560} mx="auto" px="md" py={12} justify="space-between" wrap="nowrap">
          <Group gap={12} wrap="nowrap" miw={0}>
            {page?.logo ? <img src={`/api/sis/${page.logo.path}`} alt="" style={{ width: 40, height: 40, objectFit: 'contain', flexShrink: 0 }} /> : <Logo size={40} />}
            <div style={{ minWidth: 0 }}>
              <Text fw={700} truncate>
                {localized(page?.school, locale)}
              </Text>
              <Text fz="sm" c="dimmed">
                {section}
              </Text>
            </div>
          </Group>
          <LanguageSwitch />
        </Group>
      </Box>
      <Box component="main" maw={560} mx="auto" p="md" pb={40} style={{ display: 'flex', flexDirection: 'column', gap: tokens.space.lg }}>
        {page?.trial && (
          <Alert color="yellow" variant="light" data-testid="trial-mark">
            {t('apply.trial')}
          </Alert>
        )}
        {children}
      </Box>
    </Box>
  );
}

export function Panel({ title, hint, children }: { title?: ReactNode; hint?: ReactNode; children?: ReactNode }) {
  return (
    <Paper withBorder radius="lg" p="md" style={{ borderColor: tokens.color.border }}>
      {title && (
        <Title order={2} fz={tokens.font.size.h3}>
          {title}
        </Title>
      )}
      {hint && (
        <Text c="dimmed" mt={4}>
          {hint}
        </Text>
      )}
      {children}
    </Paper>
  );
}

export function Line({ label, value, strong }: { label: ReactNode; value: ReactNode; strong?: boolean }) {
  return (
    <Group justify="space-between" wrap="nowrap" align="baseline" py={10} style={{ borderTop: `1px solid ${tokens.color.divider}` }}>
      <Text c={strong ? undefined : 'dimmed'} fw={strong ? 700 : 400}>
        {label}
      </Text>
      <Text fw={strong ? 700 : 600} ta="end" style={{ overflowWrap: 'anywhere' }}>
        {value}
      </Text>
    </Group>
  );
}

// المواعيد بتوقيت المدرسة أينما كان من يقرؤها
export function moment(iso: string, locale: 'ar' | 'en'): string {
  return new Intl.DateTimeFormat(`${locale === 'ar' ? 'ar-SA' : 'en-GB'}-u-ca-gregory-nu-latn`, { weekday: 'long', day: 'numeric', month: 'long', hour: 'numeric', minute: '2-digit', timeZone: 'Asia/Riyadh' }).format(new Date(iso));
}

export function countryName(code: string | null | undefined, locale: 'ar' | 'en'): string {
  if (!code) return '—';
  try {
    return new Intl.DisplayNames([locale], { type: 'region' }).of(code) ?? code;
  } catch {
    return code;
  }
}

/** الجوال كما يعرفه صاحبه: 05XX XXX XXX. */
export const localPhone = (e164: string) => isolate(e164.replace(/^\+966(\d{2})(\d{3})(\d{4})$/, '0$1 $2 $3'));
