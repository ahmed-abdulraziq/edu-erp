import { ActionIcon, Alert, Button, Fieldset, Grid, Group, List, NumberInput, Paper, Select, SimpleGrid, Stack, Text, TextInput, ThemeIcon, Title } from '@mantine/core';
import { useForm } from '@mantine/form';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';
import { ApiError, opsApi, unwrap } from '../../api/client';
import { errorText, useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { tokens } from '../../theme/tokens';
import { initialProgress, normalizePhone, provision, type Progress, type SchoolForm, type StepName } from './provision';

const emailPattern = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const shortCodePattern = /^[a-z0-9][a-z0-9-]{2,31}$/;

function StepRow({ label, state }: { label: string; state: Progress['steps'][StepName] }) {
  const color = state === 'done' ? 'teal' : state === 'failed' ? 'red' : state === 'running' ? 'brand' : 'gray';
  const mark = state === 'done' ? '✓' : state === 'failed' ? '!' : state === 'running' ? '…' : '·';
  return (
    <Group gap="sm" data-testid={`step-${state}`}>
      <ThemeIcon size={22} radius="xl" color={color} variant={state === 'pending' ? 'light' : 'filled'} aria-hidden>
        {mark}
      </ThemeIcon>
      <Text fz="sm">{label}</Text>
    </Group>
  );
}

export function CreateSchoolPage() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const plans = useLoad(() => unwrap(opsApi.core.GET('/ops/plans')), []);
  const [progress, setProgress] = useState<Progress>(initialProgress());
  const [busy, setBusy] = useState(false);
  const required = (v: string) => (v.trim() ? null : t('ops.required'));

  const form = useForm<SchoolForm>({
    mode: 'controlled',
    initialValues: {
      nameAr: '', nameEn: '', shortCode: '',
      campuses: [{ code: '', nameAr: '', nameEn: '' }],
      adminNameAr: '', adminNameEn: '', adminEmail: '', adminPhone: '',
      plan: 'sis-complete', students: 300,
    },
    validate: {
      nameAr: (v, all) => (v.trim() || all.nameEn.trim() ? null : t('ops.required')),
      shortCode: (v) => (shortCodePattern.test(v.trim()) ? null : t('ops.create.shortCodeHint')),
      campuses: {
        code: required,
        nameAr: (v, all, path) => {
          const i = Number(path.split('.')[1]);
          return v.trim() || all.campuses[i]?.nameEn.trim() ? null : t('ops.required');
        },
      },
      adminNameAr: (v, all) => (v.trim() || all.adminNameEn.trim() ? null : t('ops.required')),
      adminEmail: (v) => (emailPattern.test(v.trim()) ? null : t('ops.invalidEmail')),
      adminPhone: (v) => (!v.trim() || normalizePhone(v) ? null : t('ops.invalidPhone')),
      plan: required,
      students: (v) => (Number(v) > 0 ? null : t('ops.positive')),
    },
  });

  const started = progress.steps.school !== 'pending';
  const finished = progress.steps.admin === 'done';
  const failed = Object.values(progress.steps).includes('failed');

  const submit = form.onSubmit(async (values) => {
    setBusy(true);
    const result = await provision(values, progress, setProgress);
    setBusy(false);
    const error = result.error;
    if (error instanceof ApiError && error.code === 'short_code_taken') form.setFieldError('shortCode', errorText(error));
  });

  const campusFields = form.getValues().campuses.map((_, i) => (
    <Paper key={form.key(`campuses.${i}`)} p="sm" radius="md" withBorder style={{ borderColor: tokens.color.divider }}>
      <Group justify="space-between" mb="xs">
        <Text fz="sm" fw={600}>
          {t('ops.create.campus', { n: String(i + 1) })}
        </Text>
        {form.getValues().campuses.length > 1 && !started && (
          <ActionIcon variant="subtle" color="gray" onClick={() => form.removeListItem('campuses', i)} aria-label={t('ops.create.removeCampus', { n: String(i + 1) })}>
            ×
          </ActionIcon>
        )}
      </Group>
      <SimpleGrid cols={{ base: 1, sm: 3 }} spacing="sm">
        <TextInput label={t('ops.create.nameAr')} dir="rtl" {...form.getInputProps(`campuses.${i}.nameAr`)} key={form.key(`campuses.${i}.nameAr`)} />
        <TextInput label={t('ops.create.nameEn')} dir="ltr" {...form.getInputProps(`campuses.${i}.nameEn`)} key={form.key(`campuses.${i}.nameEn`)} />
        <TextInput label={t('ops.create.campusCode')} dir="ltr" {...form.getInputProps(`campuses.${i}.code`)} key={form.key(`campuses.${i}.code`)} />
      </SimpleGrid>
    </Paper>
  ));

  return (
    <Grid gap="lg">
      <Grid.Col span={{ base: 12, md: 8 }}>
        <Paper withBorder radius="lg" p="lg" style={{ borderColor: tokens.color.border }}>
          <Title order={1} fz={tokens.font.size.h2}>
            {t('ops.create.title')}
          </Title>
          <Text c="dimmed" fz="sm" mt={4} mb="lg">
            {t('ops.create.subtitle')}
          </Text>
          <form onSubmit={submit} noValidate>
            <Stack gap="lg">
              <Fieldset legend={t('ops.create.step1')} disabled={started} radius="md">
                <SimpleGrid cols={{ base: 1, sm: 2 }} spacing="sm">
                  <TextInput label={t('ops.create.nameAr')} dir="rtl" {...form.getInputProps('nameAr')} key={form.key('nameAr')} />
                  <TextInput label={t('ops.create.nameEn')} dir="ltr" {...form.getInputProps('nameEn')} key={form.key('nameEn')} />
                  <TextInput label={t('ops.create.shortCode')} description={t('ops.create.shortCodeHint')} dir="ltr" {...form.getInputProps('shortCode')} key={form.key('shortCode')} />
                </SimpleGrid>
              </Fieldset>

              <Fieldset legend={t('ops.create.step2')} disabled={started} radius="md">
                <Stack gap="sm">
                  {campusFields}
                  <Button variant="default" onClick={() => form.insertListItem('campuses', { code: '', nameAr: '', nameEn: '' })} style={{ alignSelf: 'flex-start' }}>
                    {t('ops.create.addCampus')}
                  </Button>
                </Stack>
              </Fieldset>

              <Fieldset legend={t('ops.create.step3')} disabled={progress.steps.admin === 'done'} radius="md">
                <SimpleGrid cols={{ base: 1, sm: 2 }} spacing="sm">
                  <TextInput label={`${t('ops.create.adminName')} · ${t('ops.create.nameAr')}`} dir="rtl" {...form.getInputProps('adminNameAr')} key={form.key('adminNameAr')} />
                  <TextInput label={`${t('ops.create.adminName')} · ${t('ops.create.nameEn')}`} dir="ltr" {...form.getInputProps('adminNameEn')} key={form.key('adminNameEn')} />
                  <TextInput label={t('ops.create.adminEmail')} type="email" dir="ltr" {...form.getInputProps('adminEmail')} key={form.key('adminEmail')} />
                  <TextInput label={t('ops.create.adminPhone')} type="tel" dir="ltr" {...form.getInputProps('adminPhone')} key={form.key('adminPhone')} />
                </SimpleGrid>
                <Text fz="sm" c="dimmed" mt="xs">
                  {t('ops.create.adminHint')}
                </Text>
              </Fieldset>

              <Fieldset legend={t('ops.create.step4')} disabled={progress.steps.trial === 'done'} radius="md">
                <SimpleGrid cols={{ base: 1, sm: 3 }} spacing="sm">
                  <Select
                    label={t('ops.create.plan')}
                    data={(plans.data ?? []).map((p) => ({ value: p.code, label: localized(p.name, locale) }))}
                    allowDeselect={false}
                    {...form.getInputProps('plan')}
                    key={form.key('plan')}
                  />
                  <TextInput label={t('ops.create.kind')} value={t('ops.create.kindTrial')} readOnly />
                  <NumberInput label={t('ops.create.students')} min={1} allowDecimal={false} {...form.getInputProps('students')} key={form.key('students')} />
                </SimpleGrid>
                <Text fz="sm" c="dimmed" mt="xs">
                  {t('ops.create.trialHint')}
                </Text>
              </Fieldset>

              {started && (
                <Stack gap="xs" aria-live="polite">
                  <StepRow label={t('ops.progress.school')} state={progress.steps.school} />
                  <StepRow label={t('ops.progress.trial')} state={progress.steps.trial} />
                  <StepRow label={t('ops.progress.admin')} state={progress.steps.admin} />
                </Stack>
              )}
              {failed && progress.error !== undefined && (
                <Alert color="red" variant="light" role="alert" title={progress.tenantId ? t('ops.progress.partial') : undefined}>
                  {errorText(progress.error)}
                </Alert>
              )}
              {finished ? (
                <Alert color="teal" variant="light" role="status" data-testid="create-done">
                  <Stack gap="sm" align="flex-start">
                    <Text>{t('ops.progress.done')}</Text>
                    <Button component={Link} to="/ops" size="sm">
                      {t('nav.schools')}
                    </Button>
                  </Stack>
                </Alert>
              ) : (
                <Group>
                  <Button type="submit" loading={busy}>
                    {progress.tenantId ? t('ops.progress.resume') : t('ops.create.submit')}
                  </Button>
                  <Button component={Link} to="/ops" variant="default">
                    {t('action.cancel')}
                  </Button>
                </Group>
              )}
            </Stack>
          </form>
        </Paper>
      </Grid.Col>
      <Grid.Col span={{ base: 12, md: 4 }}>
        <Paper withBorder radius="lg" p="lg" bg={tokens.color.surfaceMuted} style={{ borderColor: tokens.color.border }}>
          <Title order={2} fz={tokens.font.size.h3} mb="sm">
            {t('ops.create.happens')}
          </Title>
          <List type="ordered" spacing="xs" fz="sm">
            <List.Item>{t('ops.create.happens1')}</List.Item>
            <List.Item>{t('ops.create.happens2')}</List.Item>
            <List.Item>{t('ops.create.happens3')}</List.Item>
            <List.Item>{t('ops.create.happens4')}</List.Item>
          </List>
          <Text fz="xs" c="dimmed" mt="md">
            {t('ops.create.audit')}
          </Text>
        </Paper>
      </Grid.Col>
    </Grid>
  );
}
