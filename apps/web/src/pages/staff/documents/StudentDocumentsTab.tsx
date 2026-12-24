import { Button, Group, Stack, Text } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { staffApi, unwrap, type SisModel } from '../../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { tokens } from '../../../theme/tokens';
import { useTermName } from '../results/shared';
import { useMe } from '../StaffShell';
import { Card, CardTitle, formatDate, isolate } from '../ui';
import { IssueModal, type IssueTarget } from './IssueModal';
import { canIssue, DocumentTable, IssuedNote, openDocument, plainOrder, type DocumentRow } from './shared';

/** وثائق طالب: نتائجه المنشورة للطباعة بضغطة، وما صدر له، وإصدار غيرها. */
export function StudentDocumentsTab({ student }: { student: { id: string; name: SisModel<'LocalizedText'> } }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const termName = useTermName();
  const issuer = canIssue(useMe());
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/students/{studentId}/documents', { params: { path: { studentId: student.id } } })), [student.id]);
  const [target, setTarget] = useState<IssueTarget | null>(null);
  const [issued, setIssued] = useState<DocumentRow>();
  const [busy, setBusy] = useState<string>();
  const [error, setError] = useState<unknown>();
  const done = (d: DocumentRow) => {
    setTarget(null);
    setIssued(d);
    loaded.reload();
  };
  const print = async (r: SisModel<'PrintableResult'>) => {
    setBusy(r.release_id);
    setError(undefined);
    try {
      if (r.document_id) await openDocument(r.document_id);
      else done(await unwrap(staffApi.sis.POST('/documents', { body: { ...plainOrder, student_id: student.id, kind: 'result_notice', release_id: r.release_id } })));
    } catch (e) {
      setError(e);
    } finally {
      setBusy(undefined);
    }
  };
  return (
    <LoadState loaded={loaded}>
      {(data) => (
        <Stack gap="lg">
          {issued && <IssuedNote key={issued.id} document={issued} />}
          <ErrorAlert error={error} />
          <Card>
            <CardTitle>{t('student.documentsPrint')}</CardTitle>
            {data.results.length === 0 && (
              <Text p="lg" c="dimmed">
                {t('student.documentsPrintNone')}
              </Text>
            )}
            {data.results.map((r) => {
              const title = `${t(`result.kind.${r.kind}`)} · ${termName(r.term_code)} · ${isolate(r.academic_year)}`;
              return (
                <Group key={r.release_id} justify="space-between" px="lg" py="sm" style={{ borderBottom: `1px solid ${tokens.color.divider}` }}>
                  <div>
                    <Text fw={500}>{title}</Text>
                    <Text fz="sm" c="dimmed">
                      {t('student.resultPublished', { date: formatDate(r.published_at, locale) })}
                    </Text>
                  </div>
                  {(r.document_id || issuer) && (
                    <Button size="xs" variant={r.document_id ? 'default' : 'light'} loading={busy === r.release_id} onClick={() => void print(r)} aria-label={`${t(r.document_id ? 'docs.open' : 'student.print')} · ${title}`}>
                      {t(r.document_id ? 'docs.open' : 'student.print')}
                    </Button>
                  )}
                </Group>
              );
            })}
          </Card>
          <Card>
            <CardTitle
              actions={
                issuer && (
                  <Button size="xs" onClick={() => setTarget({ student })}>
                    {t('docs.issue')}
                  </Button>
                )
              }
            >
              {t('docs.tab.issued')}
            </CardTitle>
            <DocumentTable rows={data.documents} empty={t('docs.none')} onChanged={loaded.reload} />
          </Card>
          <IssueModal target={target} onClose={() => setTarget(null)} onIssued={done} />
        </Stack>
      )}
    </LoadState>
  );
}
