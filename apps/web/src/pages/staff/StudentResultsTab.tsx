import { Badge, Group, Stack, Text } from '@mantine/core';
import { useTranslation } from 'react-i18next';
import { staffApi, unwrap } from '../../api/client';
import { LoadState, useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { AcademicRecordCard } from './results/AcademicRecordCard';
import { ResultCard } from './results/ResultCard';
import { useTermName } from './results/shared';
import { Card, CardTitle, formatDate, isolate } from './ui';

/** نتائج الطالب المنشورة، الأحدث أولًا، وقبلها معدله التراكمي إن كان في الثانوي. */
export function StudentResultsTab({ studentId, secondary }: { studentId: string; secondary: boolean }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const termName = useTermName();
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/students/{studentId}/results', { params: { path: { studentId } } })), [studentId]);
  return (
    <LoadState loaded={loaded}>
      {(data) => (
        <Stack gap="lg">
          {secondary && <AcademicRecordCard studentId={studentId} />}
          {data.results.length === 0 && (
            <Card p="lg">
              <Text c="dimmed">{t('student.resultsNone')}</Text>
            </Card>
          )}
          {data.results.map((r) => (
            <Card key={r.release_id}>
              <CardTitle
                actions={
                  <Group gap="xs">
                    {r.corrected && (
                      <Badge variant="light" color="yellow" radius="sm">
                        {t('result.corrected')}
                      </Badge>
                    )}
                    <Text fz="sm" c="dimmed">
                      {t('student.resultPublished', { date: formatDate(r.published_at, locale) })}
                    </Text>
                  </Group>
                }
              >
                {t(`result.kind.${r.result.kind}`)} · {termName(r.term.code)} · {isolate(r.academic_year)}
              </CardTitle>
              <div style={{ padding: 20 }}>
                <ResultCard result={r.result} />
              </div>
            </Card>
          ))}
        </Stack>
      )}
    </LoadState>
  );
}
