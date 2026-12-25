import { Box, Button, Center, Group, Progress, Stack, Text } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';
import { ApiError, staffApi, unwrap, type SisModel } from '../../api/client';
import { ErrorAlert, useLoad, type Loaded } from '../../components/common';
import { tokens } from '../../theme/tokens';
import { money } from './money';
import { useMe } from './StaffShell';
import { Card, CardTitle, isolate } from './ui';

export type Guide = SisModel<'StartGuide'>;

const links: Record<string, string> = {
  structure: '/academic',
  students: '/students/import',
  fees: '/fees',
  einvoice: '/fees?tab=einvoice',
  gateway: '/fees?tab=gateway',
  invoice: '/invoices',
  payment: '/invoices',
  staff: '/staff',
};

export const leadsSetup = (permissions: string[]) => permissions.includes('sis.academic.manage');

/** للمدير وحده. مدرسة سبقت التجربة لا دليل لها. */
export function useGuide(): Loaded<Guide | null> {
  const lead = leadsSetup(useMe().permissions);
  return useLoad(async () => {
    if (!lead) return null;
    try {
      return await unwrap(staffApi.sis.GET('/start-guide'));
    } catch (e) {
      if (e instanceof ApiError && (e.status === 404 || e.status === 403)) return null;
      throw e;
    }
  }, [lead]);
}

export const isOpen = (guide: Guide | null | undefined): guide is Guide => !!guide && !guide.is_closed && (guide.trial || guide.steps.some((s) => !s.done));

/** قائمة تعرف ما اكتمل: في التجربة سبع خطوات، وبعد الاشتراك ما يسبق أول فاتورة حقيقية. */
export function StartGuideCard({ guide, onClosed }: { guide: Guide; onClosed: () => void }) {
  const { t } = useTranslation();
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const done = guide.steps.filter((s) => s.done).length;
  const all = done === guide.steps.length;
  const prefix = guide.trial ? 'guide' : 'guide.real';
  const close = async () => {
    setBusy(true);
    try {
      await unwrap(staffApi.sis.POST('/start-guide/close'));
      onClosed();
    } catch (e) {
      setError(e);
      setBusy(false);
    }
  };
  return (
    <Card data-testid="start-guide" role="region" aria-label={t(guide.trial ? 'guide.title' : 'guide.real')}>
      <CardTitle
        actions={
          !guide.trial && (
            <Button variant="subtle" color="gray" size="compact-sm" loading={busy} onClick={close}>
              {t('guide.close')}
            </Button>
          )
        }
      >
        {t(!guide.trial ? 'guide.real' : all ? 'guide.allDone' : 'guide.title')}
      </CardTitle>
      <Stack gap="xs" px="lg" pt="md">
        <Text fz="sm" c="dimmed">
          {all && guide.trial ? t('guide.allDoneText') : t(guide.trial ? 'guide.progress' : 'guide.realText', { done: String(done), total: String(guide.steps.length) })}
        </Text>
        <Progress value={(done / guide.steps.length) * 100} color="brand" aria-hidden />
        <ErrorAlert error={error} />
      </Stack>
      <Box component="ol" m={0} px="lg" pb="xs" style={{ listStyle: 'none' }}>
        {guide.steps.map((s, i) => {
          const more = s.code === 'students' && guide.trial && s.done && (s.count ?? 0) < (s.total ?? 0);
          return (
            <Box component="li" key={s.code} py="md" data-testid={`step-${s.code}`} data-done={s.done} style={{ borderTop: i > 0 ? `1px solid ${tokens.color.divider}` : undefined }}>
              <Group gap="md" wrap="nowrap" align="center">
                <Center w={30} h={30} style={{ flexShrink: 0, borderRadius: 15, fontWeight: 700, fontSize: 14, background: s.done ? tokens.color.successSoft : tokens.color.hover, color: s.done ? tokens.color.success : tokens.color.textNav }}>
                  {s.done ? <span aria-label={t('guide.stepDone')}>✓</span> : i + 1}
                </Center>
                <div style={{ flex: 1, minWidth: 0 }}>
                  <Text fw={600}>{t(`${prefix}.${s.code}`)}</Text>
                  <Text fz="sm" c="dimmed" lh={1.7}>
                    {t(`${prefix}.${s.code}.${s.done ? 'done' : 'todo'}`, { count: money(s.count ?? 0), total: money(s.total ?? 0), year: isolate(guide.year ?? '') })}
                  </Text>
                </div>
                {(!s.done || more) && (
                  <Button component={Link} to={links[s.code] ?? '/'} size="sm" variant={!s.done && guide.steps.findIndex((x) => !x.done) === i ? 'filled' : 'default'} style={{ flexShrink: 0 }}>
                    {t(more ? 'guide.students.more' : `${prefix}.${s.code}.go`)}
                  </Button>
                )}
              </Group>
            </Box>
          );
        })}
      </Box>
    </Card>
  );
}
