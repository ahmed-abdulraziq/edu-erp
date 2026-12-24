import { Alert, Button, Group, SimpleGrid, Stack, Text, Textarea } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';
import { staffApi, unwrap, type SisModel } from '../../../api/client';
import { ErrorAlert } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { tokens } from '../../../theme/tokens';
import { timeOf } from '../money';
import { Card, formatDate, isolate } from '../ui';
import { useLetter, useSectionName } from './shared';

export type Sheet = SisModel<'GradeSheet'>;
export type Part = 'mid' | 'end';
export const sheetPath = (s: Pick<Sheet, 'section_id' | 'plan_id' | 'part'>) => ({ sectionId: s.section_id, planId: s.plan_id, part: s.part });
export const loadSheet = (sectionId: string, planId: string, part: string) =>
  unwrap(staffApi.sis.GET('/assessment/sheets/{sectionId}/{planId}/{part}', { params: { path: { sectionId, planId, part } } }));

/** توزيع التقديرات: أعمدة بلون واحد، وعدد كل تقدير بجانبه. */
export function DistributionBars({ sheet }: { sheet: Sheet }) {
  const { t } = useTranslation();
  const letter = useLetter();
  const d = sheet.distribution;
  if (!d) return null;
  const top = Math.max(1, ...d.letters.map((l) => l.count));
  return (
    <Stack gap={8} component="ul" m={0} p={0} style={{ listStyle: 'none' }} aria-label={t('review.distribution')} data-testid="distribution">
      {d.letters.map((l) => (
        <Group key={l.letter} component="li" gap="sm" wrap="nowrap">
          <Text fw={600} w={28}>
            {letter(l.letter)}
          </Text>
          <div aria-hidden style={{ flex: 1, height: 14, background: tokens.color.divider, borderRadius: 4 }}>
            <div style={{ width: `${(l.count / top) * 100}%`, height: '100%', background: tokens.color.primary, borderRadius: 4 }} />
          </div>
          <Text w={24} ta="end">
            {l.count}
          </Text>
        </Group>
      ))}
    </Stack>
  );
}

/** مراجعة كشف مرفوع: التوزيع والتنبيهات، ثم اعتماد أو إعادة بملاحظة. وكشف لم يُرفع للعرض وحده. */
export function ReviewPanel({ sheet, showOpen, onDecided }: { sheet: Sheet; showOpen?: boolean; onDecided: (sheet: Sheet, approved: boolean) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const section = useSectionName();
  const [note, setNote] = useState('');
  const [busy, setBusy] = useState<'approve' | 'return' | null>(null);
  const [error, setError] = useState<unknown>();
  const d = sheet.distribution;
  const pending = sheet.status === 'submitted' && sheet.can_review;

  const decide = async (approve: boolean) => {
    setBusy(approve ? 'approve' : 'return');
    setError(undefined);
    try {
      const params = { path: sheetPath(sheet) };
      const next = await unwrap(
        approve
          ? staffApi.sis.POST('/assessment/sheets/{sectionId}/{planId}/{part}/approve', { params, body: { version: sheet.version } })
          : staffApi.sis.POST('/assessment/sheets/{sectionId}/{planId}/{part}/return', { params, body: { version: sheet.version, note: note.trim() } }),
      );
      onDecided(next, approve);
    } catch (e) {
      setError(e);
    } finally {
      setBusy(null);
    }
  };

  const title = `${localized(sheet.subject, locale)} · ${section(sheet.grade, sheet.section_code)}`;
  return (
    <Card p="lg" role="region" aria-label={title}>
      <SimpleGrid cols={{ base: 1, md: 2 }} spacing="xl">
        <Stack gap="sm">
          <div>
            <Text component="h2" fz={tokens.font.size.h3} fw={700} m={0}>
              {title}
            </Text>
            <Text fz="sm" c="dimmed">
              {[
                t(`result.kind.${sheet.part}`),
                sheet.submitted_by && t('sheet.submittedBy', { name: localized(sheet.submitted_by, locale) }),
                sheet.submitted_at && `${formatDate(sheet.submitted_at, locale)} ${isolate(timeOf(sheet.submitted_at))}`,
              ]
                .filter(Boolean)
                .join(' · ')}
            </Text>
          </div>
          <DistributionBars sheet={sheet} />
          {d && (
            <Text fz="sm" c="dimmed">
              {[
                d.average != null && t('review.average', { value: String(d.average) }),
                d.below_pass > 0 && t('review.below', { count: String(d.below_pass), pass: String(sheet.pass_mark) }),
                d.absent > 0 && t('review.absent', { count: String(d.absent) }),
              ]
                .filter(Boolean)
                .join(' · ')}
            </Text>
          )}
        </Stack>
        <Stack gap="sm">
          {d?.top_heavy && (
            <Alert color="yellow" variant="light">
              {t('review.topHeavy')}
            </Alert>
          )}
          {sheet.return_note && (
            <Alert color="yellow" variant="light">
              {t('sheet.returned', { name: localized(sheet.returned_by, locale), note: sheet.return_note })}
            </Alert>
          )}
          {pending && <Textarea label={t('review.note')} autosize minRows={2} maxLength={500} value={note} onChange={(e) => setNote(e.currentTarget.value)} />}
          <ErrorAlert error={error} />
          <Group>
            {pending && (
              <>
                <Button onClick={() => decide(true)} loading={busy === 'approve'} disabled={busy === 'return'}>
                  {t('review.approve')}
                </Button>
                <Button variant="default" onClick={() => decide(false)} loading={busy === 'return'} disabled={note.trim().length < 5 || busy === 'approve'}>
                  {t('review.return')}
                </Button>
              </>
            )}
            {showOpen && (
              <Button variant="default" component={Link} to={`/results/sheets/${sheet.section_id}/${sheet.plan_id}/${sheet.part}`}>
                {t('results.openSheet')}
              </Button>
            )}
          </Group>
        </Stack>
      </SimpleGrid>
    </Card>
  );
}
