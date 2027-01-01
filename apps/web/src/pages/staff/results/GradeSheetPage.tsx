import { Alert, Anchor, Badge, Button, FileButton, Group, Modal, Select, Stack, Table, Text, Textarea, TextInput, UnstyledButton } from '@mantine/core';
import { useMediaQuery } from '@mantine/hooks';
import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { useNavigate, useParams } from 'react-router';
import { ApiError, staffApi, unwrap, type SisModel } from '../../../api/client';
import { ErrorAlert, errorText, LoadState, useLoad } from '../../../components/common';
import { saveFile } from '../../../components/download';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { tokens } from '../../../theme/tokens';
import { timeOf } from '../money';
import { useMe } from '../StaffShell';
import { Card, CardTitle, formatDate, isolate, PageHeader } from '../ui';
import { loadSheet, ReviewPanel, sheetPath, type Sheet } from './ReviewPanel';
import './results.css';
import { canApprove, canPublish, canSeeAll, levels, markText, parseMark, useLetter, useSectionName, useTermName } from './shared';

type Item = SisModel<'SheetItem'>;
type Row = SisModel<'SheetRow'>;
type Mark = SisModel<'MarkInput'>;
type Texts = Record<string, string>;

const saveAfter = 900; // جزء من الثانية بعد آخر حرف: يُحفظ والمعلم في الخانة التالية
const key = (student: string, item: string) => `${student}:${item}`;
const noteKey = (student: string, item: string) => `${student}:${item}:note`;
const isLevel = (item: Item) => item.component === 'level';

function textsOf(sheet: Sheet, locale: 'ar' | 'en'): Texts {
  const texts: Texts = {};
  for (const row of sheet.students) {
    for (const c of row.cells) {
      texts[key(row.student_id, c.item_id)] = c.level ?? markText(c, locale);
      if (c.note) texts[noteKey(row.student_id, c.item_id)] = c.note;
    }
  }
  return texts;
}

/** ما يُرسل من الخانات، وما فيه خطأ منها، وما بقي فارغًا. */
function read(sheet: Sheet, items: Item[], texts: Texts) {
  const marks: Mark[] = [];
  const wrong = new Set<string>();
  let left = 0;
  for (const row of sheet.students) {
    for (const item of items) {
      const id = key(row.student_id, item.item_id);
      if (row.cells.find((c) => c.item_id === item.item_id)?.locked) continue;
      const text = texts[id] ?? '';
      if (isLevel(item)) {
        if (text) marks.push({ student_id: row.student_id, item_id: item.item_id, score: null, absence: null, level: text, note: texts[noteKey(row.student_id, item.item_id)]?.trim() || null });
        else left++;
        continue;
      }
      const value = parseMark(text, item.max!);
      if (value === undefined) wrong.add(id);
      else if (value === null) left++;
      else marks.push({ student_id: row.student_id, item_id: item.item_id, ...value, level: null, note: null });
    }
  }
  return { marks, wrong, left };
}

export function GradeSheetPage() {
  const { sectionId = '', planId = '', part = '' } = useParams();
  const loaded = useLoad(() => loadSheet(sectionId, planId, part), [sectionId, planId, part]);
  return <LoadState loaded={loaded}>{(sheet) => <SheetView key={`${sectionId}${planId}${part}`} fetched={sheet} />}</LoadState>;
}

/** كشف مادة في شعبة كما في لوحة الشاشات: جدول على الشاشة العريضة، وعمود واحد بخانات كبيرة على الجوال. يُحفظ وحده، ويُرفع للاعتماد. */
function SheetView({ fetched }: { fetched: Sheet }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const me = useMe();
  const navigate = useNavigate();
  const wide = useMediaQuery('(min-width: 48em)', true, { getInitialValueInEffect: false });
  const termName = useTermName();
  const sectionName = useSectionName();
  const [sheet, setSheet] = useState(fetched);
  const [texts, setTexts] = useState<Texts>(() => textsOf(fetched, locale));
  const [touched, setTouched] = useState(0); // كل تعديل يزيده: ما حُفظ هو ما كان وقت الإرسال
  const [savedTouch, setSavedTouch] = useState(0);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<unknown>();
  const [file, setFile] = useState<SisModel<'ParsedGradeSheet'>>();
  const [busy, setBusy] = useState(false);
  const [fixing, setFixing] = useState<{ row: Row; item: Item } | null>(null);
  const [log, setLog] = useState(0);

  const own = useMemo(() => sheet.items.filter((i) => i.part === sheet.part), [sheet]);
  const { marks, wrong, left } = useMemo(() => read(sheet, own, texts), [sheet, own, texts]);
  const unsaved = touched !== savedTouch;
  const outdated = error instanceof ApiError && ['sheet_changed', 'roster_changed', 'sheet_submitted'].includes(error.code);
  const girls = sheet.gender === 'girls';
  const back = `/results?term=${sheet.term.id}&kind=${sheet.part}`;

  const save = useCallback(async () => {
    setSaving(true);
    setError(undefined);
    try {
      const next = await unwrap(staffApi.sis.PUT('/assessment/sheets/{sectionId}/{planId}/{part}', { params: { path: sheetPath(sheet) }, body: { version: sheet.version, marks } }));
      setSheet(next);
      setSavedTouch(touched);
      return next;
    } catch (e) {
      setError(e);
      return null;
    } finally {
      setSaving(false);
    }
  }, [sheet, marks, touched]);

  useEffect(() => {
    if (!unsaved || saving || wrong.size > 0 || outdated || busy) return;
    const timer = setTimeout(save, error ? 5000 : saveAfter); // انقطعت الشبكة: تُعاد المحاولة، وما كُتب باقٍ
    return () => clearTimeout(timer);
  }, [unsaved, saving, wrong.size, outdated, busy, error, save]);

  useEffect(() => {
    if (!unsaved) return;
    const warn = (e: BeforeUnloadEvent) => e.preventDefault();
    window.addEventListener('beforeunload', warn);
    return () => window.removeEventListener('beforeunload', warn);
  }, [unsaved]);

  const change = (id: string, text: string) => {
    setTexts((x) => ({ ...x, [id]: text }));
    setTouched((n) => n + 1);
  };
  const leave = () => {
    if (!unsaved || window.confirm(t('sheet.leave'))) navigate(back);
  };
  const reload = async () => {
    setBusy(true);
    try {
      const next = await loadSheet(sheet.section_id, sheet.plan_id, sheet.part);
      setSheet(next);
      setTexts(textsOf(next, locale));
      setSavedTouch(touched);
      setError(undefined);
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  const submit = async () => {
    setBusy(true);
    try {
      const latest = unsaved || sheet.version === 0 ? await save() : sheet;
      if (latest) setSheet(await unwrap(staffApi.sis.POST('/assessment/sheets/{sectionId}/{planId}/{part}/submit', { params: { path: sheetPath(sheet) }, body: { version: latest.version } })));
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  const download = async () => {
    setError(undefined);
    try {
      const blob = await unwrap(staffApi.sis.GET('/assessment/sheets/{sectionId}/{planId}/{part}/excel', { params: { path: sheetPath(sheet), query: { locale } }, parseAs: 'blob' }));
      saveFile(blob as unknown as Blob, `${t('sheet.fileName')}-${sheet.section_code}-${localized(sheet.subject, locale)}.xlsx`);
    } catch (e) {
      setError(e);
    }
  };
  const upload = async (picked: File | null) => {
    if (!picked) return;
    setBusy(true);
    setError(undefined);
    try {
      const form = new FormData();
      form.append('file', picked);
      const parsed = await unwrap(staffApi.sis.POST('/assessment/sheets/{sectionId}/{planId}/{part}/excel', { params: { path: sheetPath(sheet) }, body: { file: picked.name }, bodySerializer: () => form }));
      setFile(parsed);
      if (parsed.marks.length > 0) {
        setTexts((x) => ({ ...x, ...Object.fromEntries(parsed.marks.map((m) => [key(m.student_id, m.item_id), m.level ?? markText(m, locale)])) }));
        setTouched((n) => n + 1);
      }
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };

  const correctable = sheet.status === 'approved' && (sheet.published ? canPublish(me) : canApprove(me));
  const grid: GridProps = { sheet, own, texts, wrong, girls, editable: sheet.can_edit, change, onCorrect: correctable ? (row, item) => setFixing({ row, item }) : undefined };

  return (
    <>
      <div>
        <Anchor component="button" type="button" fz="sm" onClick={leave}>
          {t('sheet.back')}
        </Anchor>
        <PageHeader
          title={`${localized(sheet.subject, locale)} · ${sectionName(sheet.grade, sheet.section_code)}`}
          subtitle={t(girls ? 'sheet.subtitleGirls' : 'sheet.subtitle', { term: termName(sheet.term.code), kind: t(`result.kind.${sheet.part}`), count: String(sheet.students.length) })}
          actions={
            <>
              <Button variant="default" size="sm" onClick={download}>
                {t('sheet.download')}
              </Button>
              {sheet.can_edit && (
                <FileButton onChange={upload} accept=".xlsx">
                  {(props) => (
                    <Button variant="default" size="sm" loading={busy && !saving} {...props}>
                      {t('sheet.upload')}
                    </Button>
                  )}
                </FileButton>
              )}
            </>
          }
        />
      </div>
      {sheet.status === 'returned' && sheet.return_note && (
        <Alert color="yellow" variant="light">
          {t('sheet.returned', { name: localized(sheet.returned_by, locale), note: sheet.return_note })}
        </Alert>
      )}
      {sheet.can_edit && sheet.distribution?.top_heavy && (
        <Alert color="yellow" variant="light">
          {t('sheet.topHeavy')}
        </Alert>
      )}
      {!sheet.can_edit && !canSeeAll(me) && (
        <Alert color={sheet.status === 'approved' ? 'teal' : 'blue'} variant="light">
          {sheet.status === 'approved' ? t('sheet.approvedBy', { name: localized(sheet.approved_by, locale) }) : t('sheet.submitted')}
        </Alert>
      )}
      {file && <FileResult file={file} onClose={() => setFile(undefined)} />}
      {correctable && (
        <Text fz="sm" c="dimmed">
          {t(sheet.published ? 'sheet.publishedNote' : 'correct.hint')}
        </Text>
      )}
      {wide ? <WideGrid {...grid} /> : <NarrowGrid {...grid} />}
      {sheet.can_edit && (
        <footer className="grade-footer">
          <Group justify="space-between" gap="sm">
            <div aria-live="polite" style={{ flex: 1, minWidth: 220 }}>
              {outdated ? (
                <Alert color="red" variant="light" role="alert">
                  {errorText(error)}{' '}
                  <Anchor component="button" type="button" fz="sm" fw={600} onClick={reload}>
                    {t('sheet.reload')}
                  </Anchor>
                </Alert>
              ) : error ? (
                <ErrorAlert error={error} />
              ) : (
                <>
                  <Text fw={600} data-testid="sheet-state" c={wrong.size > 0 ? tokens.color.danger : undefined}>
                    {wrong.size > 0
                      ? t('sheet.fix')
                      : saving
                        ? t('sheet.saving')
                        : unsaved
                          ? t('sheet.unsaved')
                          : sheet.saved_at && sheet.version > 0
                            ? t('sheet.savedAt', { time: isolate(timeOf(sheet.saved_at)) })
                            : t('sheet.nothing')}
                  </Text>
                  <Text fz="sm" c="dimmed">
                    {left > 0 ? t('sheet.left', { count: String(left) }) : t('sheet.submitNote')}
                  </Text>
                </>
              )}
            </div>
            <Button size="lg" onClick={submit} loading={busy} disabled={left > 0 || wrong.size > 0 || outdated} fullWidth={!wide}>
              {t('sheet.submit')}
            </Button>
          </Group>
        </footer>
      )}
      {canSeeAll(me) && !sheet.can_edit && sheet.status !== 'none' && sheet.model !== 'levels' && <ReviewPanel sheet={sheet} onDecided={(next) => setSheet(next)} />}
      {canSeeAll(me) && !sheet.can_edit && sheet.model === 'levels' && sheet.status === 'submitted' && <ReviewPanel sheet={sheet} onDecided={(next) => setSheet(next)} />}
      {canSeeAll(me) && sheet.status === 'approved' && <CorrectionLog key={log} sheet={sheet} />}
      {fixing && (
        <CorrectModal
          sheet={sheet}
          {...fixing}
          onClose={() => setFixing(null)}
          onSaved={async () => {
            setFixing(null);
            setLog((n) => n + 1);
            await reload();
          }}
        />
      )}
    </>
  );
}

function FileResult({ file, onClose }: { file: SisModel<'ParsedGradeSheet'>; onClose: () => void }) {
  const { t } = useTranslation();
  return (
    <Alert color={file.issues.length > 0 ? 'yellow' : 'teal'} variant="light" withCloseButton closeButtonLabel={t('action.close')} onClose={onClose} role="status">
      <Text>{t('sheet.fileRead', { count: String(file.students) })}</Text>
      {file.issues.length > 0 && (
        <>
          <Text fw={600} mt="xs">
            {t('sheet.fileIssues')}
          </Text>
          <ul style={{ margin: 0, paddingInlineStart: 20 }}>
            {file.issues.slice(0, 20).map((i, n) => (
              <li key={n}>
                {t('sheet.fileRow', { row: String(i.row) })} {i.student && `(${isolate(i.student)})`}: {t(`sheet.issue.${i.code}`, { column: i.column ?? '', value: isolate(i.value ?? '') })}
              </li>
            ))}
          </ul>
        </>
      )}
    </Alert>
  );
}

interface GridProps {
  sheet: Sheet;
  own: Item[];
  texts: Texts;
  wrong: Set<string>;
  girls: boolean;
  editable: boolean;
  change: (id: string, text: string) => void;
  onCorrect?: (row: Row, item: Item) => void;
}

/** Enter والسهمان بين الطلاب في العمود نفسه. */
function useMoves() {
  const inputs = useRef(new Map<string, HTMLInputElement>());
  return (column: number, row: number) => ({
    ref: (el: HTMLInputElement | null) => {
      if (el) inputs.current.set(`${column}:${row}`, el);
      else inputs.current.delete(`${column}:${row}`);
    },
    onKeyDown: (e: React.KeyboardEvent) => {
      const step = e.key === 'Enter' || e.key === 'ArrowDown' ? 1 : e.key === 'ArrowUp' ? -1 : 0;
      const next = step && inputs.current.get(`${column}:${row + step}`);
      if (!next) return;
      e.preventDefault();
      next.focus();
      next.select();
    },
  });
}

function MarkInput({ row, item, grid, moves }: { row: Row; item: Item; grid: GridProps; moves: ReturnType<ReturnType<typeof useMoves>> }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const id = key(row.student_id, item.item_id);
  const text = grid.texts[id] ?? '';
  const value = parseMark(text, item.max!);
  const low = item.component === 'final' && grid.sheet.final_min != null && value?.score != null && value.score < grid.sheet.final_min;
  return (
    <TextInput
      className="grade-input"
      data-low={low || undefined}
      error={grid.wrong.has(id)}
      value={text}
      aria-label={t('sheet.markFor', { item: localized(item.name, locale), name: localized(row.name, locale) })}
      inputMode="decimal"
      enterKeyHint="next"
      autoComplete="off"
      maxLength={6}
      onChange={(e) => grid.change(id, e.currentTarget.value)}
      onFocus={(e) => e.currentTarget.select()}
      {...moves}
    />
  );
}

function LevelInput({ row, item, grid }: { row: Row; item: Item; grid: GridProps }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const id = key(row.student_id, item.item_id);
  const note = noteKey(row.student_id, item.item_id);
  return (
    <Group gap={6} wrap="nowrap" style={{ flex: 1 }}>
      <Select
        w={130}
        placeholder={t('sheet.level')}
        aria-label={t('sheet.markFor', { item: localized(item.name, locale), name: localized(row.name, locale) })}
        data={levels.map((l) => ({ value: l, label: t(`level.${l}`) }))}
        value={grid.texts[id] || null}
        onChange={(v) => grid.change(id, v ?? '')}
      />
      <TextInput
        style={{ flex: 1, minWidth: 90 }}
        placeholder={t('sheet.levelNote')}
        aria-label={`${t('sheet.levelNote')} · ${localized(row.name, locale)}`}
        maxLength={500}
        value={grid.texts[note] ?? ''}
        onChange={(e) => grid.change(note, e.currentTarget.value)}
      />
    </Group>
  );
}

function Shown({ row, item, grid }: { row: Row; item: Item; grid: GridProps }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const cell = row.cells.find((c) => c.item_id === item.item_id);
  const suffix = grid.girls ? 'f' : 'm';
  const text = !cell ? '—' : cell.level ? t(`level.${cell.level}`) : cell.absence ? t(`sheet.${cell.absence}.${suffix}`) : String(cell.score);
  if (!grid.onCorrect || item.part !== grid.sheet.part) return <Text c={cell?.absence === 'absent' ? tokens.color.danger : grid.editable ? 'dimmed' : undefined}>{text}</Text>;
  return (
    <UnstyledButton className="score-button" aria-label={`${t('correct.title')}: ${t('sheet.markFor', { item: localized(item.name, locale), name: localized(row.name, locale) })}`} onClick={() => grid.onCorrect!(row, item)}>
      {text}
    </UnstyledButton>
  );
}

function Total({ row, sheet }: { row: Row; sheet: Sheet }) {
  const letter = useLetter();
  const { t } = useTranslation();
  if (row.total == null) return <Text c="dimmed">—</Text>;
  return (
    <Group gap={6} justify="center" wrap="nowrap">
      <Text fw={700}>{row.total}</Text>
      <Badge variant="light" radius="sm" color={row.total < sheet.pass_mark ? 'red' : 'gray'}>
        {letter(row.letter)}
      </Badge>
      {row.below_final_min && (
        <Text fz="xs" c={tokens.color.warning}>
          {t('sheet.belowFinal', { min: String(sheet.final_min) })}
        </Text>
      )}
    </Group>
  );
}

function WideGrid(grid: GridProps) {
  const { sheet, own, editable, girls } = grid;
  const { t } = useTranslation();
  const { locale } = useLocale();
  const moves = useMoves();
  const totals = sheet.part === 'end' && sheet.model !== 'levels';
  return (
    <Card>
      <Table.ScrollContainer minWidth={260 + sheet.items.length * 100}>
        <Table verticalSpacing={6} horizontalSpacing="md" data-testid="grade-sheet">
          <Table.Thead>
            <Table.Tr>
              <Table.Th>{t(girls ? 'sheet.studentGirls' : 'sheet.student')}</Table.Th>
              {sheet.items.map((i) => (
                <Table.Th key={i.item_id} ta={isLevel(i) ? 'start' : 'center'}>
                  {localized(i.name, locale)}
                  {i.max != null && (
                    <Text fz={11} c="dimmed" fw={400}>
                      {t(i.part === sheet.part ? 'sheet.outOf' : 'sheet.outOfApproved', { max: String(i.max) })}
                    </Text>
                  )}
                </Table.Th>
              ))}
              {totals && <Table.Th ta="center">{t('sheet.total')}</Table.Th>}
            </Table.Tr>
          </Table.Thead>
          <Table.Tbody>
            {sheet.students.map((row, r) => (
              <Table.Tr key={row.student_id}>
                <Table.Td>{localized(row.name, locale)}</Table.Td>
                {sheet.items.map((i) => {
                  const column = own.indexOf(i);
                  const locked = row.cells.find((c) => c.item_id === i.item_id)?.locked;
                  return (
                    <Table.Td key={i.item_id} ta={isLevel(i) ? 'start' : 'center'}>
                      {!editable || column < 0 || locked ? (
                        <Shown row={row} item={i} grid={grid} />
                      ) : isLevel(i) ? (
                        <LevelInput row={row} item={i} grid={grid} />
                      ) : (
                        <Group justify="center">
                          <MarkInput row={row} item={i} grid={grid} moves={moves(column, r)} />
                        </Group>
                      )}
                    </Table.Td>
                  );
                })}
                {totals && (
                  <Table.Td ta="center">
                    <Total row={row} sheet={sheet} />
                  </Table.Td>
                )}
              </Table.Tr>
            ))}
          </Table.Tbody>
        </Table>
      </Table.ScrollContainer>
      {editable && sheet.model !== 'levels' && (
        <Text fz="sm" c="dimmed" p="md" style={{ borderTop: `1px solid ${tokens.color.divider}` }}>
          {t('sheet.hint')}
        </Text>
      )}
    </Card>
  );
}

/** على الجوال: خانة واحدة في كل مرة، ويختارها من الشريط الثابت. زر الغياب: غائب، ثم بعذر، ثم لا غياب. */
function NarrowGrid(grid: GridProps) {
  const { sheet, own, texts, editable, girls } = grid;
  const { t } = useTranslation();
  const { locale } = useLocale();
  const moves = useMoves();
  const [active, setActive] = useState(() => (own.find((i) => sheet.students.some((s) => !s.cells.some((c) => c.item_id === i.item_id))) ?? own[0])?.item_id);
  const item = own.find((i) => i.item_id === active) ?? own[0];
  if (!item) return null;
  const suffix = girls ? 'f' : 'm';
  return (
    <div data-testid="grade-sheet">
      {own.length > 1 && (
        <div className="grade-pills" role="group" aria-label={t('template.item')}>
          {own.map((i) => {
            const n = sheet.students.filter((s) => (texts[key(s.student_id, i.item_id)] ?? '').trim()).length;
            return (
              <UnstyledButton key={i.item_id} className="grade-pill" aria-pressed={i === item} onClick={() => setActive(i.item_id)}>
                <Text fz="sm" fw={600} span display="block">
                  {localized(i.name, locale)}
                </Text>
                <Text fz={11} span display="block">
                  {[i.max != null && t('sheet.outOf', { max: String(i.max) }), t('results.countOf', { n: String(n), total: String(sheet.students.length) })].filter(Boolean).join(' · ')}
                </Text>
              </UnstyledButton>
            );
          })}
        </div>
      )}
      <Stack gap={6} component="ul" m={0} p={0} style={{ listStyle: 'none' }}>
        {sheet.students.map((row, r) => {
          const id = key(row.student_id, item.item_id);
          const name = localized(row.name, locale);
          const value = item.max != null ? parseMark(texts[id] ?? '', item.max) : null;
          const next = value?.absence === 'absent' ? markText({ absence: 'excused' }, locale) : value?.absence === 'excused' ? '' : markText({ absence: 'absent' }, locale);
          const locked = row.cells.find((c) => c.item_id === item.item_id)?.locked;
          return (
            <li key={row.student_id} className="grade-row" style={isLevel(item) ? { flexWrap: 'wrap' } : undefined}>
              <div style={{ flex: 1, minWidth: isLevel(item) ? '100%' : 0 }}>
                <Text fz="sm" fw={500} lineClamp={2} lh={1.4}>
                  {name}
                </Text>
                {row.total != null && (
                  <Text fz="xs" c={row.total < sheet.pass_mark ? tokens.color.danger : 'dimmed'}>
                    {t('sheet.totalNow', { total: String(row.total) })}
                  </Text>
                )}
              </div>
              {!editable || locked ? (
                <Shown row={row} item={item} grid={grid} />
              ) : isLevel(item) ? (
                <LevelInput row={row} item={item} grid={grid} />
              ) : (
                <>
                  <UnstyledButton
                    className="grade-absent"
                    aria-pressed={!!value?.absence}
                    data-excused={value?.absence === 'excused' || undefined}
                    aria-label={t('sheet.absentFor', { name })}
                    onClick={() => grid.change(id, next)}
                  >
                    {t(`sheet.${value?.absence === 'excused' ? 'excused' : 'absent'}.${suffix}`)}
                  </UnstyledButton>
                  <MarkInput row={row} item={item} grid={grid} moves={moves(0, r)} />
                </>
              )}
            </li>
          );
        })}
      </Stack>
    </div>
  );
}

function CorrectModal({ sheet, row, item, onClose, onSaved }: { sheet: Sheet; row: Row; item: Item; onClose: () => void; onSaved: () => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const cell = row.cells.find((c) => c.item_id === item.item_id);
  const [text, setText] = useState(cell?.level ?? markText(cell, locale));
  const [reason, setReason] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const value = isLevel(item) ? null : parseMark(text, item.max!);
  const valid = (isLevel(item) ? !!text : !!value) && reason.trim().length >= 5;
  const save = async () => {
    setBusy(true);
    setError(undefined);
    try {
      const body = { student_id: row.student_id, item_id: item.item_id, score: value?.score ?? null, absence: value?.absence ?? null, level: isLevel(item) ? text : null, note: cell?.note ?? null, reason: reason.trim() };
      await unwrap(staffApi.sis.POST('/assessment/sheets/{sectionId}/{planId}/corrections', { params: { path: { sectionId: sheet.section_id, planId: sheet.plan_id } }, body }));
      onSaved();
    } catch (e) {
      setError(e);
      setBusy(false);
    }
  };
  return (
    <Modal opened onClose={onClose} title={t('correct.title')} centered closeButtonProps={{ 'aria-label': t('action.close') }}>
      <Stack>
        <Text fw={600}>{t('sheet.markFor', { item: localized(item.name, locale), name: localized(row.name, locale) })}</Text>
        <Text fz="sm" c="dimmed">
          {t(sheet.published ? 'correct.textPublished' : 'correct.text')}
        </Text>
        {isLevel(item) ? (
          <Select label={t('correct.value')} data={levels.map((l) => ({ value: l, label: t(`level.${l}`) }))} value={text || null} onChange={(v) => setText(v ?? '')} />
        ) : (
          <TextInput label={t('correct.value')} description={t('sheet.outOf', { max: String(item.max) })} inputMode="decimal" value={text} error={value === undefined} onChange={(e) => setText(e.currentTarget.value)} data-autofocus />
        )}
        <Textarea label={t('correct.reason')} autosize minRows={2} maxLength={500} value={reason} onChange={(e) => setReason(e.currentTarget.value)} />
        <ErrorAlert error={error} />
        <Group>
          <Button onClick={save} loading={busy} disabled={!valid}>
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

function CorrectionLog({ sheet }: { sheet: Sheet }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const loaded = useLoad(
    () => unwrap(staffApi.sis.GET('/assessment/sheets/{sectionId}/{planId}/corrections', { params: { path: { sectionId: sheet.section_id, planId: sheet.plan_id } } })),
    [sheet.section_id, sheet.plan_id],
  );
  if (!loaded.data?.length) return null;
  const show = (v: SisModel<'CorrectionValue'> | null | undefined) => (!v ? '—' : v.level ? t(`level.${v.level}`) : isolate(markText(v, locale)));
  return (
    <Card role="region" aria-label={t('correct.log')}>
      <CardTitle>{t('correct.log')}</CardTitle>
      <Stack gap={0}>
        {loaded.data.map((c) => (
          <div key={`${c.student_id}${c.at}`} style={{ padding: '10px 20px', borderBottom: `1px solid ${tokens.color.divider}` }}>
            <Group gap="xs">
              <Text fw={600}>{localized(c.student, locale)}</Text>
              <Text>{t('correct.change', { item: localized(c.item, locale), from: show(c.old), to: show(c.new) })}</Text>
              {c.after_publish && (
                <Badge variant="light" color="yellow" radius="sm">
                  {t('correct.after')}
                </Badge>
              )}
            </Group>
            <Text fz="sm" c="dimmed">
              {[c.reason, localized(c.by, locale), `${formatDate(c.at, locale)} ${isolate(timeOf(c.at))}`].filter(Boolean).join(' · ')}
            </Text>
          </div>
        ))}
      </Stack>
    </Card>
  );
}
