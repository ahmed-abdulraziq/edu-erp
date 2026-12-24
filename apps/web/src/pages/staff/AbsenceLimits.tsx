import { Alert, Anchor, Badge, Group, Stack, Table, Text } from '@mantine/core';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';
import { staffApi, unwrap, type SisModel } from '../../api/client';
import { LoadState, useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { can, useMe } from './StaffShell';
import { Card, CardTitle, isolate } from './ui';

type Limits = SisModel<'AbsenceLimits'>;
export const loadLimits = () => unwrap(staffApi.sis.GET('/attendance/absence-limits'));

/** من تجاوز غيابه بلا عذر 10% من أيام العام أو اقترب. تنبيه للمدرسة، ولا يُمنع أحد هنا. */
export function AbsenceLimits() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const calendar = can(useMe(), 'sis.students', 'sis.student.read');
  const loaded = useLoad(loadLimits, []);
  return (
    <LoadState loaded={loaded}>
      {(data) => (
        <>
          {data.year_code && !data.holidays_entered && (
            <Alert color="yellow" variant="light">
              {t('limits.noHolidays')}{' '}
              {calendar && (
                <Anchor component={Link} to="/calendar" fz="sm" fw={600}>
                  {t('nav.calendar')}
                </Anchor>
              )}
            </Alert>
          )}
          <Card>
            <CardTitle>{t('limits.title')}</CardTitle>
            <Text fz="sm" c="dimmed" px="lg" py="md">
              {t('limits.note', { days: String(data.school_days), limit: String(data.limit) })}
            </Text>
            {data.students.length === 0 ? (
              <Text c="dimmed" px="lg" pb="lg">
                {t('limits.none')}
              </Text>
            ) : (
              <Table.ScrollContainer minWidth={620}>
                <Table verticalSpacing="sm" horizontalSpacing="lg">
                  <Table.Thead>
                    <Table.Tr>
                      <Table.Th>{t('limits.student')}</Table.Th>
                      <Table.Th ta="center">{t('limits.absences')}</Table.Th>
                      <Table.Th ta="center">{t('limits.share')}</Table.Th>
                      <Table.Th>{t('attend.state')}</Table.Th>
                    </Table.Tr>
                  </Table.Thead>
                  <Table.Tbody>
                    {data.students.map((s) => (
                      <Table.Tr key={s.student_id}>
                        <Table.Td>
                          <Anchor component={Link} to={`/students/${s.student_id}?tab=attendance`} fw={600}>
                            {localized(s.name, locale)}
                          </Anchor>
                          <Text fz="xs" c="dimmed">
                            {localized(s.grade, locale)}
                            {s.section && ` / ${isolate(s.section)}`} · {isolate(s.student_number)}
                          </Text>
                        </Table.Td>
                        <Table.Td ta="center">{s.absences}</Table.Td>
                        <Table.Td ta="center">{isolate(`${(s.share * 100).toFixed(1)}%`)}</Table.Td>
                        <Table.Td>
                          <Badge variant="light" radius="sm" color={s.exceeded ? 'red' : 'yellow'}>
                            {s.exceeded ? t('limits.exceeded') : s.remaining === 0 ? t('limits.atLimit') : t('limits.remaining', { count: String(s.remaining) })}
                          </Badge>
                        </Table.Td>
                      </Table.Tr>
                    ))}
                  </Table.Tbody>
                </Table>
              </Table.ScrollContainer>
            )}
          </Card>
        </>
      )}
    </LoadState>
  );
}

/** في الرئيسية: لا تظهر البطاقة إن لم يتجاوز أحد ولم يقترب. */
export function AbsenceLimitCard({ data }: { data: Limits }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  if (data.exceeded + data.near === 0) return null;
  return (
    <Card role="region" aria-label={t('limits.card')}>
      <CardTitle
        actions={
          <Anchor component={Link} to="/attendance?tab=limits" fz="sm">
            {t('limits.all')}
          </Anchor>
        }
      >
        {t('limits.card')}
      </CardTitle>
      <Stack p="lg" gap="sm">
        <Text fz="sm" c="dimmed">
          {t('limits.counts', { exceeded: String(data.exceeded), near: String(data.near) })}
        </Text>
        {data.students.slice(0, 5).map((s) => (
          <Group key={s.student_id} justify="space-between" wrap="nowrap">
            <Anchor component={Link} to={`/students/${s.student_id}?tab=attendance`} fz="sm">
              {localized(s.name, locale)}
            </Anchor>
            <Text fz="sm" fw={600} c={s.exceeded ? 'red' : 'orange.8'} style={{ whiteSpace: 'nowrap' }}>
              {t('limits.days', { count: String(s.absences) })}
            </Text>
          </Group>
        ))}
      </Stack>
    </Card>
  );
}
