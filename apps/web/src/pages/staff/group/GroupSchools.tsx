import { Badge, Button, Group, Text } from '@mantine/core';
import { useTranslation } from 'react-i18next';
import { staffApi, unwrap, type CoreModel } from '../../../api/client';
import { LoadState, useLoad } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { tokens } from '../../../theme/tokens';
import { useMe } from '../StaffShell';
import { Card, formatDate, PageHeader } from '../ui';

/** أبواب المدرسة التي سمحت بتفاصيلها. تحميل جديد: التطبيق نفسه تحت عنوان المدرسة. */
const doors = [
  { feature: 'sis.students', to: 'students', label: 'nav.students' },
  { feature: 'sis.fees', to: 'reports/collection?view=arrears', label: 'reports.collection.arrears' },
  { feature: 'sis.attendance', to: 'attendance', label: 'nav.attendance' },
  { feature: 'sis.results', to: 'results', label: 'nav.results' },
];

export function GroupSchools() {
  const { t } = useTranslation();
  const me = useMe();
  const loaded = useLoad(() => unwrap(staffApi.core.GET('/group')), []);
  return (
    <>
      <PageHeader title={t('nav.schools')} subtitle={loaded.data && t('group.count', { count: String(loaded.data.schools.length) })} />
      <LoadState loaded={loaded}>
        {({ schools }) => (
          <>
            {schools.length === 0 && (
              <Card p="lg">
                <Text c="dimmed">{t('group.empty.schools')}</Text>
              </Card>
            )}
            {schools.map((s) => (
              <School key={s.tenant_id} school={s} />
            ))}
            {me.permissions.includes('core.billing.read') && (
              <Text fz="sm" c="dimmed">
                {t('group.schools.contract')}
              </Text>
            )}
          </>
        )}
      </LoadState>
    </>
  );
}

function School({ school }: { school: CoreModel<'MyGroupSchool'> }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const opens = useMe().permissions.includes('sis.group.details');
  const name = localized(school.name, locale);
  return (
    <Card p="lg" role="region" aria-label={name}>
      <Group justify="space-between" align="flex-start">
        <div>
          <Text fw={700}>{name}</Text>
          <Text fz="sm" c="dimmed" mt={2}>
            {t('group.since', { date: formatDate(school.since, locale) })}
          </Text>
        </div>
        <Group gap={6}>
          <Badge variant="light" radius="sm" tt="none" color={school.detailed ? 'teal' : 'gray'}>
            {t(school.detailed ? 'group.details.open' : 'group.details.closed')}
          </Badge>
          <Badge variant="light" radius="sm" tt="none" color={school.family_index ? 'teal' : 'gray'}>
            {t(school.family_index ? 'group.index.in' : 'group.index.out')}
          </Badge>
        </Group>
      </Group>
      <Group justify="space-between" mt="md" pt="md" style={{ borderTop: `1px solid ${tokens.color.divider}` }}>
        <Text fz="sm" c="dimmed" flex={1} miw={240}>
          {t(!school.detailed ? 'group.details.closedNote' : opens ? 'group.details.openNote' : 'group.details.notYou')}
        </Text>
        {school.detailed && opens && (
          <Group gap="xs">
            {doors
              .filter((d) => school.features.includes(d.feature))
              .map((d) => (
                <Button key={d.to} component="a" href={`/in/${school.tenant_id}/${d.to}`} variant="default" size="sm">
                  {t(d.label)}
                </Button>
              ))}
          </Group>
        )}
      </Group>
    </Card>
  );
}
