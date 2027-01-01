import { Alert, Anchor, Badge, Button, Grid, Group, Stack, Switch, Text } from '@mantine/core';
import { useEffect, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';
import { staffApi, unwrap, type CoreModel } from '../../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { tokens } from '../../../theme/tokens';
import { timeOf } from '../money';
import { ReportTable } from '../reports/parts';
import { useMe } from '../StaffShell';
import { dayBefore, Row } from '../subscription/shared';
import { Card, CardTitle, formatDate, isolate, PageHeader } from '../ui';

type SchoolGroup = CoreModel<'SchoolGroup'>;
type Access = CoreModel<'GroupAccess'>;
const areas = ['students', 'attendance', 'results', 'reports', 'fees', 'invoices', 'academic', 'calendar', 'family_index', 'einvoice'];

/** المدرسة ومجموعتها: ما تراه المجموعة بيد المدرسة وحدها، وكل ما فتحته مكتوب هنا. */
export function SchoolGroupPage() {
  const { t } = useTranslation();
  const loaded = useLoad(() => unwrap(staffApi.core.GET('/school-group')), []);
  return (
    <>
      <PageHeader title={t('nav.group')} subtitle={t('schoolGroup.subtitle')} />
      <LoadState loaded={loaded}>
        {({ group }) =>
          group ? (
            <Grid gap="lg">
              <Grid.Col span={{ base: 12, md: 8 }}>
                <Stack gap="lg">
                  <Sharing first={group} />
                  <Log />
                </Stack>
              </Grid.Col>
              <Grid.Col span={{ base: 12, md: 4 }}>
                <About group={group} />
              </Grid.Col>
            </Grid>
          ) : (
            <Card p="lg">
              <Text c="dimmed">{t('schoolGroup.none')}</Text>
            </Card>
          )
        }
      </LoadState>
    </>
  );
}

function Sharing({ first }: { first: SchoolGroup }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [group, setGroup] = useState(first);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const save = async (change: Partial<Pick<SchoolGroup, 'details' | 'family_index'>>) => {
    setBusy(true);
    setError(undefined);
    try {
      const { group: saved } = await unwrap(staffApi.core.PUT('/school-group/sharing', { body: { details: group.details, family_index: group.family_index, version: group.version, ...change } }));
      if (saved) setGroup(saved);
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  const row = (key: 'details' | 'family_index', note?: string) => (
    <Group justify="space-between" wrap="nowrap" align="flex-start" px="lg" py="md" style={{ borderTop: `1px solid ${tokens.color.divider}` }}>
      <div>
        <Text fw={600} id={`share-${key}`}>
          {t(`schoolGroup.${key}`)}
        </Text>
        <Text fz="sm" c="dimmed" mt={2} lh={1.7}>
          {t(`schoolGroup.${key}.hint`)}
        </Text>
        {note && (
          <Text fz="xs" c="dimmed" mt={4}>
            {note}
          </Text>
        )}
      </div>
      <Switch size="md" aria-labelledby={`share-${key}`} checked={group[key]} disabled={busy} onChange={(e) => save({ [key]: e.currentTarget.checked })} />
    </Group>
  );
  return (
    <Card>
      <CardTitle>{t('schoolGroup.sees')}</CardTitle>
      <Text fz="sm" c="dimmed" px="lg" py="sm">
        {t('schoolGroup.always')}
      </Text>
      {row('details', group.details_approved_at ? t('schoolGroup.approved', { date: formatDate(group.details_approved_at, locale) }) : undefined)}
      {row('family_index')}
      {!!error && (
        <div style={{ padding: 16 }}>
          <ErrorAlert error={error} />
        </div>
      )}
    </Card>
  );
}

function Log() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [rows, setRows] = useState<Access[]>();
  const [more, setMore] = useState(false);
  const [error, setError] = useState<unknown>();
  const load = async (before?: string) => {
    setError(undefined);
    try {
      const next = await unwrap(staffApi.core.GET('/school-group/access', { params: { query: { before } } }));
      setRows((old) => (before ? [...(old ?? []), ...next] : next));
      setMore(next.length === 50);
    } catch (e) {
      setError(e);
    }
  };
  useEffect(() => void load(), []);
  return (
    <Card>
      <CardTitle>{t('schoolGroup.log')}</CardTitle>
      <ErrorAlert error={error} />
      {rows && (
        <ReportTable<Access>
          rows={rows}
          keyOf={(r, i) => `${r.at}-${i}`}
          empty={t('schoolGroup.logEmpty')}
          minWidth={520}
          columns={[
            { title: t('schoolGroup.when'), cell: (r) => <span style={{ whiteSpace: 'nowrap', fontWeight: 400 }}>{`${formatDate(r.at, locale)} · ${isolate(timeOf(r.at))}`}</span> },
            { title: t('schoolGroup.who'), cell: (r) => (r.employee ? localized(r.employee, locale) : '—') },
            {
              title: t('schoolGroup.what'),
              cell: (r) => (
                <Group gap={6}>
                  {r.area === 'students' && r.resource_id ? (
                    <Anchor component={Link} to={`/students/${r.resource_id}`} fz="sm">
                      {t('schoolGroup.area.student')}
                    </Anchor>
                  ) : (
                    t(`schoolGroup.area.${areas.includes(r.area) ? r.area : 'other'}`)
                  )}
                  {r.outcome === 'denied' && (
                    <Badge variant="light" color="red" radius="sm" tt="none">
                      {t('schoolGroup.denied')}
                    </Badge>
                  )}
                </Group>
              ),
            },
          ]}
        />
      )}
      {more && (
        <Button variant="subtle" fullWidth onClick={() => load(rows!.at(-1)!.at)}>
          {t('schoolGroup.more')}
        </Button>
      )}
    </Card>
  );
}

function About({ group }: { group: SchoolGroup }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const me = useMe();
  const bills = me.permissions.includes('core.billing.read');
  const contract = useLoad(() => (bills ? unwrap(staffApi.core.GET('/subscription')).catch(() => null) : Promise.resolve(null)), [bills]);
  const roles = useLoad(() => (me.permissions.includes('core.roles.manage') ? unwrap(staffApi.core.GET('/roles')) : Promise.resolve(null)), [me]);
  const templates = roles.data?.filter((r) => r.origin === 'group').length;
  const covered = contract.data?.covered_by;
  return (
    <Card>
      <CardTitle>{localized(group.name, locale)}</CardTitle>
      <div style={{ padding: '4px 20px 16px' }}>
        <Row label={t('schoolGroup.since')} value={formatDate(group.since, locale)} />
        {contract.data && <Row label={t('schoolGroup.contract')} value={covered ? t('schoolGroup.covered', { date: formatDate(dayBefore(contract.data.period_end), locale) }) : t('schoolGroup.own')} />}
        {templates !== undefined && <Row label={t('schoolGroup.templates')} value={templates} />}
        <Text fz="xs" c="dimmed" mt="sm" lh={1.7}>
          {t(covered ? 'schoolGroup.leaveCovered' : 'schoolGroup.leave')}
        </Text>
      </div>
      {me.subscription_state === 'read_only' && (
        <Alert color="orange" variant="light" m="md">
          {t('error.subscription_read_only')}
        </Alert>
      )}
    </Card>
  );
}
