import { Alert, Anchor, Badge, Button, Checkbox, Group, Modal, Stack, Table, Text, Textarea, TextInput, UnstyledButton } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useSearchParams } from 'react-router';
import { staffApi, unwrap, type SisModel } from '../../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { tokens } from '../../../theme/tokens';
import { useMe } from '../StaffShell';
import { Card, CardTitle, PageHeader } from '../ui';
import './results.css';
import { canApprove, canPublish, canSeeAll, markText, parseMark, useSectionName, useTermName } from './shared';

type Retake = SisModel<'RetakeItem'>;
const color: Record<string, string> = { open: 'gray', entered: 'blue', approved: 'teal', published: 'teal' };

/** الدور الثاني والتعثر: يرصدها معلم المادة، ويعتمدها الوكيل، ثم تُنشر لكل شعبة. */
export function RetakesPage() {
  const { t } = useTranslation();
  const [params] = useSearchParams();
  const term = params.get('term') ?? '';
  const me = useMe();
  const overview = useLoad(() => unwrap(staffApi.sis.GET('/assessment/overview', { params: { query: { term_id: term || undefined } } })), [term]);
  return (
    <LoadState loaded={overview}>
      {(o) => (
        <>
          <div>
            <Anchor component={Link} to={`/results?term=${o.term.id}${canSeeAll(me) ? '&kind=second' : ''}`} fz="sm">
              {t('sheet.back')}
            </Anchor>
            <TermHeader code={o.term.code} />
          </div>
          <Text c="dimmed">{t('retakes.text')}</Text>
          <List term={o.term.id} />
        </>
      )}
    </LoadState>
  );
}

function TermHeader({ code }: { code: string }) {
  const { t } = useTranslation();
  const termName = useTermName();
  return <PageHeader title={t('retakes.title', { round: t('results.retakes'), term: termName(code) })} />;
}

function List({ term }: { term: string }) {
  const { t } = useTranslation();
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/assessment/retakes', { params: { query: { term_id: term } } })), [term]);
  return (
    <LoadState loaded={loaded}>
      {(rows) =>
        rows.length === 0 ? (
          <Card p="lg">
            <Text c="dimmed">{t('retakes.none')}</Text>
          </Card>
        ) : (
          <>
            {(['second', 'carry'] as const).map((round) => rows.some((r) => r.round === round) && <Round key={round} term={term} title={t(`result.kind.${round}`)} fetched={rows.filter((r) => r.round === round)} />)}
          </>
        )
      }
    </LoadState>
  );
}

function Round({ term, title, fetched }: { term: string; title: string; fetched: Retake[] }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const me = useMe();
  const sectionName = useSectionName();
  const termName = useTermName();
  const [rows, setRows] = useState(fetched);
  const textOf = (r: Retake) => (r.is_absent ? markText({ absence: 'absent' }, locale) : markText({ score: r.score }, locale));
  const [texts, setTexts] = useState<Record<string, string>>({});
  const [picked, setPicked] = useState<string[]>([]);
  const [note, setNote] = useState('');
  const [busy, setBusy] = useState(false);
  const [saved, setSaved] = useState(false);
  const [error, setError] = useState<unknown>();
  const [correcting, setCorrecting] = useState<Retake>();
  const approver = canApprove(me);
  const editable = (r: Retake) => r.mine && r.status !== 'approved';
  const changed = rows.filter((r) => editable(r) && texts[r.retake_id] !== undefined && texts[r.retake_id] !== textOf(r));
  const valueOf = (r: Retake) => {
    const v = parseMark(texts[r.retake_id] ?? textOf(r), r.out_of);
    return v?.absence === 'excused' ? undefined : v; // الدور الثاني فرصة أخيرة: حضر أو غاب
  };
  const wrong = rows.some((r) => editable(r) && valueOf(r) === undefined);
  const merge = (next: Retake[]) => setRows((old) => old.map((r) => next.find((n) => n.retake_id === r.retake_id) ?? r));
  const run = async (call: () => Promise<Retake[]>) => {
    setBusy(true);
    setError(undefined);
    try {
      merge(await call());
      setPicked([]);
      setNote('');
      return true;
    } catch (e) {
      setError(e);
      return false;
    } finally {
      setBusy(false);
    }
  };
  const save = async () => {
    const marks = changed.map((r) => ({ retake_id: r.retake_id, score: valueOf(r)?.score ?? null, is_absent: valueOf(r)?.absence === 'absent' }));
    if (await run(() => unwrap(staffApi.sis.PUT('/assessment/retakes', { body: { marks } })))) {
      setTexts({});
      setSaved(true);
    }
  };
  const review = (approve: boolean) => run(() => unwrap(staffApi.sis.POST('/assessment/retakes/review', { body: { retake_ids: picked, approve, note: approve ? null : note.trim() } })));
  const waiting = rows.filter((r) => r.status === 'entered' && !r.return_note);

  return (
    <Card role="region" aria-label={title}>
      <CardTitle>{title}</CardTitle>
      <Table.ScrollContainer minWidth={820}>
        <Table verticalSpacing={6} horizontalSpacing="md">
          <Table.Thead>
            <Table.Tr>
              {approver && (
                <Table.Th w={40}>
                  <Checkbox
                    aria-label={t('retakes.status.entered')}
                    checked={waiting.length > 0 && waiting.every((r) => picked.includes(r.retake_id))}
                    disabled={waiting.length === 0}
                    onChange={(e) => setPicked(e.currentTarget.checked ? waiting.map((r) => r.retake_id) : [])}
                  />
                </Table.Th>
              )}
              <Table.Th>{t('sheet.student')}</Table.Th>
              <Table.Th>{t('retakes.subject')}</Table.Th>
              <Table.Th ta="center">{t('retakes.kept')}</Table.Th>
              <Table.Th ta="center">{t('retakes.score')}</Table.Th>
              <Table.Th ta="center">{t('retakes.mark')}</Table.Th>
              <Table.Th>{t('retakes.status')}</Table.Th>
            </Table.Tr>
          </Table.Thead>
          <Table.Tbody>
            {rows.map((r) => {
              const name = localized(r.student, locale);
              const status = r.published ? 'published' : r.status;
              return (
                <Table.Tr key={r.retake_id}>
                  {approver && (
                    <Table.Td>
                      {r.status !== 'open' && !r.published && (
                        <Checkbox
                          aria-label={t('retakes.select', { name: `${name} · ${localized(r.subject, locale)}` })}
                          checked={picked.includes(r.retake_id)}
                          onChange={(e) => {
                            const on = e.currentTarget.checked;
                            setPicked((p) => (on ? [...p, r.retake_id] : p.filter((x) => x !== r.retake_id)));
                          }}
                        />
                      )}
                    </Table.Td>
                  )}
                  <Table.Td>
                    {name}
                    <Text fz="xs" c="dimmed">
                      {sectionName(r.grade, r.section_code)}
                    </Text>
                  </Table.Td>
                  <Table.Td>
                    {localized(r.subject, locale)} · {termName(r.term_code)}
                    <Text fz="xs" c="dimmed">
                      {t(`retakes.reason.${r.reason}`)}
                    </Text>
                  </Table.Td>
                  <Table.Td ta="center">{r.kept}</Table.Td>
                  <Table.Td ta="center">
                    <Group gap={6} justify="center" wrap="nowrap">
                      {editable(r) ? (
                        <TextInput
                          className="grade-input"
                          inputMode="decimal"
                          maxLength={6}
                          autoComplete="off"
                          aria-label={t('sheet.markFor', { item: localized(r.subject, locale), name })}
                          value={texts[r.retake_id] ?? textOf(r)}
                          error={valueOf(r) === undefined}
                          onChange={(e) => {
                            const text = e.currentTarget.value;
                            setTexts((x) => ({ ...x, [r.retake_id]: text }));
                            setSaved(false);
                          }}
                        />
                      ) : r.published && canPublish(me) ? (
                        <UnstyledButton className="score-button" aria-label={`${t('correct.title')}: ${t('sheet.markFor', { item: localized(r.subject, locale), name })}`} onClick={() => setCorrecting(r)}>
                          {r.is_absent ? t('sheet.absent.m') : r.score}
                        </UnstyledButton>
                      ) : (
                        <Text>{r.is_absent ? t('sheet.absent.m') : (r.score ?? '—')}</Text>
                      )}
                      <Text fz="sm" c="dimmed">
                        {t('sheet.outOf', { max: String(r.out_of) })}
                      </Text>
                    </Group>
                  </Table.Td>
                  <Table.Td ta="center" fw={700}>
                    {r.mark ?? '—'}
                  </Table.Td>
                  <Table.Td>
                    <Badge variant="light" radius="sm" color={color[status]}>
                      {t(`retakes.status.${status}`)}
                    </Badge>
                    {r.return_note && (
                      <Text fz="xs" c={tokens.color.warning}>
                        {r.return_note}
                      </Text>
                    )}
                  </Table.Td>
                </Table.Tr>
              );
            })}
          </Table.Tbody>
        </Table>
      </Table.ScrollContainer>
      <Stack p="lg">
        <ErrorAlert error={error} />
        {rows.some(editable) && (
          <Group>
            <Button onClick={save} loading={busy} disabled={changed.length === 0 || wrong}>
              {t('action.save')}
            </Button>
            {saved && (
              <Text c={tokens.color.success} role="status">
                {t('action.saved')}
              </Text>
            )}
          </Group>
        )}
        {approver && picked.length > 0 && (
          <>
            <Textarea label={t('review.note')} autosize minRows={2} maxLength={500} value={note} onChange={(e) => setNote(e.currentTarget.value)} />
            <Group>
              <Button onClick={() => review(true)} loading={busy}>
                {t('retakes.approve', { count: String(picked.length) })}
              </Button>
              <Button variant="default" onClick={() => review(false)} disabled={busy || note.trim().length < 5}>
                {t('retakes.return')}
              </Button>
            </Group>
          </>
        )}
        {canSeeAll(me) && rows.every((r) => r.status === 'approved') && !rows.every((r) => r.published) && (
          <Alert variant="light">
            <Anchor component={Link} to={`/results?term=${term}&kind=${rows[0]!.round}`}>
              {t('retakes.publish')}
            </Anchor>
          </Alert>
        )}
      </Stack>
      {correcting && (
        <Correct
          retake={correcting}
          onClose={() => setCorrecting(undefined)}
          onSaved={(r) => {
            merge([r]);
            setCorrecting(undefined);
          }}
        />
      )}
    </Card>
  );
}

/** درجة منشورة: تُرفع بسبب مسجل، ويصل ولي الأمر إشعار. */
function Correct({ retake, onClose, onSaved }: { retake: Retake; onClose: () => void; onSaved: (saved: Retake) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [text, setText] = useState(markText({ score: retake.score }, locale));
  const [reason, setReason] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const score = parseMark(text, retake.out_of)?.score;
  const save = async () => {
    setBusy(true);
    setError(undefined);
    try {
      onSaved(await unwrap(staffApi.sis.POST('/assessment/retakes/{retakeId}/correct', { params: { path: { retakeId: retake.retake_id } }, body: { score: score!, reason: reason.trim() } })));
    } catch (e) {
      setError(e);
      setBusy(false);
    }
  };
  return (
    <Modal opened onClose={onClose} title={t('correct.title')} centered closeButtonProps={{ 'aria-label': t('action.close') }}>
      <Stack>
        <Text fw={600}>{t('sheet.markFor', { item: localized(retake.subject, locale), name: localized(retake.student, locale) })}</Text>
        <Text fz="sm" c="dimmed">
          {t('correct.textPublished')}
        </Text>
        <TextInput label={t('correct.value')} description={t('sheet.outOf', { max: String(retake.out_of) })} inputMode="decimal" value={text} error={text !== '' && score == null} onChange={(e) => setText(e.currentTarget.value)} data-autofocus />
        <Textarea label={t('correct.reason')} autosize minRows={2} maxLength={500} value={reason} onChange={(e) => setReason(e.currentTarget.value)} />
        <ErrorAlert error={error} />
        <Group>
          <Button onClick={save} loading={busy} disabled={score == null || reason.trim().length < 5}>
            {t('correct.save')}
          </Button>
          <Button variant="default" onClick={onClose}>
            {t('action.cancel')}
          </Button>
        </Group>
      </Stack>
    </Modal>
  );
}
