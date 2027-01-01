import { Alert, Anchor, Badge, Button, Group, Modal, NativeSelect, Radio, SimpleGrid, Stack, Table, Text, Textarea, TextInput } from '@mantine/core';
import { useState, type FormEvent, type ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useParams } from 'react-router';
import { staffApi, unwrap, type SisModel } from '../../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../../components/common';
import { openLink } from '../../../components/download';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { tokens } from '../../../theme/tokens';
import { money } from '../money';
import { Card, CardTitle, formatDate, Ltr, PageHeader } from '../ui';
import { aboutText, inDays, daysLeft, kindText, RequestBadge } from './shared';

type Detail = SisModel<'DataRequestDetail'>;
type Preview = SisModel<'ErasurePreview'>;
interface Part {
  detail: Detail;
  onDone: () => void;
}

/** طلب واحد: ما طُلب، وما سيحدث إن وافقت المدرسة، وقبل أي موعد. */
export function DataRequestPage() {
  const { requestId = '' } = useParams();
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/data-requests/{requestId}', { params: { path: { requestId } } })), [requestId]);
  return <LoadState loaded={loaded}>{(detail) => <Request key={detail.request.status} detail={detail} onDone={loaded.reload} />}</LoadState>;
}

function Request({ detail, onDone }: Part) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const { request: r, erasure } = detail;
  const open = r.status === 'open';
  return (
    <>
      <div>
        <Anchor component={Link} to="/data-requests" fz="sm">
          {t('data.title')}
        </Anchor>
        <PageHeader
          title={t(`data.heading.${r.kind}`, { name: aboutText(t, r, locale) })}
          subtitle={
            <>
              <Ltr>{r.number}</Ltr>
              {open && ` · ${daysLeft(r.due_on) < 0 ? t('data.overdue', { when: inDays(daysLeft(r.due_on), locale) }) : t('data.dueIn', { when: inDays(daysLeft(r.due_on), locale) })}`}
            </>
          }
          actions={!open && <RequestBadge request={r} />}
        />
      </div>
      <SimpleGrid cols={{ base: 1, md: 2 }} spacing="lg" style={{ alignItems: 'start' }}>
        <Stack gap="lg">
          {r.kind === 'access' && <Access detail={detail} onDone={onDone} />}
          {r.kind === 'correction' && <Correction detail={detail} onDone={onDone} />}
          {erasure && <Erasure detail={detail} preview={erasure} onDone={onDone} />}
          {!open && r.kind !== 'access' && (
            <Card p="lg">
              <Text>{t(`data.closedAs.${r.status}`)}</Text>
            </Card>
          )}
        </Stack>
        <Stack gap="lg">
          <Facts detail={detail} />
          {open && <Other detail={detail} onDone={onDone} />}
        </Stack>
      </SimpleGrid>
    </>
  );
}

function Fact({ label, children }: { label: string; children: ReactNode }) {
  return (
    <Group justify="space-between" py="xs" wrap="nowrap" align="flex-start" style={{ borderTop: `1px solid ${tokens.color.divider}` }}>
      <Text c="dimmed" fz="sm">
        {label}
      </Text>
      <Text fz="sm" fw={600} ta="end" style={{ overflowWrap: 'anywhere' }}>
        {children}
      </Text>
    </Group>
  );
}

function Facts({ detail: { request: r, identity_check, student_status, erasure } }: { detail: Detail }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  return (
    <Card p="lg" role="region" aria-label={t('data.request')}>
      <Text component="h2" fz={tokens.font.size.h3} fw={700} m={0} mb="xs">
        {t('data.request')}
      </Text>
      <Fact label={t('data.kindTitle')}>{kindText(t, r)}</Fact>
      <Fact label={t('data.requester')}>{r.requester ? localized(r.requester, locale) : t('data.gone')}</Fact>
      <Fact label={t('data.identityOf')}>{identity_check ?? t('data.identityByApp')}</Fact>
      {r.student_id && (
        <Fact label={t('data.student')}>
          {r.student_name ? (
            <Anchor component={Link} to={`/students/${r.student_id}`} fz="sm" fw={600}>
              {localized(r.student_name, locale)}
            </Anchor>
          ) : (
            t('data.gone')
          )}
          {student_status && ` · ${t(`status.${student_status}`)}`}
        </Fact>
      )}
      <Fact label={t('data.received')}>{t(`data.receivedBy.${r.source}`, { date: formatDate(r.received_on, locale) })}</Fact>
      <Fact label={t('data.dueDate')}>{formatDate(r.due_on, locale)}</Fact>
      {r.extension_reason && <Fact label={t('data.extendedWhy')}>{r.extension_reason}</Fact>}
      {erasure?.guardian_too && <Fact label={t('data.balance')}>{money(erasure.outstanding - erasure.credit)}</Fact>}
      {r.note && <Fact label={t('data.noteOf')}>{r.note}</Fact>}
      {r.handled_at && <Fact label={t('data.handledOn')}>{formatDate(r.handled_at, locale)}</Fact>}
      {r.refusal && <Fact label={t('data.refusalWhy')}>{t(`data.refusal.${r.refusal}`)}</Fact>}
      {r.answer && <Fact label={t('data.answerSent')}>{r.answer}</Fact>}
    </Card>
  );
}

/** ينفذ، ويعرض الخطأ في مكانه، ثم يعيد القراءة. */
function useSend(onDone: () => void) {
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const send = async (work: () => Promise<unknown>) => {
    setBusy(true);
    setError(undefined);
    try {
      await work();
      onDone();
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  return { busy, error, send };
}

function Access({ detail: { request: r, has_file }, onDone }: Part) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const { busy, error, send } = useSend(onDone);
  const params = { path: { requestId: r.id } };
  const until = r.file_until && formatDate(r.file_until, locale);
  return (
    <Card>
      <CardTitle>{t('data.copy.title')}</CardTitle>
      <Stack p="lg">
        {r.status === 'open' ? (
          <>
            <Text>{t(r.student_id ? 'data.copy.whatStudent' : 'data.copy.whatOwn')}</Text>
            <Text c="dimmed" fz="sm">
              {t(r.source === 'app' ? 'data.copy.howApp' : 'data.copy.howSchool')}
            </Text>
            <Group>
              <Button loading={busy} onClick={() => send(() => unwrap(staffApi.sis.POST('/data-requests/{requestId}/deliver', { params })))}>
                {t(r.source === 'app' ? 'data.copy.send' : 'data.copy.make')}
              </Button>
            </Group>
          </>
        ) : (
          <Text>{t(r.status === 'done' ? (until ? 'data.copy.until' : 'data.copy.expired') : `data.closedAs.${r.status}`, { date: until ?? '' })}</Text>
        )}
        {has_file && (
          <Group>
            <Button variant="default" onClick={() => send(() => openLink(unwrap(staffApi.sis.POST('/data-requests/{requestId}/file', { params }))))}>
              {t('data.copy.download')}
            </Button>
          </Group>
        )}
        <ErrorAlert error={error} />
      </Stack>
    </Card>
  );
}

function Correction({ detail: { request: r, current_value, current_value_en, automatic }, onDone }: Part) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const { busy, error, send } = useSend(onDone);
  const [manual, setManual] = useState(!automatic);
  const [answer, setAnswer] = useState('');
  if (r.status !== 'open') return null;
  const shown = (value: string | null | undefined) => {
    if (!value) return '—';
    if (r.field === 'birth_date') return formatDate(value, locale);
    return r.field === 'gender' ? t(`gender.${value}`) : r.field === 'other' || r.field === 'legal_name' ? value : <Ltr>{value}</Ltr>;
  };
  const save = (e: FormEvent) => {
    e.preventDefault();
    void send(() => unwrap(staffApi.sis.POST('/data-requests/{requestId}/correct', { params: { path: { requestId: r.id } }, body: { manual, answer: manual ? answer.trim() : null } })));
  };
  return (
    <Card>
      <CardTitle>{t(`data.field.${r.field}`)}</CardTitle>
      <form onSubmit={save}>
        <Stack p="lg">
          <SimpleGrid cols={{ base: 1, xs: 2 }}>
            {r.field !== 'other' && (
              <div>
                <Text c="dimmed" fz="sm">
                  {t('data.now')}
                </Text>
                <Text fw={600}>{shown(current_value)}</Text>
                {r.field === 'legal_name' && current_value_en && <Ltr>{current_value_en}</Ltr>}
              </div>
            )}
            <div>
              <Text c="dimmed" fz="sm">
                {t('data.wanted')}
              </Text>
              <Text fw={600}>{shown(r.proposed ?? (r.proposed_en ? null : ''))}</Text>
              {r.proposed_en && <Ltr>{r.proposed_en}</Ltr>}
            </div>
          </SimpleGrid>
          <Text c="dimmed" fz="sm">
            {t('data.correct.check')}
          </Text>
          {automatic && (
            <Radio.Group value={manual ? 'manual' : 'auto'} onChange={(v) => setManual(v === 'manual')} aria-label={t('data.correct.how')}>
              <Stack gap="xs">
                <Radio value="auto" label={t('data.correct.auto')} />
                <Radio value="manual" label={t('data.correct.manual')} />
              </Stack>
            </Radio.Group>
          )}
          {manual && <Textarea label={t('data.correct.answer')} value={answer} onChange={(e) => setAnswer(e.currentTarget.value)} minLength={5} maxLength={500} autosize minRows={2} required />}
          <ErrorAlert error={error} />
          <Group>
            <Button type="submit" loading={busy}>
              {t(manual ? 'data.correct.done' : 'data.correct.approve')}
            </Button>
          </Group>
        </Stack>
      </form>
    </Card>
  );
}

function Erasure({ detail: { request: r }, preview, onDone }: Part & { preview: Preview }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const { busy, error, send } = useSend(onDone);
  const [academic, setAcademic] = useState('keep');
  const [confirm, setConfirm] = useState('');
  const items = preview.items.filter((i) => i.code !== 'academic');
  const choice = preview.items.some((i) => i.code === 'academic');
  const right = confirm.trim().toUpperCase() === r.number;
  return (
    <Card>
      <CardTitle>{t('data.erase.title')}</CardTitle>
      <Text px="lg" pt="md" c="dimmed" fz="sm">
        {t('data.erase.final')}
      </Text>
      <Table verticalSpacing="sm" horizontalSpacing="lg" data-testid="erasure">
        <Table.Tbody>
          {items.map((i) => (
            <Table.Tr key={i.code}>
              <Table.Td>
                {t(`data.item.${i.code}`)}
                {['attendance', 'volunteer', 'application', 'invoices', 'conduct', 'discounts'].includes(i.code) && (
                  <Text span c="dimmed" fz="sm">
                    {' '}
                    ({money(i.count)})
                  </Text>
                )}
              </Table.Td>
              <Table.Td ta="end">
                <Badge variant="light" radius="sm" color={i.action === 'delete' ? 'red' : 'blue'}>
                  {i.action === 'delete' ? t('data.erase.deleted') : i.until ? t('data.erase.until', { date: formatDate(i.until, locale) }) : t('data.erase.kept')}
                </Badge>
              </Table.Td>
            </Table.Tr>
          ))}
        </Table.Tbody>
      </Table>
      <Stack p="lg">
        {choice && (
          <Radio.Group label={t('data.item.academic')} value={academic} onChange={setAcademic}>
            <Stack gap="xs" mt="xs">
              <Radio value="keep" label={t('data.erase.academicKeep')} />
              <Radio value="delete" label={t('data.erase.academicDelete')} />
            </Stack>
          </Radio.Group>
        )}
        {preview.blocks.map((b) => (
          <Alert key={b} color="yellow" variant="light">
            {t(`error.${b}`)}
          </Alert>
        ))}
        {preview.blocks.length === 0 && (
          <>
            <TextInput label={t('data.erase.confirm')} placeholder={r.number} dir="ltr" value={confirm} onChange={(e) => setConfirm(e.currentTarget.value)} autoComplete="off" />
            <Group>
              <Button
                color="red"
                loading={busy}
                disabled={!right}
                onClick={() =>
                  send(() => unwrap(staffApi.sis.POST('/data-requests/{requestId}/erase', { params: { path: { requestId: r.id } }, body: { confirm: confirm.trim(), academic: choice && academic === 'delete' } })))
                }
              >
                {t('data.erase.do')}
              </Button>
            </Group>
          </>
        )}
        <ErrorAlert error={error} />
      </Stack>
    </Card>
  );
}

/** ما عدا التنفيذ: تمديد الموعد مرة، أو الاعتذار بسبب يقرؤه صاحب الطلب. */
function Other({ detail: { request: r, can_extend }, onDone }: Part) {
  const { t } = useTranslation();
  const [asking, setAsking] = useState<'extend' | 'refuse'>();
  return (
    <Group>
      {can_extend && (
        <Button variant="default" onClick={() => setAsking('extend')}>
          {t('data.extend')}
        </Button>
      )}
      <Button variant="default" onClick={() => setAsking('refuse')}>
        {t('data.refuse')}
      </Button>
      {asking && <Reason key={asking} way={asking} id={r.id} onClose={() => setAsking(undefined)} onDone={onDone} />}
    </Group>
  );
}

function Reason({ way, id, onClose, onDone }: { way: 'extend' | 'refuse'; id: string; onClose: () => void; onDone: () => void }) {
  const { t } = useTranslation();
  const [text, setText] = useState('');
  const [refusal, setRefusal] = useState('legal_obligation');
  const { busy, error, send } = useSend(() => (onClose(), onDone()));
  const params = { path: { requestId: id } };
  const submit = (e: FormEvent) => {
    e.preventDefault();
    void send(() =>
      way === 'extend'
        ? unwrap(staffApi.sis.POST('/data-requests/{requestId}/extend', { params, body: { reason: text.trim() } }))
        : unwrap(staffApi.sis.POST('/data-requests/{requestId}/refuse', { params, body: { refusal, answer: text.trim() } })),
    );
  };
  return (
    <Modal opened onClose={onClose} title={t(`data.${way}`)}>
      <form onSubmit={submit}>
        <Stack>
          <Text fz="sm" c="dimmed">
            {t(`data.${way}Hint`)}
          </Text>
          {way === 'refuse' && (
            <NativeSelect label={t('data.refusalWhy')} value={refusal} onChange={(e) => setRefusal(e.currentTarget.value)} data={['legal_obligation', 'repetitive', 'unfounded'].map((v) => ({ value: v, label: t(`data.refusal.${v}`) }))} />
          )}
          <Textarea label={t('data.reasonSent')} value={text} onChange={(e) => setText(e.currentTarget.value)} minLength={way === 'extend' ? 5 : 10} maxLength={way === 'extend' ? 300 : 500} autosize minRows={3} required />
          <ErrorAlert error={error} />
          <Group>
            <Button type="submit" loading={busy}>
              {t(`data.${way}`)}
            </Button>
          </Group>
        </Stack>
      </form>
    </Modal>
  );
}
