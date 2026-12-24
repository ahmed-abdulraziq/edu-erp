import { Alert, Anchor, Button, Group, Menu, Modal, Stack, Table, Text } from '@mantine/core';
import { useDisclosure } from '@mantine/hooks';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useParams } from 'react-router';
import { staffApi, unwrap, type SisModel } from '../../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../../components/common';
import { saveFile } from '../../../components/download';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { useMe } from '../StaffShell';
import { Card, formatDate, PageHeader } from '../ui';
import { ResultCard } from './ResultCard';
import { canPublish, OutcomeBadge, useSectionName, useTermName, type Kind } from './shared';

/** ملفان بترتيب الإدخال في نور: الدرجات المعتمدة، والحضور لمن عنده ميزته. الشكل النهائي مع أول مدرسة. */
function NoorMenu({ data, onError }: { data: SisModel<'SectionResults'>; onError: (e: unknown) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const attendance = useMe().features.includes('sis.attendance');
  const params = { path: { sectionId: data.section_id, termId: data.term.id }, query: { locale } };
  const download = async (what: 'marks' | 'attendance') => {
    onError(undefined);
    try {
      const file = await unwrap(
        what === 'marks'
          ? staffApi.sis.GET('/assessment/sections/{sectionId}/terms/{termId}/noor', { params, parseAs: 'blob' })
          : staffApi.sis.GET('/attendance/sections/{sectionId}/terms/{termId}/noor', { params, parseAs: 'blob' }),
      );
      saveFile(file as Blob, `noor-${what}-${data.section_code}-${data.term.code}.xlsx`);
    } catch (e) {
      onError(e);
    }
  };
  return (
    <Menu position="bottom-end">
      <Menu.Target>
        <Button variant="default">{t('noor.export')}</Button>
      </Menu.Target>
      <Menu.Dropdown>
        <Menu.Item onClick={() => void download('marks')}>{t('noor.marks')}</Menu.Item>
        {attendance && <Menu.Item onClick={() => void download('attendance')}>{t('noor.attendance')}</Menu.Item>}
      </Menu.Dropdown>
    </Menu>
  );
}

/** نتيجة شعبة قبل النشر وبعده: ما يمنع، وما يُنبَّه إليه، ونتيجة كل طالب، ثم النشر. */
export function SectionResultsPage() {
  const { sectionId = '', termId = '', kind = 'end' } = useParams();
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/assessment/sections/{sectionId}/terms/{termId}/results', { params: { path: { sectionId, termId }, query: { kind } } })), [sectionId, termId, kind]);
  return <LoadState loaded={loaded}>{(data) => <View key={`${sectionId}${termId}${kind}`} fetched={data} kind={kind as Kind} />}</LoadState>;
}

function View({ fetched, kind }: { fetched: SisModel<'SectionResults'>; kind: Kind }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const me = useMe();
  const termName = useTermName();
  const sectionName = useSectionName();
  const [data, setData] = useState(fetched);
  const [justPublished, setJustPublished] = useState(false);
  const [shown, setShown] = useState<SisModel<'SectionResultRow'> | null>(null);
  const [opened, { open, close }] = useDisclosure();
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const publish = async () => {
    setBusy(true);
    setError(undefined);
    try {
      setData(await unwrap(staffApi.sis.POST('/assessment/sections/{sectionId}/terms/{termId}/publish', { params: { path: { sectionId: data.section_id, termId: data.term.id } }, body: { kind } })));
      setJustPublished(true);
      close();
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  const averaged = kind !== 'mid' && data.students.some((s) => s.result.has_average);
  return (
    <>
      <div>
        <Anchor component={Link} to={`/results?term=${data.term.id}&kind=${kind}`} fz="sm">
          {t('sheet.back')}
        </Anchor>
        <PageHeader
          title={t('publish.title', { section: sectionName(data.grade, data.section_code) })}
          subtitle={[t('publish.subtitle', { term: termName(data.term.code), kind: t(`result.kind.${kind}`) }), data.published_at && t('results.publishedOn', { date: formatDate(data.published_at, locale) })].filter(Boolean).join(' · ')}
          actions={
            <>
              <NoorMenu data={data} onError={setError} />
              {averaged && (
                <Button variant="default" component={Link} to={`/results/conduct/${data.section_id}/${data.term.id}`}>
                  {t('results.conduct')}
                </Button>
              )}
              {!data.published_at && canPublish(me) && (
                <Button onClick={open} disabled={data.blockers.length > 0}>
                  {t('publish.publish')}
                </Button>
              )}
            </>
          }
        />
      </div>
      {justPublished && (
        <Alert color="teal" variant="light" role="status">
          {t('publish.done')}
        </Alert>
      )}
      {data.blockers.length > 0 && (
        <Alert color="red" variant="light" title={t('publish.blocked')}>
          {data.blockers.map((b) => (
            <Text key={b} fz="sm">
              {t(`publish.block.${b}`)}
            </Text>
          ))}
          {data.gaps.length > 0 && <Text fz="sm">{t('publish.gaps', { names: data.gaps.map((g) => `${localized(g.student, locale)} (${localized(g.subject, locale)})`).join('، ') })}</Text>}
        </Alert>
      )}
      {!data.published_at && data.warnings.length > 0 && (
        <Alert color="yellow" variant="light">
          {data.warnings.map((w) => (
            <Text key={w} fz="sm">
              {t(`publish.warn.${w}`)}
            </Text>
          ))}
        </Alert>
      )}
      {!data.published_at && data.blockers.length === 0 && !canPublish(me) && <Alert variant="light">{t('publish.onlyPrincipal')}</Alert>}
      {data.students.length > 0 && (
        <Card>
          <Table.ScrollContainer minWidth={420}>
            <Table verticalSpacing="sm" horizontalSpacing="lg" data-testid="section-results">
              <Table.Thead>
                <Table.Tr>
                  <Table.Th>{t('publish.student')}</Table.Th>
                  {averaged && <Table.Th ta="center">{t('publish.average')}</Table.Th>}
                  {kind !== 'mid' && <Table.Th>{t('publish.outcome')}</Table.Th>}
                </Table.Tr>
              </Table.Thead>
              <Table.Tbody>
                {data.students.map((s) => (
                  <Table.Tr key={s.student_id}>
                    <Table.Td>
                      <Anchor component="button" type="button" onClick={() => setShown(s)}>
                        {localized(s.name, locale)}
                      </Anchor>
                    </Table.Td>
                    {averaged && (
                      <Table.Td ta="center" fw={600}>
                        {s.result.average ?? '—'}
                      </Table.Td>
                    )}
                    {kind !== 'mid' && (
                      <Table.Td>
                        <OutcomeBadge outcome={s.result.outcome} />
                      </Table.Td>
                    )}
                  </Table.Tr>
                ))}
              </Table.Tbody>
            </Table>
          </Table.ScrollContainer>
        </Card>
      )}
      <Modal opened={opened} onClose={close} title={t('publish.publish')} centered closeButtonProps={{ 'aria-label': t('action.close') }}>
        <Stack>
          <Text>{t('publish.confirm', { count: String(data.students.length) })}</Text>
          <ErrorAlert error={error} />
          <Group>
            <Button onClick={publish} loading={busy}>
              {t('publish.publish')}
            </Button>
            <Button variant="default" onClick={close}>
              {t('action.cancel')}
            </Button>
          </Group>
        </Stack>
      </Modal>
      <Modal opened={!!shown} onClose={() => setShown(null)} title={shown && localized(shown.name, locale)} size="xl" centered closeButtonProps={{ 'aria-label': t('action.close') }}>
        {shown && <ResultCard result={shown.result} />}
      </Modal>
    </>
  );
}
