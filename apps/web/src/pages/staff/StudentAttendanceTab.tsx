import { Badge, Checkbox, Group, SimpleGrid, Stack, Table, Text } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { staffApi, unwrap, type SisModel } from '../../api/client';
import { LoadState, useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { tokens } from '../../theme/tokens';
import { statuses, statusColor, useStatusText, type Status } from './attendance';
import { Card, CardTitle, formatDate } from './ui';

type Attendance = SisModel<'StudentAttendance'>;

export function useStudentAttendance(studentId: string, enabled: boolean) {
  return useLoad<Attendance | null>(
    () => (enabled ? unwrap(staffApi.sis.GET('/students/{studentId}/attendance', { params: { path: { studentId } } })) : Promise.resolve(null)),
    [studentId, enabled],
  );
}

/** «الحضور هذا الفصل» كما في ملف الطالب على لوحة الشاشات. */
export function AttendanceSummary({ data }: { data: Attendance }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const text = useStatusText();
  return (
    <Card>
      <CardTitle>{t(data.term_code ? 'student.attend.term' : 'student.attend.recent')}</CardTitle>
      <Stack p="lg" gap="sm">
        {data.counts.days === 0 ? (
          <Text c="dimmed">{t('student.attend.none')}</Text>
        ) : (
          <>
            <SimpleGrid cols={4} spacing="xs" ta="center" data-testid="student-attendance">
              {statuses.map((s) => (
                <div key={s}>
                  <Text fz={tokens.font.size.h1} fw={700} c={s === 'present' || data.counts[s] === 0 ? undefined : statusColor[s].fg}>
                    {data.counts[s]}
                  </Text>
                  <Text fz="xs" c="dimmed">
                    {text(s, data.gender === 'female')}
                  </Text>
                </div>
              ))}
            </SimpleGrid>
            <Text fz="sm" c="dimmed">
              {[
                t('student.attend.days', { count: String(data.counts.days) }),
                data.last_absent && t('student.attend.lastAbsent', { date: formatDate(data.last_absent, locale) }),
                data.last_late && t('student.attend.lastLate', { date: formatDate(data.last_late, locale) }),
              ]
                .filter(Boolean)
                .join(' · ')}
            </Text>
          </>
        )}
      </Stack>
    </Card>
  );
}

export function StudentAttendanceTab({ studentId }: { studentId: string }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const text = useStatusText();
  const loaded = useStudentAttendance(studentId, true);
  const [only, setOnly] = useState(false);
  return (
    <LoadState loaded={loaded}>
      {(data) => {
        const days = data!.days.filter((d) => !only || d.status === 'absent' || d.status === 'late');
        return (
          <Stack gap="lg">
            <AttendanceSummary data={data!} />
            {data!.days.length > 0 && (
              <Card>
                <Group p="md">
                  <Checkbox label={t('student.attend.only')} checked={only} onChange={(e) => setOnly(e.currentTarget.checked)} />
                </Group>
                <Table verticalSpacing="sm" horizontalSpacing="lg">
                  <Table.Tbody>
                    {days.map((d) => (
                      <Table.Tr key={d.date}>
                        <Table.Td>
                          {formatDate(d.date, locale)}
                          <Text fz="xs" c="dimmed">
                            {localized(d.hijri, locale)}
                          </Text>
                        </Table.Td>
                        <Table.Td ta="end">
                          <Badge variant="light" radius="sm" color={statusColor[d.status as Status].badge}>
                            {text(d.status, data!.gender === 'female', d.minutes_late)}
                          </Badge>
                        </Table.Td>
                      </Table.Tr>
                    ))}
                  </Table.Tbody>
                </Table>
              </Card>
            )}
          </Stack>
        );
      }}
    </LoadState>
  );
}
