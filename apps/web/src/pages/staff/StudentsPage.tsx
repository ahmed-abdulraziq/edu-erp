import { Alert, Anchor, Button, Chip, Group, Pagination, Select, Table, Text, TextInput } from '@mantine/core';
import { useDebouncedValue } from '@mantine/hooks';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useNavigate } from 'react-router';
import { staffApi, unwrap } from '../../api/client';
import { LoadState, useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { tokens } from '../../theme/tokens';
import { can, useMe, wholeSchool } from './StaffShell';
import { useMoves } from './moves/shared';
import { Card, Ltr, PageHeader, StatusBadge } from './ui';

const pageSize = 25;
type Filter = 'all' | 'unplaced' | 'no_financial_guardian';

/** قائمة الطلاب: بحث، وتصفية بالصف والجنسية، وشرائح للنواقص، وجدول بصفحات. */
export function StudentsPage() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const me = useMe();
  const navigate = useNavigate();
  const moves = useMoves();
  const waiting = moves.data?.incoming.filter((m) => m.status === 'waiting').length ?? 0;
  const [search, setSearch] = useState('');
  const [q] = useDebouncedValue(search.trim(), 300);
  const [gradeId, setGradeId] = useState<string | null>(null);
  const [nationality, setNationality] = useState<string | null>(null);
  const [filter, setFilter] = useState<Filter>('all');
  const [page, setPage] = useState(1);

  const structure = useLoad(() => unwrap(staffApi.sis.GET('/academic/structure', {})), []);
  const grades = (structure.data?.stages ?? []).flatMap((s) => s.grades).map((g) => ({ value: g.id, label: localized(g.name, locale) }));
  const students = useLoad(
    () =>
      unwrap(
        staffApi.sis.GET('/students', {
          params: {
            query: {
              q: q || undefined,
              grade_id: gradeId ?? undefined,
              nationality: nationality ?? undefined,
              filter: filter === 'all' ? undefined : filter,
              page,
              page_size: pageSize,
            },
          },
        }),
      ),
    [q, gradeId, nationality, filter, page],
  );
  const reset = <T,>(set: (v: T) => void) => (v: T) => {
    set(v);
    setPage(1);
  };

  return (
    <>
      <PageHeader
        title={t('staff.students.title')}
        subtitle={students.data && t('staff.students.total', { count: String(students.data.counts.enrolled) })}
        actions={
          can(me, 'sis.students', 'sis.student.write') && (
            <>
              {moves.data && moves.data.schools.length + moves.data.incoming.length + moves.data.outgoing.length > 0 && (
                <Button component={Link} to="/student-moves" variant="subtle">
                  {t('moves.title')}
                </Button>
              )}
              {wholeSchool(me, 'sis.student.write') && (
                <Button component={Link} to="/students/import" variant="default">
                  {t('staff.students.import')}
                </Button>
              )}
              <Button component={Link} to="/students/new">
                {t('staff.students.add')}
              </Button>
            </>
          )
        }
      />
      {waiting > 0 && (
        <Alert color="yellow" variant="light" data-testid="incoming-moves">
          {t('moves.waiting', { count: String(waiting) })}{' '}
          <Anchor component={Link} to="/student-moves" fz="sm" fw={600}>
            {t('moves.review')}
          </Anchor>
        </Alert>
      )}
      <Group gap="sm" wrap="wrap">
        <TextInput
          placeholder={t('staff.students.search')}
          aria-label={t('staff.students.search')}
          value={search}
          onChange={(e) => reset(setSearch)(e.currentTarget.value)}
          style={{ flex: '1 1 280px' }}
        />
        <Select
          placeholder={t('staff.students.allGrades')}
          aria-label={t('staff.students.grade')}
          data={grades}
          value={gradeId}
          onChange={reset(setGradeId)}
          clearable
          w={200}
        />
        <Select
          aria-label={t('staff.students.nationality')}
          placeholder={t('staff.students.nationality')}
          data={[
            { value: 'SA', label: t('staff.students.saudi') },
            { value: 'other', label: t('staff.students.nonSaudi') },
          ]}
          value={nationality}
          onChange={reset(setNationality)}
          clearable
          w={160}
        />
      </Group>
      {students.data && (
        <Chip.Group multiple={false} value={filter} onChange={(v) => reset(setFilter)(v as Filter)}>
          <Group gap="xs">
            <Chip value="all">{t('staff.students.chip.all', { count: String(students.data.counts.enrolled) })}</Chip>
            <Chip value="unplaced" color="yellow">
              {t('staff.students.chip.unplaced', { count: String(students.data.counts.unplaced) })}
            </Chip>
            <Chip value="no_financial_guardian" color="red">
              {t('staff.students.chip.noFinancial', { count: String(students.data.counts.no_financial_guardian) })}
            </Chip>
          </Group>
        </Chip.Group>
      )}
      <Card>
        <LoadState loaded={students}>
          {(data) =>
            data.items.length === 0 ? (
              <Text p="lg" c="dimmed">
                {t('staff.students.empty')}
              </Text>
            ) : (
              <>
                <Table.ScrollContainer minWidth={760}>
                  <Table verticalSpacing="sm" horizontalSpacing="md" highlightOnHover>
                    <Table.Thead bg={tokens.color.surfaceMuted}>
                      <Table.Tr>
                        <Table.Th>{t('staff.students.number')}</Table.Th>
                        <Table.Th>{t('staff.students.name')}</Table.Th>
                        <Table.Th>{t('staff.students.id')}</Table.Th>
                        <Table.Th>{t('staff.students.grade')}</Table.Th>
                        <Table.Th>{t('staff.students.section')}</Table.Th>
                        <Table.Th>{t('staff.students.financial')}</Table.Th>
                        <Table.Th>{t('staff.students.status')}</Table.Th>
                      </Table.Tr>
                    </Table.Thead>
                    <Table.Tbody>
                      {data.items.map((s) => (
                        <Table.Tr key={s.id} onClick={() => navigate(`/students/${s.id}`)} style={{ cursor: 'pointer' }}>
                          <Table.Td>
                            <Ltr>{s.student_number}</Ltr>
                          </Table.Td>
                          <Table.Td>
                            <Text component={Link} to={`/students/${s.id}`} fw={600} c="inherit" onClick={(e) => e.stopPropagation()}>
                              {localized(s.legal_name, locale)}
                            </Text>
                          </Table.Td>
                          <Table.Td>
                            <Ltr>{s.id_masked}</Ltr>
                          </Table.Td>
                          <Table.Td>{s.grade ? localized(s.grade.name, locale) : '—'}</Table.Td>
                          <Table.Td>
                            {s.section_code ?? (
                              <Text span c={tokens.color.warning} fz="sm">
                                {t('staff.students.unplaced')}
                              </Text>
                            )}
                          </Table.Td>
                          <Table.Td>
                            {s.financial_guardian ? (
                              localized(s.financial_guardian.name, locale)
                            ) : (
                              <Text span c={tokens.color.danger} fz="sm">
                                —
                              </Text>
                            )}
                          </Table.Td>
                          <Table.Td>
                            <StatusBadge status={s.status} />
                          </Table.Td>
                        </Table.Tr>
                      ))}
                    </Table.Tbody>
                  </Table>
                </Table.ScrollContainer>
                {data.total > pageSize && (
                  <Group justify="space-between" px="lg" py="sm" style={{ borderTop: `1px solid ${tokens.color.divider}` }}>
                    <Text fz="sm" c="dimmed">
                      {t('pager.of', { page: String(data.page), pages: String(Math.ceil(data.total / pageSize)) })}
                    </Text>
                    <Pagination total={Math.ceil(data.total / pageSize)} value={page} onChange={setPage} size="sm" />
                  </Group>
                )}
              </>
            )
          }
        </LoadState>
      </Card>
    </>
  );
}
