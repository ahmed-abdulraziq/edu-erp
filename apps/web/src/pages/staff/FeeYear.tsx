import { Select, Text } from '@mantine/core';
import { useState, type ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { staffApi, unwrap } from '../../api/client';
import { LoadState, useLoad } from '../../components/common';

/** العام الذي تعمل عليه صفحات الرسوم: المفتوح، وإلا المخطط له. إعداد العام القادم يبدأ قبل فتحه. */
export function FeeYear({ children }: { children: (yearId: string, picker: ReactNode) => ReactNode }) {
  const { t } = useTranslation();
  const years = useLoad(() => unwrap(staffApi.sis.GET('/academic/years')), []);
  const [picked, setPicked] = useState<string | null>(null);
  return (
    <LoadState loaded={years}>
      {(list) => {
        const current = list.find((y) => y.id === picked) ?? list.find((y) => y.status === 'open') ?? list.find((y) => y.status === 'planned') ?? list[0];
        if (!current) return <Text c="dimmed">{t('fees.noYear')}</Text>;
        const picker = list.length > 1 && (
          <Select
            aria-label={t('fees.year')}
            w={150}
            allowDeselect={false}
            data={list.map((y) => ({ value: y.id, label: y.code }))}
            value={current.id}
            onChange={setPicked}
          />
        );
        return children(current.id, picker);
      }}
    </LoadState>
  );
}
