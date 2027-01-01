import { Alert, Anchor, Button, Stack, Text } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useSearchParams } from 'react-router';
import { staffApi, unwrap } from '../../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { ReportTable } from '../reports/parts';
import { Card, CardTitle, formatDate, PageHeader } from '../ui';
import { MoveStatus, type Incoming, type Outgoing } from './shared';

/** طلبات النقل بين مدارس المجموعة: ما وصلنا، وما طلبناه. */
export function MovesPage() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [params] = useSearchParams();
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/student-moves')), []);
  const [error, setError] = useState<unknown>();
  const cancel = async (move: Outgoing) => {
    setError(undefined);
    try {
      await unwrap(staffApi.sis.POST('/student-moves/{moveId}/cancel', { params: { path: { moveId: move.id } }, body: { version: move.version } }));
      loaded.reload();
    } catch (e) {
      setError(e);
    }
  };
  return (
    <>
      <div>
        <Anchor component={Link} to="/students" fz="sm">
          {t('staff.students.title')}
        </Anchor>
        <PageHeader title={t('moves.title')} subtitle={t('moves.subtitle')} />
      </div>
      {params.get('sent') && (
        <Alert color="teal" variant="light" role="status">
          {t('moves.sent')}
        </Alert>
      )}
      <ErrorAlert error={error} />
      <LoadState loaded={loaded}>
        {({ incoming, outgoing }) => (
          <Stack gap="lg">
            <Card>
              <CardTitle>{t('moves.incoming')}</CardTitle>
              <ReportTable<Incoming>
                rows={incoming}
                keyOf={(m) => m.id}
                empty={t('moves.none')}
                columns={[
                  { title: t('staff.students.name'), cell: (m) => localized(m.student, locale) },
                  { title: t('moves.from'), cell: (m) => localized(m.from.name, locale) },
                  { title: t('staff.students.grade'), cell: (m) => (m.grade ? localized(m.grade, locale) : '—') },
                  { title: t('moves.requested'), cell: (m) => formatDate(m.requested_at, locale) },
                  { title: t('staff.students.status'), cell: (m) => <MoveStatus status={m.status} /> },
                  {
                    title: '',
                    cell: (m) =>
                      m.status === 'waiting' ? (
                        <Button component={Link} to={`/student-moves/${m.id}`} size="sm">
                          {t('moves.review')}
                        </Button>
                      ) : (
                        m.new_student_id && (
                          <Anchor component={Link} to={`/students/${m.new_student_id}`} fz="sm">
                            {t('moves.file')}
                          </Anchor>
                        )
                      ),
                  },
                ]}
              />
            </Card>
            <Card>
              <CardTitle>{t('moves.outgoing')}</CardTitle>
              <ReportTable<Outgoing>
                rows={outgoing}
                keyOf={(m) => m.id}
                empty={t('moves.none')}
                columns={[
                  {
                    title: t('staff.students.name'),
                    cell: (m) => (
                      <Anchor component={Link} to={`/students/${m.student_id}`} fw={600}>
                        {localized(m.student, locale)}
                      </Anchor>
                    ),
                  },
                  { title: t('moves.to'), cell: (m) => localized(m.to.name, locale) },
                  { title: t('moves.requested'), cell: (m) => formatDate(m.requested_at, locale) },
                  {
                    title: t('staff.students.status'),
                    cell: (m) => (
                      <>
                        <MoveStatus status={m.status} />
                        {(m.decline_reason || m.first_day) && (
                          <Text fz="xs" c="dimmed" mt={4}>
                            {m.decline_reason ?? t('moves.firstDayOn', { date: formatDate(m.first_day, locale) })}
                          </Text>
                        )}
                      </>
                    ),
                  },
                  {
                    title: '',
                    cell: (m) =>
                      m.status === 'waiting' && (
                        <Button variant="default" size="sm" onClick={() => cancel(m)}>
                          {t('moves.cancel')}
                        </Button>
                      ),
                  },
                ]}
              />
            </Card>
          </Stack>
        )}
      </LoadState>
    </>
  );
}
