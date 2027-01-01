import { Text, TextInput, UnstyledButton } from '@mantine/core';
import { useDebouncedValue } from '@mantine/hooks';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { staffApi, unwrap, type SisModel } from '../../api/client';
import { ErrorAlert, useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { tokens } from '../../theme/tokens';
import { Card, isolate, Ltr } from './ui';

export interface PickedStudent {
  id: string;
  name: SisModel<'LocalizedText'>;
}

/** البحث عن طالب باسمه أو رقمه أو رقم هويته. */
export function StudentPicker({ onPick }: { onPick: (student: PickedStudent) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [text, setText] = useState('');
  const [q] = useDebouncedValue(text.trim(), 300);
  const found = useLoad(() => (q.length >= 2 ? unwrap(staffApi.sis.GET('/students', { params: { query: { q, page_size: 8 } } })) : Promise.resolve(undefined)), [q]);
  return (
    <div>
      <TextInput label={t('docs.find')} value={text} onChange={(e) => setText(e.currentTarget.value)} autoComplete="off" data-autofocus />
      <ErrorAlert error={found.error} />
      {q.length >= 2 && found.data && (
        <Card mt="xs" role="listbox" aria-label={t('docs.find')}>
          {found.data.items.length === 0 && (
            <Text p="md" c="dimmed">
              {t('docs.noMatch')}
            </Text>
          )}
          {found.data.items.map((s) => (
            <UnstyledButton key={s.id} role="option" aria-selected={false} w="100%" px="md" py="xs" mih={tokens.size.control} style={{ borderBottom: `1px solid ${tokens.color.divider}` }} onClick={() => onPick({ id: s.id, name: s.legal_name })}>
              <Text fw={600}>{localized(s.legal_name, locale)}</Text>
              <Text fz="sm" c="dimmed">
                <Ltr>{s.student_number}</Ltr>
                {s.grade && ` · ${localized(s.grade.name, locale)}${s.section_code ? ` / ${isolate(s.section_code)}` : ''}`}
              </Text>
            </UnstyledButton>
          ))}
        </Card>
      )}
    </div>
  );
}
