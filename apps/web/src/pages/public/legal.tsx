import { Anchor, Box, Group, Stack, Text, Title } from '@mantine/core';
import type { ReactElement } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';
import { Logo } from '../../components/common';
import { LanguageSwitch, useLocale } from '../../components/locale';
import { tokens } from '../../theme/tokens';
import { isolate } from '../staff/ui';
import { legal, legalVersion } from './legalText';

/** وسوم الشروط والخصوصية داخل نص مترجم. تفتح في لسان جديد فلا يضيع ما كُتب في النموذج. */
export const legalLinks = (): Record<string, ReactElement> => ({
  terms: <Anchor component={Link} to="/terms" target="_blank" inherit />,
  privacy: <Anchor component={Link} to="/privacy" target="_blank" inherit />,
});

export function LegalPage({ kind }: { kind: 'terms' | 'privacy' }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  return (
    <Box mih="100vh">
      <Box component="header" bg={tokens.color.surface} style={{ borderBottom: `1px solid ${tokens.color.border}` }}>
        <Group maw={760} mx="auto" px="lg" py={12} justify="space-between">
          <Group gap={10}>
            <Logo size={36} />
            <Text fw={700}>{t('signup.brand')}</Text>
          </Group>
          <LanguageSwitch />
        </Group>
      </Box>
      <Stack component="main" maw={760} mx="auto" p={{ base: 'md', sm: 'xl' }} gap="lg">
        <div>
          <Title order={1} fz={tokens.font.size.h1}>
            {t(`legal.${kind}`)}
          </Title>
          <Text c="dimmed" mt={4}>
            {t('legal.draft', { version: isolate(legalVersion) })}
          </Text>
        </div>
        {legal[kind].map((s) => (
          <section key={s.title.en}>
            <Title order={2} fz={tokens.font.size.h3}>
              {s.title[locale]}
            </Title>
            {s.text[locale].map((p) => (
              <Text key={p} mt="xs" lh={1.9}>
                {p}
              </Text>
            ))}
          </section>
        ))}
        <Anchor component={Link} to="/signup">
          {t('legal.back')}
        </Anchor>
      </Stack>
    </Box>
  );
}
