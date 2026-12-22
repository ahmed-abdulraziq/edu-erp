import { Badge, Paper, Table, Text, Title } from '@mantine/core';
import { useTranslation } from 'react-i18next';
import { staffApi, unwrap } from '../../api/client';
import { LoadState, useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { tokens } from '../../theme/tokens';

export function StudentsPage() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const students = useLoad(() => unwrap(staffApi.sis.GET('/students')), []);
  return (
    <>
      <Title order={1} fz={tokens.font.size.h1}>
        {t('staff.students.title')}
      </Title>
      <Paper withBorder radius="lg" style={{ borderColor: tokens.color.border, overflow: 'hidden' }}>
        <LoadState loaded={students}>
          {(rows) =>
            rows.length === 0 ? (
              <Text p="lg" c="dimmed">
                {t('staff.students.empty')}
              </Text>
            ) : (
              <Table.ScrollContainer minWidth={480}>
                <Table verticalSpacing="sm" horizontalSpacing="md">
                  <Table.Thead bg={tokens.color.surfaceMuted}>
                    <Table.Tr>
                      <Table.Th>{t('staff.students.number')}</Table.Th>
                      <Table.Th>{t('staff.students.name')}</Table.Th>
                      <Table.Th>{t('staff.students.status')}</Table.Th>
                    </Table.Tr>
                  </Table.Thead>
                  <Table.Tbody>
                    {rows.map((s) => (
                      <Table.Tr key={s.id}>
                        <Table.Td dir="ltr" style={{ textAlign: 'start' }}>
                          {s.student_number}
                        </Table.Td>
                        <Table.Td>{localized(s.legal_name, locale)}</Table.Td>
                        <Table.Td>
                          <Badge variant="light" color="gray">
                            {s.status}
                          </Badge>
                        </Table.Td>
                      </Table.Tr>
                    ))}
                  </Table.Tbody>
                </Table>
              </Table.ScrollContainer>
            )
          }
        </LoadState>
      </Paper>
    </>
  );
}
