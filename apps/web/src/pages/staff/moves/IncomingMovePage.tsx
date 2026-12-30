import { Alert, Anchor, Button, Group, Modal, Select, SimpleGrid, Stack, Stepper, Text, Textarea, TextInput } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useNavigate, useParams } from 'react-router';
import { staffApi, unwrap, type SisModel } from '../../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { schoolToday } from '../attendance';
import { CampusSelect } from '../campuses';
import { Card, CardTitle, formatDate, isolate, Ltr, PageHeader } from '../ui';
import { Moves } from './Moves';
import { MoveStatus } from './shared';

type Detail = SisModel<'IncomingMoveDetail'>;

/** طلب نقل وصلنا من مدرسة في المجموعة: نقبله بصف وشعبة وأول يوم، أو نعتذر. */
export function IncomingMovePage() {
  const { moveId = '' } = useParams();
  const loaded = useLoad(async () => {
    const [detail, structure] = await Promise.all([unwrap(staffApi.sis.GET('/student-moves/{moveId}', { params: { path: { moveId } } })), unwrap(staffApi.sis.GET('/academic/structure', {}))]);
    return { detail, structure };
  }, [moveId]);
  return <LoadState loaded={loaded}>{(data) => <Review {...data} />}</LoadState>;
}

function Review({ detail: { move, student }, structure }: { detail: Detail; structure: SisModel<'AcademicStructure'> }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const navigate = useNavigate();
  const grades = structure.stages.flatMap((s) => s.grades);
  const [gradeId, setGradeId] = useState<string | null>(grades.find((g) => g.code === move.grade_code)?.id ?? null);
  const [sectionId, setSectionId] = useState<string | null>(null);
  const [campusId, setCampusId] = useState<string | null>(null);
  const [day, setDay] = useState(schoolToday);
  const [declining, setDeclining] = useState(false);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const name = localized(move.student, locale);
  const from = localized(move.from.name, locale);
  const wanted = student?.gender === 'male' ? 'boys' : 'girls';
  const sections = (grades.find((g) => g.id === gradeId)?.sections ?? []).filter((s) => !s.gender || s.gender === 'mixed' || s.gender === wanted);
  const accept = async () => {
    setBusy(true);
    setError(undefined);
    try {
      const { student_id } = await unwrap(
        staffApi.sis.POST('/student-moves/{moveId}/accept', {
          params: { path: { moveId: move.id } },
          body: { version: move.version, grade_id: gradeId, section_id: sectionId, first_day: day, campus_id: sectionId ? null : campusId },
        }),
      );
      navigate(`/students/${student_id}`);
    } catch (e) {
      setError(e);
      setBusy(false);
    }
  };
  return (
    <>
      <div>
        <Anchor component={Link} to="/student-moves" fz="sm">
          {t('moves.title')}
        </Anchor>
        <PageHeader title={t('moves.incomingTitle')} subtitle={t('moves.arrived', { school: from, date: formatDate(move.requested_at, locale) })} actions={<MoveStatus status={move.status} />} />
      </div>
      <SimpleGrid cols={{ base: 1, md: 2 }} spacing="lg" style={{ alignItems: 'start' }}>
        <Card>
          <CardTitle>{name}</CardTitle>
          <Stack p="lg">
            <Text fz="sm" c="dimmed">
              {move.grade && `${t('moves.now', { grade: localized(move.grade, locale), school: from })} `}
              {t('moves.askedBy', { name: localized(move.guardian, locale) })}
              {move.note && ` «${move.note}»`}
            </Text>
            {student && (
              <SimpleGrid cols={2} spacing="sm">
                <Fact label={t('student.field.birthDate')}>{formatDate(student.birth_date, locale)}</Fact>
                <Fact label={t('student.field.nationality')}>{student.nationality}</Fact>
                <Fact label={t(`idType.${student.id_type}`)}>
                  <Ltr>{student.id_number}</Ltr>
                </Fact>
                <Fact label={t('student.profile.guardians')}>{student.guardians.map((g) => `${localized(g.name, locale)} (${t(`relationship.${g.relationship}`)})`).join(t('list.separator'))}</Fact>
              </SimpleGrid>
            )}
            <Stepper active={move.status === 'waiting' ? 1 : 3} size="xs" iconSize={26}>
              <Stepper.Step label={t('moves.step.asked')} />
              <Stepper.Step label={t('moves.step.accept')} />
              <Stepper.Step label={t('moves.step.moves')} />
            </Stepper>
            {!structure.year && <Alert color="yellow">{t('error.no_open_year')}</Alert>}
            {student && structure.year && (
              <>
                <SimpleGrid cols={{ base: 1, sm: 2 }}>
                  <Select
                    label={t('moves.grade')}
                    data={grades.map((g) => ({ value: g.id, label: localized(g.name, locale) }))}
                    value={gradeId}
                    onChange={(v) => {
                      setGradeId(v);
                      setSectionId(null);
                    }}
                    allowDeselect={false}
                  />
                  <Select
                    label={t('staff.students.section')}
                    placeholder={t('student.new.noSection')}
                    clearable
                    data={sections.map((s) => ({
                      value: s.id,
                      label: `${isolate(s.code)} · ${t('academic.enrolled', { enrolled: String(s.enrolled), capacity: String(s.capacity ?? '∞') })}`,
                      disabled: s.capacity != null && s.enrolled >= s.capacity,
                    }))}
                    value={sectionId}
                    onChange={setSectionId}
                  />
                  <TextInput type="date" dir="ltr" label={t('moves.firstDay')} min={schoolToday()} max={structure.year.ends_on} value={day} onChange={(e) => setDay(e.currentTarget.value)} />
                  {!sectionId && <CampusSelect value={campusId} onChange={setCampusId} />}
                </SimpleGrid>
                <ErrorAlert error={error} />
                <Group>
                  <Button loading={busy} disabled={!gradeId || !day} onClick={accept}>
                    {t('moves.accept')}
                  </Button>
                  <Button variant="default" onClick={() => setDeclining(true)}>
                    {t('moves.decline')}
                  </Button>
                </Group>
              </>
            )}
            {move.new_student_id && (
              <Anchor component={Link} to={`/students/${move.new_student_id}`}>
                {t('moves.file')}
              </Anchor>
            )}
          </Stack>
        </Card>
        <Moves />
      </SimpleGrid>
      {declining && <Decline move={move} onClose={() => setDeclining(false)} />}
    </>
  );
}

function Fact({ label, children }: { label: string; children: React.ReactNode }) {
  return (
    <div>
      <Text fz="xs" c="dimmed">
        {label}
      </Text>
      <Text fz="sm" fw={600}>
        {children}
      </Text>
    </div>
  );
}

function Decline({ move, onClose }: { move: SisModel<'IncomingMove'>; onClose: () => void }) {
  const { t } = useTranslation();
  const navigate = useNavigate();
  const [reason, setReason] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const send = async () => {
    setBusy(true);
    setError(undefined);
    try {
      await unwrap(staffApi.sis.POST('/student-moves/{moveId}/decline', { params: { path: { moveId: move.id } }, body: { version: move.version, reason: reason.trim() } }));
      navigate('/student-moves');
    } catch (e) {
      setError(e);
      setBusy(false);
    }
  };
  return (
    <Modal opened onClose={onClose} title={t('moves.decline')}>
      <Stack>
        <Textarea label={t('moves.declineReason')} description={t('moves.declineHint')} maxLength={300} value={reason} onChange={(e) => setReason(e.currentTarget.value)} autosize minRows={2} />
        <ErrorAlert error={error} />
        <Button loading={busy} disabled={reason.trim().length < 3} onClick={send}>
          {t('moves.declineSend')}
        </Button>
      </Stack>
    </Modal>
  );
}
