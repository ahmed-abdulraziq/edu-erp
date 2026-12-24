import { Badge, Button, Group, NativeSelect, Stack, Text } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { staffApi, unwrap, type SisModel } from '../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { Card, CardTitle, formatDate, Ltr } from './ui';

/** من أي صف تبدأ بوابة الطالب. بلا صف: مغلقة للجميع. */
export function PortalSettingsCard({ grades, editable }: { grades: SisModel<'GradeNode'>[]; editable: boolean }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/student-portal/settings')), []);
  const [saved, setSaved] = useState<SisModel<'PortalSettings'>>();
  const [error, setError] = useState<unknown>();
  const save = async (grade: string) => {
    setError(undefined);
    try {
      setSaved(await unwrap(staffApi.sis.PUT('/student-portal/settings', { body: { from_grade_id: grade || null } })));
    } catch (e) {
      setError(e);
    }
  };
  return (
    <LoadState loaded={loaded}>
      {(first) => {
        const s = saved ?? first;
        return (
          <Card role="region" aria-label={t('portal.title')}>
            <CardTitle>{t('portal.title')}</CardTitle>
            <Group p="lg" justify="space-between" align="flex-end">
              <div style={{ flex: 1, minWidth: 260 }}>
                <Text fz="sm" c="dimmed">
                  {t('portal.settingsNote')}
                </Text>
                {s.from_grade_id && (
                  <Text mt={6} data-testid="portal-counts">
                    {t('portal.counts', { active: String(s.active), eligible: String(s.eligible) })}
                  </Text>
                )}
              </div>
              <NativeSelect label={t('portal.from')} value={s.from_grade_id ?? ''} disabled={!editable} onChange={(e) => void save(e.currentTarget.value)}
                data={[{ value: '', label: t('portal.closed') }, ...grades.map((g) => ({ value: g.id, label: localized(g.name, locale) }))]} />
            </Group>
            <ErrorAlert error={error} />
          </Card>
        );
      }}
    </LoadState>
  );
}

const color: Record<string, string> = { active: 'teal', stopped: 'red', none: 'gray' };

/** حساب الطالب في البوابة: ينشئه ولي الأمر بموافقته من التطبيق، والمدرسة توقفه أو ترفع إيقافها. */
export function PortalAccountCard({ studentId, editable }: { studentId: string; editable: boolean }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const path = { params: { path: { studentId } } };
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/students/{studentId}/portal', path)), [studentId]);
  const [saved, setSaved] = useState<{ student: string; account: SisModel<'PortalAccount'> }>();
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const run = async (call: Promise<SisModel<'PortalAccount'>>) => {
    setBusy(true);
    setError(undefined);
    try {
      setSaved({ student: studentId, account: await call });
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  return (
    <LoadState loaded={loaded}>
      {(first) => {
        const a = saved?.student === studentId ? saved.account : first;
        if (!a.open && a.status === 'none') return null; // لم تصل البوابة إلى صفه
        return (
          <Card role="region" aria-label={t('portal.account')}>
            <CardTitle
              actions={
                <Badge variant="light" radius="sm" color={color[a.status]}>
                  {t(`portal.status.${a.status}`)}
                </Badge>
              }
            >
              {t('portal.account')}
            </CardTitle>
            <Stack p="lg" gap="xs">
              {a.status === 'none' ? (
                <Text c="dimmed">{t('portal.noAccount')}</Text>
              ) : (
                <>
                  <Text>
                    {t('portal.username')}: <Ltr>{a.username}</Ltr>
                  </Text>
                  <Text fz="sm" c="dimmed">
                    {t('portal.consent', { name: localized(a.consented_by, locale), date: formatDate(a.consented_at, locale) })}
                  </Text>
                  {a.status === 'stopped' && <Text fz="sm">{t(a.stopped_by_school ? 'portal.stoppedBySchool' : 'portal.stoppedByGuardian', { date: formatDate(a.stopped_at, locale) })}</Text>}
                </>
              )}
              <ErrorAlert error={error} />
              {editable && a.status !== 'none' && (
                <Group>
                  {a.status === 'active' || !a.stopped_by_school ? (
                    <Button variant="default" size="xs" loading={busy} onClick={() => void run(unwrap(staffApi.sis.POST('/students/{studentId}/portal/stop', path)))}>
                      {t(a.status === 'active' ? 'portal.stop' : 'portal.block')}
                    </Button>
                  ) : (
                    <Button variant="default" size="xs" loading={busy} onClick={() => void run(unwrap(staffApi.sis.POST('/students/{studentId}/portal/allow', path)))}>
                      {t('portal.allow')}
                    </Button>
                  )}
                </Group>
              )}
            </Stack>
          </Card>
        );
      }}
    </LoadState>
  );
}
