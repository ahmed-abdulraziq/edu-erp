import { Anchor, Button, Group, Radio, Select, SimpleGrid, Stack, Text, Textarea } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useNavigate, useParams } from 'react-router';
import { staffApi, unwrap, type SisModel } from '../../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { can, useMe, wholeSchool } from '../StaffShell';
import { Card, CardTitle, PageHeader } from '../ui';
import { Moves } from './Moves';

const policies = ['cancel_unissued', 'prorate_credit'] as const;

/** طلب نقل إلى مدرسة في المجموعة: يبقى الطالب عندنا كما هو حتى تقبله الأخرى. */
export function RequestMovePage() {
  const { studentId = '' } = useParams();
  const loaded = useLoad(async () => {
    const [profile, moves] = await Promise.all([unwrap(staffApi.sis.GET('/students/{studentId}', { params: { path: { studentId } } })), unwrap(staffApi.sis.GET('/student-moves'))]);
    return { profile, schools: moves.schools };
  }, [studentId]);
  return <LoadState loaded={loaded}>{(data) => <Form {...data} />}</LoadState>;
}

function Form({ profile, schools }: { profile: SisModel<'StudentProfile'>; schools: SisModel<'MoveSchool'>[] }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const me = useMe();
  const navigate = useNavigate();
  const decides = can(me, 'sis.fees', 'sis.fees.issue') && wholeSchool(me, 'sis.fees.issue');
  const [school, setSchool] = useState<string | null>(schools.length === 1 ? schools[0]!.id : null);
  const [guardian, setGuardian] = useState<string | null>(profile.guardians.length === 1 ? profile.guardians[0]!.profile_id : null);
  const [policy, setPolicy] = useState('');
  const [note, setNote] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const save = async () => {
    setBusy(true);
    setError(undefined);
    try {
      await unwrap(
        staffApi.sis.POST('/students/{studentId}/move', {
          params: { path: { studentId: profile.id } },
          body: { school_id: school, guardian_profile_id: guardian, fee_policy: policy || null, note: note.trim() || null },
        }),
      );
      navigate('/student-moves?sent=1');
    } catch (e) {
      setError(e);
      setBusy(false);
    }
  };
  return (
    <>
      <div>
        <Anchor component={Link} to={`/students/${profile.id}`} fz="sm">
          {t('leave.back')}
        </Anchor>
        <PageHeader title={t('moves.request')} subtitle={`${localized(profile.legal_name, locale)}${profile.enrollment ? ` · ${localized(profile.enrollment.grade.name, locale)}` : ''}`} />
      </div>
      <SimpleGrid cols={{ base: 1, md: 2 }} spacing="lg" style={{ alignItems: 'start' }}>
        <Card>
          <CardTitle>{t('moves.details')}</CardTitle>
          <Stack p="lg">
            <Select label={t('moves.to')} data={schools.map((s) => ({ value: s.id, label: localized(s.name, locale) }))} value={school} onChange={setSchool} allowDeselect={false} />
            <Select label={t('moves.guardian')} description={t('moves.guardianHint')} data={profile.guardians.map((g) => ({ value: g.profile_id, label: localized(g.name, locale) }))} value={guardian} onChange={setGuardian} allowDeselect={false} />
            {decides && (
              <Radio.Group label={t('leave.policy')} value={policy} onChange={setPolicy}>
                <Stack gap="xs" mt="xs">
                  <Radio value="" label={t('moves.policy.school')} />
                  {policies.map((p) => (
                    <Radio key={p} value={p} label={t(`student.leave.feePolicy.${p}`)} />
                  ))}
                </Stack>
              </Radio.Group>
            )}
            <Textarea label={t('moves.note')} maxLength={300} value={note} onChange={(e) => setNote(e.currentTarget.value)} />
            <Text fz="sm" c="dimmed">
              {t('moves.stays')}
            </Text>
            <ErrorAlert error={error} />
            <Group>
              <Button loading={busy} disabled={!school || !guardian || profile.status !== 'enrolled'} onClick={save}>
                {t('moves.send')}
              </Button>
            </Group>
          </Stack>
        </Card>
        <Moves />
      </SimpleGrid>
    </>
  );
}
