import { Alert, Anchor, Button, Group, NumberInput, Table, Text, TextInput } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useParams } from 'react-router';
import { staffApi, unwrap, type SisModel } from '../../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { tokens } from '../../../theme/tokens';
import { Card, PageHeader } from '../ui';
import { useSectionName, useTermName } from './shared';

type Sheet = SisModel<'ConductSheet'>;
type Input = SisModel<'ConductInput'>;

/** السلوك يرصده الوكيل: من لم يُلمس يُحفظ 80. والمواظبة من الحضور للعرض. */
export function ConductPage() {
  const { sectionId = '', termId = '' } = useParams();
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/assessment/sections/{sectionId}/terms/{termId}/conduct', { params: { path: { sectionId, termId } } })), [sectionId, termId]);
  return <LoadState loaded={loaded}>{(data) => <Form key={`${sectionId}${termId}`} fetched={data} />}</LoadState>;
}

function Form({ fetched }: { fetched: Sheet }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const sectionName = useSectionName();
  const termName = useTermName();
  const [data, setData] = useState(fetched);
  const [rows, setRows] = useState<Record<string, Input>>(() => Object.fromEntries(fetched.students.map((s) => [s.student_id, { student_id: s.student_id, positive: s.positive, distinguished: s.distinguished, note: s.note }])));
  const [saved, setSaved] = useState(false);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const set = (id: string, change: Partial<Input>) => {
    setRows((r) => ({ ...r, [id]: { ...r[id]!, ...change } }));
    setSaved(false);
  };
  const save = async () => {
    setBusy(true);
    setError(undefined);
    try {
      setData(await unwrap(staffApi.sis.PUT('/assessment/sections/{sectionId}/terms/{termId}/conduct', { params: { path: { sectionId: data.section_id, termId: data.term.id } }, body: { students: Object.values(rows) } })));
      setSaved(true);
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  const number = (id: string, name: string, field: 'positive' | 'distinguished', max: number) => (
    <NumberInput
      w={84}
      min={0}
      max={max}
      allowDecimal={false}
      allowNegative={false}
      clampBehavior="strict"
      hideControls
      disabled={!data.can_edit}
      aria-label={`${t(`conduct.${field}`)} · ${name}`}
      value={rows[id]![field]}
      onChange={(v) => v !== '' && set(id, { [field]: Number(v) })}
    />
  );
  return (
    <>
      <div>
        <Anchor component={Link} to={`/results?term=${data.term.id}&kind=end`} fz="sm">
          {t('sheet.back')}
        </Anchor>
        <PageHeader title={t('conduct.title', { section: sectionName(data.grade, data.section_code) })} subtitle={termName(data.term.code)} />
      </div>
      <Text c="dimmed">{t(data.has_marks ? 'conduct.text' : 'conduct.words')}</Text>
      {data.published && <Alert variant="light">{t('conduct.published')}</Alert>}
      <Card>
        <Table.ScrollContainer minWidth={data.has_marks ? 860 : 520}>
          <Table verticalSpacing={6} horizontalSpacing="md" data-testid="conduct">
            <Table.Thead>
              <Table.Tr>
                <Table.Th>{t('sheet.student')}</Table.Th>
                {data.has_marks && (
                  <>
                    <Table.Th>{t('conduct.positive')}</Table.Th>
                    <Table.Th>{t('conduct.distinguished')}</Table.Th>
                    <Table.Th ta="center">{t('conduct.total')}</Table.Th>
                  </>
                )}
                <Table.Th ta="center">{t('conduct.absent')}</Table.Th>
                {data.has_marks && <Table.Th ta="center">{t('conduct.attendance')}</Table.Th>}
                <Table.Th>{t('conduct.note')}</Table.Th>
              </Table.Tr>
            </Table.Thead>
            <Table.Tbody>
              {data.students.map((s) => {
                const [r, name] = [rows[s.student_id]!, localized(s.name, locale)];
                return (
                  <Table.Tr key={s.student_id}>
                    <Table.Td>
                      {name}
                      {!s.saved && (
                        <Text fz="xs" c={tokens.color.warning}>
                          {t('conduct.notSaved')}
                        </Text>
                      )}
                    </Table.Td>
                    {data.has_marks && (
                      <>
                        <Table.Td>{number(s.student_id, name, 'positive', 80)}</Table.Td>
                        <Table.Td>{number(s.student_id, name, 'distinguished', 20)}</Table.Td>
                        <Table.Td ta="center" fw={700}>
                          {r.positive + r.distinguished}
                        </Table.Td>
                      </>
                    )}
                    <Table.Td ta="center">{s.absent_days}</Table.Td>
                    {data.has_marks && <Table.Td ta="center">{s.attendance}</Table.Td>}
                    <Table.Td>
                      <TextInput maxLength={500} disabled={!data.can_edit} aria-label={`${t('conduct.note')} · ${name}`} value={r.note ?? ''} onChange={(e) => set(s.student_id, { note: e.currentTarget.value || null })} />
                    </Table.Td>
                  </Table.Tr>
                );
              })}
            </Table.Tbody>
          </Table>
        </Table.ScrollContainer>
      </Card>
      <ErrorAlert error={error} />
      {data.can_edit && (
        <Group>
          <Button onClick={save} loading={busy}>
            {t('action.save')}
          </Button>
          {saved && (
            <Text c={tokens.color.success} role="status">
              {t('action.saved')}
            </Text>
          )}
        </Group>
      )}
    </>
  );
}
