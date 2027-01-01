import { Alert, Badge, Button, Group, Modal, Stack, Table, Text, Textarea } from '@mantine/core';
import { useState, type ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';
import { staffApi, unwrap, type SisModel } from '../../../api/client';
import { openLink } from '../../../components/download';
import { ErrorAlert } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { can, useMe } from '../StaffShell';
import { formatDate, isolate, Ltr } from '../ui';

type Me = Parameters<typeof can>[0];
export type DocumentRow = SisModel<'DocumentRow'>;

/** طلب إصدار بلا ما يخص نوعًا بعينه. */
export const plainOrder: SisModel<'IssueDocumentRequest'> = { student_id: null, kind: null, release_id: null, addressed_to: null, body: null, visible_to_guardian: true, request_id: null };

const feature = 'sis.documents';
export const canSeeDocuments = (me: Me) => can(me, feature, 'sis.documents.read');
export const canIssue = (me: Me) => can(me, feature, 'sis.documents.issue');
export const canManageDocuments = (me: Me) => can(me, feature, 'sis.documents.manage');

export const openDocument = (documentId: string) => openLink(unwrap(staffApi.sis.GET('/documents/{documentId}/link', { params: { path: { documentId } } })));

/** «إشعار نتيجة · أعمال الفصل» لإشعار النتيجة، وإلا اسم الوثيقة. */
export function useDocumentName() {
  const { t } = useTranslation();
  return (d: { kind: string; result_kind?: string | null }) => [t(`doc.kind.${d.kind}`), d.result_kind && t(`result.kind.${d.result_kind}`)].filter(Boolean).join(' · ');
}

const color: Record<string, string> = { valid: 'teal', revoked: 'red', superseded: 'yellow' };

export function DocumentStatus({ status }: { status: string }) {
  const { t } = useTranslation();
  return (
    <Badge variant="light" radius="sm" tt="none" color={color[status] ?? 'gray'}>
      {t(`doc.status.${status}`)}
    </Badge>
  );
}

/** نافذة سبب: للاعتذار عن طلب ولإلغاء وثيقة. */
export function ReasonModal({ opened, title, label, text, action, color, onClose, onSubmit }: {
  opened: boolean; title: string; label: string; text: string; action: string; color?: string; onClose: () => void; onSubmit: (reason: string) => Promise<void>;
}) {
  const { t } = useTranslation();
  const [reason, setReason] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const submit = async () => {
    setBusy(true);
    setError(undefined);
    try {
      await onSubmit(reason.trim());
      setReason('');
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  return (
    <Modal opened={opened} onClose={onClose} title={title}>
      <Stack>
        <Text c="dimmed">{text}</Text>
        <Textarea label={label} value={reason} onChange={(e) => setReason(e.currentTarget.value)} minLength={5} maxLength={300} autosize minRows={2} required />
        <ErrorAlert error={error} />
        <Group>
          <Button color={color} onClick={() => void submit()} loading={busy} disabled={reason.trim().length < 5}>
            {action}
          </Button>
          <Button variant="subtle" color="gray" onClick={onClose} disabled={busy}>
            {t('action.cancel')}
          </Button>
        </Group>
      </Stack>
    </Modal>
  );
}

/** وثائق صادرة: فتح كل منها، وإلغاؤها لمن يملكه. withStudent لقائمة المدرسة كلها. */
export function DocumentTable({ rows, withStudent = false, empty, onChanged }: { rows: DocumentRow[]; withStudent?: boolean; empty: ReactNode; onChanged: () => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const name = useDocumentName();
  const manager = canManageDocuments(useMe());
  const [revoking, setRevoking] = useState<DocumentRow | null>(null);
  const [error, setError] = useState<unknown>();
  if (rows.length === 0) {
    return (
      <Text p="lg" c="dimmed">
        {empty}
      </Text>
    );
  }
  return (
    <>
      <ErrorAlert error={error} />
      <Table.ScrollContainer minWidth={640}>
        <Table verticalSpacing="sm" horizontalSpacing="lg" data-testid="documents">
          <Table.Thead>
            <Table.Tr>
              <Table.Th>{t('docs.number')}</Table.Th>
              <Table.Th>{t('docs.kind')}</Table.Th>
              {withStudent && <Table.Th>{t('docs.student')}</Table.Th>}
              <Table.Th>{t('docs.issuedAt')}</Table.Th>
              <Table.Th>{t('docs.status')}</Table.Th>
              <Table.Th />
            </Table.Tr>
          </Table.Thead>
          <Table.Tbody>
            {rows.map((d) => (
              <Table.Tr key={d.id}>
                <Table.Td fw={600} style={{ whiteSpace: 'nowrap' }}>
                  <Ltr>{d.number}</Ltr>
                </Table.Td>
                <Table.Td>
                  {name(d)}
                  {(d.addressed_to || d.by_guardian || !d.visible_to_guardian) && (
                    <Text fz="sm" c="dimmed">
                      {[d.addressed_to, d.by_guardian && t('docs.byGuardian'), !d.visible_to_guardian && t('docs.hidden')].filter(Boolean).join(' · ')}
                    </Text>
                  )}
                </Table.Td>
                {withStudent && (
                  <Table.Td>
                    <Text component={Link} to={`/students/${d.student_id}?tab=documents`} c="inherit">
                      {localized(d.student_name, locale)}
                    </Text>
                    <Text fz="sm" c="dimmed">
                      <Ltr>{d.student_number}</Ltr>
                    </Text>
                  </Table.Td>
                )}
                <Table.Td style={{ whiteSpace: 'nowrap' }}>{formatDate(d.issued_at, locale)}</Table.Td>
                <Table.Td>
                  <DocumentStatus status={d.status} />
                  {d.revoke_reason && (
                    <Text fz="sm" c="dimmed">
                      {d.revoke_reason}
                    </Text>
                  )}
                </Table.Td>
                <Table.Td>
                  <Group gap="xs" justify="flex-end" wrap="nowrap">
                    <Button size="xs" variant="default" aria-label={t('docs.openLabel', { number: isolate(d.number) })} onClick={() => (setError(undefined), void openDocument(d.id).catch(setError))}>
                      {t('docs.open')}
                    </Button>
                    {manager && d.status !== 'revoked' && (
                      <Button size="xs" variant="subtle" color="red" aria-label={t('docs.revokeLabel', { number: isolate(d.number) })} onClick={() => setRevoking(d)}>
                        {t('docs.revoke')}
                      </Button>
                    )}
                  </Group>
                </Table.Td>
              </Table.Tr>
            ))}
          </Table.Tbody>
        </Table>
      </Table.ScrollContainer>
      <ReasonModal
        opened={revoking !== null}
        onClose={() => setRevoking(null)}
        title={t('docs.revokeTitle', { number: isolate(revoking?.number ?? '') })}
        text={t('docs.revokeText')}
        label={t('docs.revokeReason')}
        action={t('docs.revoke')}
        color="red"
        onSubmit={async (reason) => {
          await unwrap(staffApi.sis.POST('/documents/{documentId}/revoke', { params: { path: { documentId: revoking!.id } }, body: { reason } }));
          setRevoking(null);
          onChanged();
        }}
      />
    </>
  );
}

/** «صدرت الوثيقة 2027-000412» وزر فتحها. */
export function IssuedNote({ document }: { document: DocumentRow }) {
  const { t } = useTranslation();
  const [error, setError] = useState<unknown>();
  return (
    <Alert color="teal" variant="light" role="status">
      <Group justify="space-between">
        <Text>{t('docs.issued', { number: isolate(document.number) })}</Text>
        <Button size="xs" onClick={() => void openDocument(document.id).catch(setError)}>
          {t('docs.open')}
        </Button>
      </Group>
      <ErrorAlert error={error} />
    </Alert>
  );
}
