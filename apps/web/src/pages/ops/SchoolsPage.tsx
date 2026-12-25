import { Badge, Button, Group, Paper, Table, Text, Title } from '@mantine/core';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';
import { opsApi, unwrap, type CoreModel } from '../../api/client';
import { LoadState, useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { localized, type Locale } from '../../i18n';
import { tokens } from '../../theme/tokens';

const formatDate = (value: string, locale: Locale) =>
  new Intl.DateTimeFormat(`${locale === 'ar' ? 'ar-SA' : 'en-GB'}-u-ca-gregory-nu-latn`, { day: 'numeric', month: 'short', year: 'numeric' }).format(
    new Date(value),
  );

const adminColor: Record<string, string> = { none: 'gray', invited: 'yellow', active: 'teal' };

export function SchoolsPage() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const schools = useLoad(() => unwrap(opsApi.core.GET('/ops/schools')), []);

  const subscription = (s: CoreModel<'SchoolListItem'>['subscription']) =>
    s
      ? t('ops.subscription.until', {
          plan: localized(s.plan_name, locale),
          state: t(`ops.state.${s.state}`, { defaultValue: s.state }),
          date: formatDate(s.period_end, locale),
        })
      : t('ops.subscription.none');

  return (
    <>
      <Group justify="space-between" align="flex-end" wrap="wrap">
        <div>
          <Title order={1} fz={tokens.font.size.h1}>
            {t('ops.schools.title')}
          </Title>
          <Text c="dimmed" mt={4}>
            {t('ops.schools.subtitle')}
          </Text>
        </div>
        <Button component={Link} to="/ops/schools/new">
          {t('ops.schools.new')}
        </Button>
      </Group>
      <Paper withBorder radius="lg" style={{ borderColor: tokens.color.border, overflow: 'hidden' }}>
        <LoadState loaded={schools}>
          {(rows) =>
            rows.length === 0 ? (
              <Text p="lg" c="dimmed">
                {t('ops.schools.empty')}
              </Text>
            ) : (
              <Table.ScrollContainer minWidth={760}>
                <Table verticalSpacing="sm" horizontalSpacing="md" data-testid="schools-table">
                  <Table.Thead bg={tokens.color.surfaceMuted}>
                    <Table.Tr>
                      <Table.Th>{t('ops.col.school')}</Table.Th>
                      <Table.Th>{t('ops.col.campuses')}</Table.Th>
                      <Table.Th>{t('ops.col.subscription')}</Table.Th>
                      <Table.Th>{t('ops.col.admin')}</Table.Th>
                      <Table.Th>{t('ops.col.created')}</Table.Th>
                    </Table.Tr>
                  </Table.Thead>
                  <Table.Tbody>
                    {rows.map((s) => (
                      <Table.Tr key={s.tenant_id}>
                        <Table.Th scope="row" fw={600}>
                          <Link to={`/ops/schools/${s.tenant_id}`} style={{ color: tokens.color.primary, textDecoration: 'none' }}>
                            {localized(s.name, locale)}
                          </Link>
                          <Text fz="xs" c="dimmed" dir="ltr" style={{ textAlign: 'start' }}>
                            {s.short_code}
                          </Text>
                          {s.self_service && (
                            <Badge size="sm" variant="light" color="blue" tt="none">
                              {t('ops.selfService')}
                            </Badge>
                          )}
                        </Table.Th>
                        <Table.Td>{t('ops.campusCount', { count: String(s.campus_count) })}</Table.Td>
                        <Table.Td>
                          {subscription(s.subscription)}
                          {s.order_problem && (
                            <Text fz="xs" c="red" fw={600} title={s.order_problem}>
                              {t('ops.orderProblem')}
                            </Text>
                          )}
                        </Table.Td>
                        <Table.Td>
                          <Badge variant="light" color={adminColor[s.admin_status] ?? 'gray'}>
                            {t(`ops.admin.${s.admin_status}`, { defaultValue: s.admin_status })}
                          </Badge>
                        </Table.Td>
                        <Table.Td>{formatDate(s.created_at, locale)}</Table.Td>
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
