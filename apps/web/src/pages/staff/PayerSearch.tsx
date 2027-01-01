import { Group, Text, TextInput, UnstyledButton } from '@mantine/core';
import { useDebouncedValue } from '@mantine/hooks';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { staffApi, unwrap } from '../../api/client';
import { ErrorAlert, useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { tokens } from '../../theme/tokens';
import { money } from './money';
import { Card } from './ui';

/** البحث عن ولي أمر باسمه أو باسم ابنه أو برقمه أو برقم فاتورة. */
export function PayerSearch({ onPick }: { onPick: (id: string) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [text, setText] = useState('');
  const [q] = useDebouncedValue(text.trim(), 250);
  const found = useLoad(() => (q.length >= 2 ? unwrap(staffApi.sis.GET('/fees/accounts', { params: { query: { q } } })) : Promise.resolve(null)), [q]);
  return (
    <div>
      <TextInput type="search" label={t('collect.search')} description={t('collect.searchHint')} value={text} onChange={(e) => setText(e.currentTarget.value)} />
      <ErrorAlert error={found.error} />
      {text.trim().length >= 2 && found.data && (
        <Card mt="xs" role="listbox" aria-label={t('collect.search')}>
          {found.data.length === 0 && (
            <Text p="md" c="dimmed">
              {t('collect.noMatch')}
            </Text>
          )}
          {found.data.map((a) => (
            <UnstyledButton key={a.guardian_id} role="option" aria-selected={false} w="100%" px="lg" py="sm" mih={tokens.size.control} style={{ borderBottom: `1px solid ${tokens.color.divider}` }}
              onClick={() => (setText(''), onPick(a.guardian_id))}>
              <Group justify="space-between" wrap="nowrap">
                <div style={{ minWidth: 0 }}>
                  <Text fw={600}>{localized(a.guardian, locale)}</Text>
                  <Text fz="sm" c="dimmed">
                    {a.students.map((s) => localized(s, locale)).join(' · ')}
                  </Text>
                </div>
                <Text fw={600} style={{ whiteSpace: 'nowrap' }}>
                  {t('money.sar', { amount: money(a.outstanding) })}
                </Text>
              </Group>
            </UnstyledButton>
          ))}
        </Card>
      )}
    </div>
  );
}
