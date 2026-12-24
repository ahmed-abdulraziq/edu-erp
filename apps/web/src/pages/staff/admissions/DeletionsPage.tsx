import { Anchor, Table, Text } from '@mantine/core';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';
import { staffApi, unwrap } from '../../../api/client';
import { LoadState, useLoad } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { Card, Ltr, PageHeader } from '../ui';
import { when } from './shared';

/** ما حُذف من بيانات المتقدمين ومتى ولماذا: دليل الحذف بلا بيانات أصحابها. */
export function DeletionsPage() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/admission-deletions')), []);
  return (
    <>
      <div>
        <Anchor component={Link} to="/admissions" fz="sm">
          {t('adm.title')}
        </Anchor>
        <PageHeader title={t('adm.del.title')} subtitle={t('adm.del.subtitle')} />
      </div>
      <LoadState loaded={loaded}>
        {(rows) => (
          <Card>
            {rows.length === 0 ? (
              <Text p="lg" c="dimmed">
                {t('adm.del.none')}
              </Text>
            ) : (
              <Table.ScrollContainer minWidth={760}>
                <Table verticalSpacing="sm" horizontalSpacing="lg" data-testid="deletions">
                  <Table.Thead>
                    <Table.Tr>
                      <Table.Th>{t('adm.del.number')}</Table.Th>
                      <Table.Th>{t('staff.students.grade')}</Table.Th>
                      <Table.Th>{t('adm.del.status')}</Table.Th>
                      <Table.Th>{t('adm.del.files')}</Table.Th>
                      <Table.Th>{t('adm.del.reason')}</Table.Th>
                      <Table.Th>{t('adm.del.at')}</Table.Th>
                    </Table.Tr>
                  </Table.Thead>
                  <Table.Tbody>
                    {rows.map((d, i) => (
                      <Table.Tr key={`${d.number}-${d.deleted_at}-${i}`}>
                        <Table.Td>{d.number ? <Ltr>{d.number}</Ltr> : t('adm.del.draft')}</Table.Td>
                        <Table.Td>
                          {localized(d.grade, locale)} · <Ltr>{d.academic_year}</Ltr>
                        </Table.Td>
                        <Table.Td>{d.last_status === 'draft' ? t('adm.del.draft') : t(`adm.st.${d.last_status}`)}</Table.Td>
                        <Table.Td>{d.files}</Table.Td>
                        <Table.Td>{t(`adm.del.r.${d.reason}`)}</Table.Td>
                        <Table.Td>{when(d.deleted_at, locale)}</Table.Td>
                      </Table.Tr>
                    ))}
                  </Table.Tbody>
                </Table>
              </Table.ScrollContainer>
            )}
          </Card>
        )}
      </LoadState>
    </>
  );
}
