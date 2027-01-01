import { Alert, Badge, Group, Paper, SimpleGrid, Stack, Table, Text } from '@mantine/core';
import { useTranslation } from 'react-i18next';
import { type SisModel } from '../../../api/client';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { tokens } from '../../../theme/tokens';
import { OutcomeBadge, useLetter, useTermName } from './shared';

type Result = SisModel<'ResultDetail'>;
type Line = SisModel<'ResultLine'>;

/** نتيجة طالب كما يراها ولي أمره: المعدل والسلوك والمواظبة، ثم سطر لكل مادة. */
export function ResultCard({ result }: { result: Result }) {
  const { t } = useTranslation();
  const termName = useTermName();
  const facts = [
    { label: t('result.average.term', { term: termName(result.term_code) }), value: result.average },
    { label: t('result.average.year'), value: result.year_average },
    { label: t('result.conduct'), value: result.conduct },
    { label: t('result.attendance'), value: result.attendance },
    { label: t('result.absentDays'), value: result.absent_days },
  ].filter((f) => f.value != null);
  return (
    <Stack gap="md">
      {result.kind !== 'mid' && (
        <Group>
          <OutcomeBadge outcome={result.outcome} />
        </Group>
      )}
      <SimpleGrid cols={{ base: 2, sm: Math.max(2, facts.length) }} spacing="sm">
        {facts.map((f) => (
          <Paper key={f.label} withBorder radius="md" p="sm" style={{ borderColor: tokens.color.border }}>
            <Text fz="xs" c="dimmed">
              {f.label}
            </Text>
            <Text fz={tokens.font.size.h2} fw={700}>
              {f.value}
            </Text>
          </Paper>
        ))}
      </SimpleGrid>
      {result.conduct_note && <Alert variant="light">{result.conduct_note}</Alert>}
      <Table.ScrollContainer minWidth={260}>
        <Table verticalSpacing="sm">
          <Table.Thead>
            <Table.Tr>
              <Table.Th>{t('student.resultSubject')}</Table.Th>
              <Table.Th>{t('student.resultParts')}</Table.Th>
              <Table.Th ta="end">{t('student.resultMark')}</Table.Th>
            </Table.Tr>
          </Table.Thead>
          <Table.Tbody>
            {result.subjects.map((s) => (
              <SubjectRow key={s.subject_id} line={s} result={result} />
            ))}
          </Table.Tbody>
        </Table>
      </Table.ScrollContainer>
      <Text fz="sm" c="dimmed">
        {result.has_average && !result.year_complete ? `${t(result.basis === 'year' ? 'result.basisYear' : 'result.basisTerm')} ` : ''}
        {t('result.official')}
      </Text>
    </Stack>
  );
}

function SubjectRow({ line, result }: { line: Line; result: Result }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const letter = useLetter();
  const termName = useTermName();
  const parts = line.parts
    .map((p) => `${p.name ? localized(p.name, locale) : t(`result.part.${p.code}`)}: ${p.absence ? t(`result.absent.${p.absence}`) : t('results.countOf', { n: String(p.score ?? '—'), total: String(p.max) })}`)
    .join(' · ');
  return (
    <Table.Tr>
      <Table.Td fw={600}>
        {localized(line.subject, locale)}
        {result.has_average && !line.in_average && line.model !== 'levels' && (
          <Text fz="xs" c={tokens.color.warning} fw={400}>
            {t('result.excluded')}
          </Text>
        )}
      </Table.Td>
      <Table.Td>
        <Text fz="sm" c="dimmed">
          {parts}
        </Text>
        {line.note && <Text fz="sm">{line.note}</Text>}
        {(line.year_mark != null || line.status === 'failed') && line.terms.length > 1 && (
          <Text fz="sm">
            {[...line.terms.map((x) => `${termName(x.term_code)}: ${x.mark ?? '—'}`), line.year_mark != null && t('result.yearMark', { mark: String(line.year_mark) })].filter(Boolean).join(' · ')}
          </Text>
        )}
        {line.status === 'failed' && (
          <Text fz="sm" c={tokens.color.danger}>
            {t('result.notPassed')}
          </Text>
        )}
        {line.retakes.map((r) => (
          <Text key={r.term_id} fz="sm" c={tokens.color.warning}>
            {t(r.out_of === 100 ? 'result.retakeWhole' : 'result.retakeFrom', { term: termName(r.term_code), out_of: String(r.out_of), kept: String(r.kept) })}
          </Text>
        ))}
      </Table.Td>
      <Table.Td ta="end">
        {line.level ? (
          t(`level.${line.level}`)
        ) : line.mark != null ? (
          <Group gap={6} justify="flex-end" wrap="nowrap">
            <Text fw={700}>{line.mark}</Text>
            <Badge variant="light" radius="sm" miw="fit-content" style={{ flexShrink: 0 }} styles={{ label: { overflow: 'visible' } }} color={line.mark < result.pass_mark ? 'red' : 'teal'}>
              {letter(line.grade)}
            </Badge>
          </Group>
        ) : line.absence ? (
          <Text c={tokens.color.danger}>{t(`result.absent.${line.absence}`)}</Text>
        ) : (
          '—'
        )}
      </Table.Td>
    </Table.Tr>
  );
}
