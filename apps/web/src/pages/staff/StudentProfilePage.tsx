import { Alert, Anchor, Badge, Button, Group, Modal, Select, SimpleGrid, Stack, Table, Tabs, Text, TextInput, Timeline } from '@mantine/core';
import { useDisclosure } from '@mantine/hooks';
import { useState, type ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useParams } from 'react-router';
import { staffApi, unwrap, type SisModel } from '../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { tokens } from '../../theme/tokens';
import { emptyGuardian, GuardianFields, guardianBody, idError, type GuardianDraft } from './AddStudentPage';
import { can, useMe } from './StaffShell';
import { AttendanceSummary, StudentAttendanceTab, useStudentAttendance } from './StudentAttendanceTab';
import { useMoves } from './moves/shared';
import { canSendMessages } from './messages/shared';
import { PortalAccountCard } from './StudentPortalCards';
import { canSeeDocuments } from './documents/shared';
import { StudentAdmissionCard } from './admissions/StudentAdmissionCard';
import { StudentDocumentsTab } from './documents/StudentDocumentsTab';
import { StudentFeesTab } from './StudentFeesTab';
import { StudentResultsTab } from './StudentResultsTab';
import { canManageData } from './privacy/shared';
import { canSeeAll } from './results/shared';
import { Card, CardTitle, formatDate, isolate, Ltr, StatusBadge } from './ui';

type Profile = SisModel<'StudentProfile'>;

function Field({ label, children }: { label: string; children: ReactNode }) {
  return (
    <div>
      <Text fz="sm" c="dimmed">
        {label}
      </Text>
      <Text fw={500} mt={2}>
        {children || '—'}
      </Text>
    </div>
  );
}

/** نقل إلى شعبة أخرى في صف الطالب نفسه، لجنسه، فيها مكان. */
function MoveSection({ profile, onDone }: { profile: Profile; onDone: (p: Profile) => void }) {
  const { t } = useTranslation();
  const [opened, { open, close }] = useDisclosure();
  const [sectionId, setSectionId] = useState<string | null>(null);
  const [error, setError] = useState<unknown>();
  const structure = useLoad(() => (opened ? unwrap(staffApi.sis.GET('/academic/structure', {})) : Promise.resolve(undefined)), [opened]);
  const grade = (structure.data?.stages ?? []).flatMap((s) => s.grades).find((g) => g.id === profile.enrollment?.grade.id);
  const wanted = profile.gender === 'male' ? 'boys' : 'girls';
  const options = (grade?.sections ?? [])
    .filter((s) => s.id !== profile.enrollment?.section_id && (!s.gender || s.gender === 'mixed' || s.gender === wanted))
    .map((s) => ({ value: s.id, label: `${s.code} · ${t('academic.enrolled', { enrolled: String(s.enrolled), capacity: String(s.capacity ?? '∞') })}`, disabled: s.capacity != null && s.enrolled >= s.capacity }));
  const save = async () => {
    try {
      onDone(await unwrap(staffApi.sis.POST('/students/{studentId}/placement', { params: { path: { studentId: profile.id } }, body: { section_id: sectionId } })));
      close();
    } catch (e) {
      setError(e);
    }
  };
  return (
    <>
      <Button variant="light" size="xs" onClick={open}>
        {t('student.profile.moveSection')}
      </Button>
      <Modal opened={opened} onClose={close} title={t('student.profile.moveSection')}>
        <Stack>
          <Select label={t('staff.students.section')} data={options} value={sectionId} onChange={setSectionId} />
          <ErrorAlert error={error} />
          <Button onClick={save} disabled={!sectionId}>
            {t('action.save')}
          </Button>
        </Stack>
      </Modal>
    </>
  );
}

function EditStudent({ profile, onDone }: { profile: Profile; onDone: (p: Profile) => void }) {
  const { t } = useTranslation();
  const [opened, { open, close }] = useDisclosure();
  const [draft, setDraft] = useState({ nameAr: '', nameEn: '', address: '', idNumber: '' });
  const [error, setError] = useState<unknown>();
  const start = () => {
    setDraft({ nameAr: profile.legal_name.ar ?? '', nameEn: profile.legal_name.en ?? '', address: profile.address ?? '', idNumber: profile.id_number });
    setError(undefined);
    open();
  };
  const save = async () => {
    try {
      onDone(
        await unwrap(
          staffApi.sis.PUT('/students/{studentId}', {
            params: { path: { studentId: profile.id } },
            body: {
              version: profile.version,
              legal_name: { ar: draft.nameAr.trim(), en: draft.nameEn.trim() || null },
              birth_date: profile.birth_date,
              gender: profile.gender,
              nationality: profile.nationality,
              id_type: profile.id_type,
              id_number: draft.idNumber.trim(),
              address: draft.address.trim() || null,
            },
          }),
        ),
      );
      close();
    } catch (e) {
      setError(e);
    }
  };
  const idBad = idError(profile.nationality, profile.id_type, draft.idNumber.trim()) !== null;
  return (
    <>
      <Button variant="default" onClick={start}>
        {t('student.profile.edit')}
      </Button>
      <Modal opened={opened} onClose={close} title={t('student.profile.edit')} size="lg">
        <Stack>
          <TextInput label={t('student.field.nameAr')} value={draft.nameAr} onChange={(e) => setDraft({ ...draft, nameAr: e.currentTarget.value })} />
          <TextInput label={t('student.field.nameEn')} dir="ltr" value={draft.nameEn} onChange={(e) => setDraft({ ...draft, nameEn: e.currentTarget.value })} />
          <TextInput label={t('student.field.idNumber')} dir="ltr" value={draft.idNumber} error={idBad ? t('error.validation') : undefined} onChange={(e) => setDraft({ ...draft, idNumber: e.currentTarget.value })} />
          <TextInput label={t('student.field.address')} value={draft.address} onChange={(e) => setDraft({ ...draft, address: e.currentTarget.value })} />
          <ErrorAlert error={error} />
          <Button onClick={save} disabled={!draft.nameAr.trim() || idBad}>
            {t('action.save')}
          </Button>
        </Stack>
      </Modal>
    </>
  );
}

function AddGuardian({ studentId, onDone }: { studentId: string; onDone: (p: Profile) => void }) {
  const { t } = useTranslation();
  const [opened, { open, close }] = useDisclosure();
  const [draft, setDraft] = useState<GuardianDraft>(emptyGuardian(false));
  const [error, setError] = useState<unknown>();
  const save = async () => {
    try {
      onDone(await unwrap(staffApi.sis.POST('/students/{studentId}/guardians', { params: { path: { studentId } }, body: guardianBody(draft) })));
      setDraft(emptyGuardian(false));
      close();
    } catch (e) {
      setError(e);
    }
  };
  return (
    <>
      <Button variant="light" size="xs" onClick={open}>
        {t('student.new.addGuardian')}
      </Button>
      <Modal opened={opened} onClose={close} title={t('student.new.addGuardian')} size="xl">
        <Stack>
          <GuardianFields value={draft} onChange={setDraft} errors={{}} />
          <ErrorAlert error={error} />
          <Button onClick={save}>{t('action.save')}</Button>
        </Stack>
      </Modal>
    </>
  );
}

export function StudentProfilePage() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const me = useMe();
  const { studentId = '' } = useParams();
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/students/{studentId}', { params: { path: { studentId } } })), [studentId]);
  const [current, setCurrent] = useState<Profile>();
  const [error, setError] = useState<unknown>();
  const writer = can(me, 'sis.students', 'sis.student.write');
  const seesAttendance = can(me, 'sis.attendance', 'sis.attendance.read');
  const attendance = useStudentAttendance(studentId, seesAttendance);

  const moves = useMoves();
  const moving = moves.data?.outgoing.find((m) => m.student_id === studentId && m.status === 'waiting');

  const corrections = useLoad(() => unwrap(staffApi.sis.GET('/students/{studentId}/corrections', { params: { path: { studentId } } })), [studentId]);

  const unlink = async (linkId: string) => {
    try {
      setCurrent(await unwrap(staffApi.sis.DELETE('/students/{studentId}/guardians/{linkId}', { params: { path: { studentId, linkId } } })));
    } catch (e) {
      setError(e);
    }
  };

  return (
    <LoadState loaded={loaded}>
      {(fetched) => {
        const p = current?.id === studentId ? current : fetched;
        const e = p.enrollment;
        return (
          <>
            <Group justify="space-between" align="flex-end">
              <div>
                <Anchor component={Link} to="/students" fz="sm">
                  {t('staff.students.title')}
                </Anchor>
                <Group gap="sm" mt={4}>
                  <Text component="h1" fz={tokens.font.size.h1} fw={700} m={0}>
                    {localized(p.legal_name, locale)}
                  </Text>
                  <StatusBadge status={p.status} />
                </Group>
                <Text c="dimmed" mt={4}>
                  <Ltr>{p.student_number}</Ltr>
                  {e && ` · ${localized(e.grade.name, locale)}${e.section_code ? ` · ${e.section_code}` : ''}`}
                </Text>
              </div>
              <Group gap="sm">
                {me.permissions.includes('core.audit.read') && (
                  <Button component={Link} to={`/audit?record=${encodeURIComponent(p.student_number)}`} variant="default">
                    {t('audit.ofStudent')}
                  </Button>
                )}
                {canSendMessages(me) && p.status === 'enrolled' && (
                  <Button component={Link} to={`/messages/new?student=${p.id}`} variant="default">
                    {t('student.message')}
                  </Button>
                )}
                {writer && (
                <>
                  <EditStudent profile={p} onDone={setCurrent} />
                  {p.status === 'enrolled' && (
                    <>
                      {!!moves.data?.schools.length && !moving && (
                        <Button component={Link} to={`/students/${p.id}/move`} variant="default">
                          {t('moves.toGroup')}
                        </Button>
                      )}
                      <Button component={Link} to={`/students/${p.id}/leave?kind=transfer`} variant="default">
                        {t('student.leave.transfer')}
                      </Button>
                      <Button component={Link} to={`/students/${p.id}/leave?kind=withdraw`} variant="default" c="red">
                        {t('student.leave.withdraw')}
                      </Button>
                    </>
                  )}
                </>
                )}
              </Group>
            </Group>
            <ErrorAlert error={error} />
            {moving && (
              <Alert color="yellow" variant="light" data-testid="moving">
                {t('moves.isWaiting', { school: localized(moving.to.name, locale), date: formatDate(moving.requested_at, locale) })}{' '}
                <Anchor component={Link} to="/student-moves" fz="sm" fw={600}>
                  {t('moves.title')}
                </Anchor>
              </Alert>
            )}
            {!!corrections.data?.length && (
              <Alert color="yellow" variant="light" data-testid="corrections">
                {t('data.pending', { fields: corrections.data.map((c) => t(`data.field.${c.field}`)).join(t('list.separator')) })}{' '}
                {canManageData(me) && (
                  <Anchor component={Link} to={`/data-requests/${corrections.data[0]!.id}`} fz="sm" fw={600}>
                    {t('data.openRequest')}
                  </Anchor>
                )}
              </Alert>
            )}

            <Tabs defaultValue={new URLSearchParams(location.search).get('tab') ?? 'overview'} keepMounted={false}>
              <Tabs.List mb="md">
                <Tabs.Tab value="overview">{t('student.profile.overview')}</Tabs.Tab>
                <Tabs.Tab value="guardians">
                  {t('student.profile.guardians')} ({p.guardians.length})
                </Tabs.Tab>
                <Tabs.Tab value="siblings">
                  {t('student.profile.siblings')} ({Math.max(p.siblings.length - 1, 0)})
                </Tabs.Tab>
                {seesAttendance && <Tabs.Tab value="attendance">{t('student.profile.attendance')}</Tabs.Tab>}
                {canSeeAll(me) && <Tabs.Tab value="results">{t('student.results')}</Tabs.Tab>}
                {canSeeDocuments(me) && <Tabs.Tab value="documents">{t('student.documents')}</Tabs.Tab>}
                {can(me, 'sis.fees', 'sis.fees.read') && <Tabs.Tab value="fees">{t('student.profile.fees')}</Tabs.Tab>}
                <Tabs.Tab value="history">{t('student.profile.history')}</Tabs.Tab>
              </Tabs.List>

              <Tabs.Panel value="overview">
                <Stack gap="lg">
                  <Card>
                    <CardTitle>{t('student.new.basics')}</CardTitle>
                    <SimpleGrid cols={{ base: 1, sm: 3 }} p="lg" spacing="lg">
                      <Field label={t('student.field.nameEn')}>{p.legal_name.en}</Field>
                      <Field label={t('student.field.birthDate')}>{formatDate(p.birth_date, locale)}</Field>
                      <Field label={t('student.field.gender')}>{t(`gender.${p.gender}`)}</Field>
                      <Field label={t('student.field.nationality')}>{p.nationality}</Field>
                      <Field label={t(`idType.${p.id_type}`)}>
                        <Ltr>{p.id_number}</Ltr>
                      </Field>
                      <Field label={t('student.field.address')}>{p.address}</Field>
                    </SimpleGrid>
                  </Card>
                  {e && (
                    <Card>
                      <CardTitle actions={writer && !e.ended_on && <MoveSection profile={p} onDone={setCurrent} />}>{t('student.profile.year', { year: isolate(e.year_code) })}</CardTitle>
                      <SimpleGrid cols={{ base: 1, sm: 3 }} p="lg" spacing="lg">
                        <Field label={t('staff.students.grade')}>{localized(e.grade.name, locale)}</Field>
                        <Field label={t('staff.students.section')}>{e.section_code ?? t('staff.students.unplaced')}</Field>
                        <Field label={t('academic.startsOn')}>{formatDate(e.enrolled_on, locale)}</Field>
                        {e.ended_on && <Field label={t('student.leave.endedOn')}>{formatDate(e.ended_on, locale)}</Field>}
                      </SimpleGrid>
                    </Card>
                  )}
                  {can(me, 'sis.student_portal', 'sis.student.read') && <PortalAccountCard studentId={p.id} editable={writer} />}
                  {attendance.data && <AttendanceSummary data={attendance.data} />}
                </Stack>
              </Tabs.Panel>

              <Tabs.Panel value="guardians">
                <Card>
                  <CardTitle actions={writer && <AddGuardian studentId={p.id} onDone={setCurrent} />}>{t('student.profile.guardians')}</CardTitle>
                  <Table.ScrollContainer minWidth={600}>
                    <Table verticalSpacing="sm" horizontalSpacing="md">
                      <Table.Tbody>
                        {p.guardians.map((g) => (
                          <Table.Tr key={g.link_id}>
                            <Table.Td>
                              <Text fw={600}>{localized(g.name, locale)}</Text>
                              <Text fz="sm" c="dimmed">
                                {t(`relationship.${g.relationship}`)} · {t('student.profile.since', { date: formatDate(g.valid_from, locale) })}
                              </Text>
                            </Table.Td>
                            <Table.Td>
                              <Group gap={6}>
                                {g.is_financially_responsible && <Badge variant="light">{t('student.flag.financial')}</Badge>}
                                {g.is_authorized_pickup && (
                                  <Badge variant="light" color="gray">
                                    {t('student.flag.pickup')}
                                  </Badge>
                                )}
                                {g.is_primary_contact && (
                                  <Badge variant="light" color="teal">
                                    {t('student.flag.primary')}
                                  </Badge>
                                )}
                              </Group>
                            </Table.Td>
                            <Table.Td style={{ textAlign: 'end' }}>
                              {writer && (
                                <Button variant="subtle" color="red" size="xs" onClick={() => unlink(g.link_id)}>
                                  {t('student.profile.unlink')}
                                </Button>
                              )}
                            </Table.Td>
                          </Table.Tr>
                        ))}
                      </Table.Tbody>
                    </Table>
                  </Table.ScrollContainer>
                </Card>
              </Tabs.Panel>

              <Tabs.Panel value="siblings">
                <Card>
                  {p.rank_across_group && (
                    <Text px="lg" pt="md" fz="sm" c="dimmed">
                      {t('student.profile.groupRank', { rank: String(p.siblings.find((s) => s.student_id === p.id)?.rank ?? 1) })}
                    </Text>
                  )}
                  {p.siblings.length <= 1 ? (
                    <Text p="lg" c="dimmed">
                      {t('student.profile.noSiblings')}
                    </Text>
                  ) : (
                    <Table verticalSpacing="sm" horizontalSpacing="md">
                      <Table.Tbody>
                        {p.siblings.map((s) => (
                          <Table.Tr key={s.student_id} bg={s.student_id === p.id ? tokens.color.primarySoft : undefined}>
                            <Table.Td>
                              {s.student_id === p.id ? (
                                <Text fw={600}>{localized(s.legal_name, locale)}</Text>
                              ) : (
                                <Anchor component={Link} to={`/students/${s.student_id}`} fw={600}>
                                  {localized(s.legal_name, locale)}
                                </Anchor>
                              )}
                            </Table.Td>
                            <Table.Td>{s.grade ? localized(s.grade.name, locale) : '—'}</Table.Td>
                            <Table.Td>{t('student.profile.siblingRank', { rank: String(s.rank) })}</Table.Td>
                          </Table.Tr>
                        ))}
                      </Table.Tbody>
                    </Table>
                  )}
                </Card>
              </Tabs.Panel>

              <Tabs.Panel value="attendance">
                <StudentAttendanceTab studentId={p.id} />
              </Tabs.Panel>

              <Tabs.Panel value="results">
                <StudentResultsTab studentId={p.id} secondary={(e?.grade.order ?? 0) >= 10} />
              </Tabs.Panel>

              <Tabs.Panel value="documents">
                <Stack gap="lg">
                  <StudentDocumentsTab student={{ id: p.id, name: p.legal_name }} />
                  <StudentAdmissionCard studentId={p.id} />
                </Stack>
              </Tabs.Panel>

              <Tabs.Panel value="fees">
                <StudentFeesTab studentId={p.id} />
              </Tabs.Panel>

              <Tabs.Panel value="history">
                <Card p="lg">
                  <Timeline bulletSize={14} lineWidth={2}>
                    {p.history.map((h, i) => (
                      <Timeline.Item key={i} title={t(h.from_status ? `history.to.${h.to_status}` : `history.${h.reason_code}`)}>
                        <Text fz="sm" c="dimmed">
                          {formatDate(h.effective_date, locale)}
                          {h.from_status && h.reason_code && ` · ${t(`leaveReason.${h.reason_code}`, { defaultValue: h.reason_code })}`}
                        </Text>
                        {h.note && <Text fz="sm">{h.note}</Text>}
                      </Timeline.Item>
                    ))}
                  </Timeline>
                </Card>
              </Tabs.Panel>
            </Tabs>
          </>
        );
      }}
    </LoadState>
  );
}
