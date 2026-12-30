import { Text } from '@mantine/core';
import { useTranslation } from 'react-i18next';
import { Row } from '../subscription/shared';
import { Card, CardTitle } from '../ui';

/** ما ينتقل مع الطالب وما يبقى في مدرسته. */
export function Moves() {
  const { t } = useTranslation();
  return (
    <Card>
      <CardTitle>{t('moves.what')}</CardTitle>
      <div style={{ padding: '4px 20px 16px' }}>
        {['person', 'results', 'health', 'oldFees', 'newFees', 'rank'].map((part) => (
          <Row key={part} label={t(`moves.what.${part}`)} value={t(`moves.what.${part}.how`)} />
        ))}
        <Text fz="xs" c="dimmed" mt="sm" lh={1.7}>
          {t('moves.what.note')}
        </Text>
      </div>
    </Card>
  );
}
