import { Button, Checkbox, Group, Modal, Select, Stack, Text, TextInput, Textarea, UnstyledButton } from '@mantine/core';
import { useDebouncedValue } from '@mantine/hooks';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { staffApi, unwrap, type SisModel } from '../../../api/client';
import { ErrorAlert, useLoad } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { tokens } from '../../../theme/tokens';
import { useTermName } from '../results/shared';
import { useMe } from '../StaffShell';
import { Card, isolate, Ltr } from '../ui';
import type { DocumentRow } from './shared';

export interface IssueTarget {
  student?: { id: string; name: SisModel<'LocalizedText'> };
  request?: SisModel<'DocumentRequestRow'>;
}

const kinds = ['enrollment', 'conduct', 'statement', 'transcript', 'result_notice'] as const;

function StudentPicker({ onPick }: { onPick: (s: NonNullable<IssueTarget['student']>) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [text, setText] = useState('');
  const [q] = useDebouncedValue(text.trim(), 300);
  const found = useLoad(() => (q.length >= 2 ? unwrap(staffApi.sis.GET('/students', { params: { query: { q, page_size: 8 } } })) : Promise.resolve(undefined)), [q]);
  return (
    <div>
      <TextInput label={t('docs.find')} value={text} onChange={(e) => setText(e.currentTarget.value)} autoComplete="off" data-autofocus />
      <ErrorAlert error={found.error} />
      {q.length >= 2 && found.data && (
        <Card mt="xs" role="listbox" aria-label={t('docs.find')}>
          {found.data.items.length === 0 && (
            <Text p="md" c="dimmed">
              {t('docs.noMatch')}
            </Text>
          )}
          {found.data.items.map((s) => (
            <UnstyledButton key={s.id} role="option" aria-selected={false} w="100%" px="md" py="xs" mih={tokens.size.control} style={{ borderBottom: `1px solid ${tokens.color.divider}` }} onClick={() => onPick({ id: s.id, name: s.legal_name })}>
              <Text fw={600}>{localized(s.legal_name, locale)}</Text>
              <Text fz="sm" c="dimmed">
                <Ltr>{s.student_number}</Ltr>
                {s.grade && ` · ${localized(s.grade.name, locale)}${s.section_code ? ` / ${isolate(s.section_code)}` : ''}`}
              </Text>
            </UnstyledButton>
          ))}
        </Card>
      )}
    </div>
  );
}

/** إصدار وثيقة لطالب: مباشرة، أو جوابًا لطلب ولي الأمر. الإفادة وحدها يُكتب نصها. */
export function IssueModal({ target, onClose, onIssued }: { target: IssueTarget | null; onClose: () => void; onIssued: (d: DocumentRow) => void }) {
  const { t } = useTranslation();
  return (
    <Modal opened={target !== null} onClose={onClose} title={t('docs.issue')} size="lg">
      {target && <IssueForm target={target} onIssued={onIssued} />}
    </Modal>
  );
}

function IssueForm({ target, onIssued }: { target: IssueTarget; onIssued: (d: DocumentRow) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const termName = useTermName();
  const me = useMe();
  const request = target.request;
  const [student, setStudent] = useState(target.student);
  const [kind, setKind] = useState<string>(request?.kind ?? 'enrollment');
  const [release, setRelease] = useState<string | null>(null);
  const [to, setTo] = useState(request?.addressed_to ?? '');
  const [body, setBody] = useState({ ar: '', en: '' });
  const [visible, setVisible] = useState(true);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const studentId = student?.id;
  const results = useLoad(
    () => (studentId && kind === 'result_notice' ? unwrap(staffApi.sis.GET('/students/{studentId}/documents', { params: { path: { studentId } } })).then((d) => d.results) : Promise.resolve([])),
    [studentId, kind],
  );
  const releases = results.data ?? [];
  const chosen = release ?? releases[0]?.release_id;
  const ready = studentId && (kind !== 'result_notice' || chosen) && (kind !== 'statement' || body.ar.trim().length >= 10);
  const issue = async () => {
    setBusy(true);
    setError(undefined);
    try {
      onIssued(
        await unwrap(
          staffApi.sis.POST('/documents', {
            body: {
              student_id: studentId ?? null, kind, release_id: kind === 'result_notice' ? (chosen ?? null) : null, addressed_to: kind === 'result_notice' ? null : to.trim() || null,
              request_id: request?.id ?? null, visible_to_guardian: visible, body: kind === 'statement' ? { ar: body.ar.trim(), en: body.en.trim() || null } : null,
            },
          }),
        ),
      );
    } catch (e) {
      setError(e);
      setBusy(false);
    }
  };
  // السجل الأكاديمي وإشعار النتيجة من ميزة النتائج
  const offered = kinds.filter((k) => me.features.includes('sis.results') || (k !== 'transcript' && k !== 'result_notice'));
  if (!student) return <StudentPicker onPick={setStudent} />;
  return (
    <Stack>
      <Group justify="space-between">
        <Text fw={600}>{localized(student.name, locale)}</Text>
        {!target.student && (
          <Button size="xs" variant="subtle" onClick={() => setStudent(undefined)}>
            {t('docs.change')}
          </Button>
        )}
      </Group>
      <Select label={t('docs.kind')} value={kind} onChange={(v) => v && setKind(v)} allowDeselect={false} disabled={!!request} data={offered.map((k) => ({ value: k, label: t(`doc.kind.${k}`) }))} />
      {request?.note && <Text c="dimmed">{t('docs.note', { note: request.note })}</Text>}
      {kind === 'result_notice' &&
        (releases.length === 0 && results.data ? (
          <Text c="dimmed">{t('error.no_result')}</Text>
        ) : (
          <Select
            label={t('docs.result')}
            value={chosen ?? null}
            onChange={setRelease}
            allowDeselect={false}
            data={releases.map((r) => ({ value: r.release_id, label: `${t(`result.kind.${r.kind}`)} · ${termName(r.term_code)} · ${isolate(r.academic_year)}` }))}
          />
        ))}
      {kind === 'statement' && (
        <>
          <Textarea label={t('docs.body')} value={body.ar} onChange={(e) => setBody({ ...body, ar: e.currentTarget.value })} autosize minRows={4} maxLength={1000} dir="rtl" required />
          <Textarea label={t('docs.bodyEn')} value={body.en} onChange={(e) => setBody({ ...body, en: e.currentTarget.value })} autosize minRows={2} maxLength={1000} dir="ltr" />
        </>
      )}
      {kind !== 'result_notice' && <TextInput label={t('docs.addressedTo')} description={t('docs.addressedToHint')} value={to} onChange={(e) => setTo(e.currentTarget.value)} maxLength={120} />}
      {!request && <Checkbox label={t('docs.visible')} checked={visible} onChange={(e) => setVisible(e.currentTarget.checked)} />}
      <ErrorAlert error={error ?? results.error} />
      <Button onClick={() => void issue()} loading={busy} disabled={!ready} style={{ alignSelf: 'flex-start' }}>
        {t('docs.issueNow')}
      </Button>
    </Stack>
  );
}
