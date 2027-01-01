import { Anchor, Box, Group, Text } from '@mantine/core';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';
import { Logo } from '../../components/common';
import { LanguageSwitch } from '../../components/locale';
import { tokens } from '../../theme/tokens';

/** رأس الصفحات التي يراها من لم يسجّل بعد. */
export function PublicHeader() {
  const { t } = useTranslation();
  return (
    <Box component="header" bg={tokens.color.surface} style={{ borderBottom: `1px solid ${tokens.color.border}` }}>
      <Group maw={1080} mx="auto" px="lg" py={12} justify="space-between">
        <Group gap={10}>
          <Logo size={36} />
          <Text fw={700}>{t('signup.brand')}</Text>
        </Group>
        <Group gap="md">
          <Text fz="sm">
            <Text span fz="sm" visibleFrom="xs">
              {t('signup.have')}{' '}
            </Text>
            <Anchor component={Link} to="/login" fz="sm">
              {t('signup.signIn')}
            </Anchor>
          </Text>
          <LanguageSwitch />
        </Group>
      </Group>
    </Box>
  );
}
