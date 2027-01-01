import { Alert, Anchor, Button, Group, Select, SimpleGrid, Stack, Text } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useParams } from 'react-router';
import { ApiError, staffApi, unwrap, type SisModel } from '../../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../../components/common';
import { openLink } from '../../../components/download';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { tokens } from '../../../theme/tokens';
import { countryName } from '../../public/apply/parts';
import { useCampuses } from '../campuses';
import { useMe } from '../StaffShell';
import { Card, CardTitle, formatDate, isolate, Ltr } from '../ui';
import { Decision } from './Decision';
import { ageAt, ApplicationBadge, canProcess, fetchAdmission, Field, when, type Detail } from './shared';

/** طلب واحد: كل ما كتبه ولي الأمر ورفعه، وما جرى عليه، والقرار. */
export function AdmissionPage() {
  const { id = '' } = useParams();
  const loaded = useLoad(() => fetchAdmission(id), [id]);
  const [changed, setChanged] = useState<Detail>();
  return <LoadState loaded={loaded}>{(fetched) => <Application detail={changed?.id === id && changed.version >= fetched.version ? changed : fetched} onChanged={setChanged} onReload={() => (setChanged(undefined), loaded.reload())} />}</LoadState>;
}

function Application({ detail: a, onChanged, onReload }: { detail: Detail; onChanged: (d: Detail) => void; onReload: () => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const d = a.data;
  const name = localized(d.legal_name, locale);
  const list = t('list.separator');
  const meeting = a.meetings.find((m) => m.status !== 'cancelled');
  const age = d.birth_date ? ageAt(d.birth_date, a.year_starts_on) : null;
  return (
    <>
      <Group justify="space-between" align="flex-end">
        <div>
          <Anchor component={Link} to="/admissions" fz="sm">
            {t('adm.title')}
          </Anchor>
          <Text component="h1" fz={tokens.font.size.h1} fw={700} m={0} mt={4}>
            {name}
          </Text>
          <Text c="dimmed" mt={4}>
            <Ltr>{a.number}</Ltr> · {localized(a.grade, locale)} · {t(`gender.${d.gender}`)} · <Ltr>{a.academic_year}</Ltr>
          </Text>
        </div>
        <ApplicationBadge status={a.status} meeting={meeting ? { kind: meeting.kind, at: meeting.starts_at, status: meeting.status } : null} position={a.waiting_position} confirmed={!!a.confirmed_at} />
      </Group>

      {a.known_guardian && (
        <Alert color="blue" variant="light" title={t('adm.known')} data-testid="known-guardian">
          {a.known_guardian.children.length > 0
            ? t('adm.knownText', { children: a.known_guardian.children.map((c) => [localized(c.name, locale), c.grade && localized(c.grade, locale)].filter(Boolean).join(' · ')).join(list) })
            : t('adm.knownNoChild')}
        </Alert>
      )}
      {a.same_child.map((s) => (
        <Alert key={s.application_id ?? s.student_id} color="yellow" variant="light">
          <Anchor component={Link} to={s.student_id ? `/students/${s.student_id}` : `/admissions/${s.application_id}`} c="yellow.9" fw={600}>
            {t(s.student_id ? 'adm.sameStudent' : 'adm.sameApplication', { number: isolate(s.student_number ?? s.number ?? '') })}
          </Anchor>
          {s.status && ` · ${t(`adm.st.${s.status}`)}`}
        </Alert>
      ))}

      <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(min(100%, 340px), 1fr))', gap: tokens.space.lg, alignItems: 'start' }}>
        <Stack gap="lg" style={{ gridColumn: 'span 1' }}>
          <Card>
            <CardTitle>{t('adm.studentCard')}</CardTitle>
            <SimpleGrid component="dl" cols={{ base: 1, xs: 2 }} p="lg" m={0} spacing="lg">
              <Field label={t('student.field.nameEn')}>{d.legal_name?.en && <Ltr>{d.legal_name.en}</Ltr>}</Field>
              <Field label={t('adm.birth')}>{age && t('adm.age', { date: formatDate(d.birth_date, locale), years: String(age.years), months: String(age.months) })}</Field>
              <Field label={t('apply.nationality')}>{countryName(d.nationality, locale)}</Field>
              <Field label={t(`idType.${d.id_type}`)}>
                <Ltr>{d.id_number}</Ltr>
              </Field>
              <Field label={t('adm.previousSchool')}>{d.previous_school && <bdi>{d.previous_school}</bdi>}</Field>
              <Field label={t('student.field.address')}>{d.address && <bdi>{d.address}</bdi>}</Field>
            </SimpleGrid>
          </Card>
          <Card>
            <CardTitle>{t('adm.guardianCard')}</CardTitle>
            <SimpleGrid component="dl" cols={{ base: 1, xs: 2 }} p="lg" m={0} spacing="lg">
              <Field label={t('adm.applicant')}>
                <bdi>{localized(d.guardian_name, locale)}</bdi> · {t(`relationship.${d.relationship}`)}
              </Field>
              <Field label={t('student.field.phone')}>
                <Ltr>{a.phone}</Ltr> · {t('adm.verified')}
              </Field>
              {d.email && (
                <Field label={t('student.field.email')}>
                  <Ltr>{d.email}</Ltr>
                </Field>
              )}
              {d.second_name && (
                <Field label={t('adm.second')}>
                  <bdi>{localized(d.second_name, locale)}</bdi> · {t(`relationship.${d.second_relationship}`)} · <Ltr>{d.second_phone}</Ltr>
                </Field>
              )}
              <Field label={t('adm.payer')}>
                <bdi>{localized(d.payer === 'second' ? d.second_name : d.guardian_name, locale)}</bdi>
              </Field>
            </SimpleGrid>
            {d.note && (
              <div style={{ padding: `0 ${tokens.space.xl}px ${tokens.space.xl}px` }}>
                <Text fz="sm" c="dimmed">
                  {t('adm.guardianNote')}
                </Text>
                <Text style={{ whiteSpace: 'pre-line' }}>
                  <bdi>{d.note}</bdi>
                </Text>
              </div>
            )}
          </Card>
          <Documents detail={a} />
        </Stack>
        <Stack gap="lg">
          <Decision detail={a} onChanged={onChanged} onReload={onReload} />
          <Campus detail={a} onChanged={onChanged} />
          <History steps={a.steps} />
        </Stack>
      </div>
    </>
  );
}

export function Documents({ detail: a }: { detail: Pick<Detail, 'id' | 'files' | 'missing_documents'> }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  return (
    <Card>
      <CardTitle>{t('adm.docs')}</CardTitle>
      {a.missing_documents.length > 0 && (
        <Text px="lg" pt="md" c={tokens.color.warning} fw={600}>
          {t('adm.missing', { names: a.missing_documents.map((m) => localized(m.name, locale)).join(t('list.separator')) })}
        </Text>
      )}
      <FileRows files={a.files} fresh={() => fetchAdmission(a.id).then((d) => d.files)} />
    </Card>
  );
}

/** ملفات الطلب. رابط كل منها خمس دقائق، فيُطلب جديدًا مع كل فتح، ويُسجَّل الاطلاع. */
export function FileRows({ files, fresh }: { files: SisModel<'ApplicationFile'>[]; fresh: () => Promise<SisModel<'ApplicationFile'>[]> }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [error, setError] = useState<unknown>();
  const open = (id: string) => {
    setError(undefined);
    openLink(
      fresh().then((all) => {
        const file = all.find((f) => f.id === id);
        if (!file) throw new ApiError(404, 'not_found');
        return file.link;
      }),
    ).catch(setError);
  };
  if (files.length === 0) {
    return (
      <Text p="lg" c="dimmed">
        {t('adm.docsNone')}
      </Text>
    );
  }
  return (
    <div data-testid="application-files">
      {files.map((f, i) => {
        const name = localized(f.document, locale);
        const more = files.filter((x) => x.document_id === f.document_id).length > 1 ? ` ${files.slice(0, i + 1).filter((x) => x.document_id === f.document_id).length}` : '';
        return (
          <Group key={f.id} justify="space-between" wrap="nowrap" px="lg" py="sm" style={{ borderTop: `1px solid ${tokens.color.divider}` }}>
            <div>
              <Text fw={500}>
                {name}
                {more}
              </Text>
              <Text fz="sm" c="dimmed">
                {t(f.content_type === 'application/pdf' ? 'apply.pdf' : 'apply.photo')} · {when(f.uploaded_at, locale)}
              </Text>
            </div>
            <Button variant="default" onClick={() => open(f.id)} aria-label={t('adm.showLabel', { name: name + more })}>
              {t('adm.show')}
            </Button>
          </Group>
        );
      })}
      {!!error && <ErrorAlert error={error} />}
    </div>
  );
}

/** الفرع الذي يطلبه ولي الأمر: يُغيَّر قبل القرار، فمقاعد كل فرع على حدة. */
function Campus({ detail: a, onChanged }: { detail: Detail; onChanged: (d: Detail) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const me = useMe();
  const campuses = useCampuses();
  const [error, setError] = useState<unknown>();
  const [busy, setBusy] = useState(false);
  if ((campuses.data?.length ?? 0) < 2) return null;
  const move = async (campus: string | null) => {
    if (!campus || campus === a.data.campus_id) return;
    setBusy(true);
    setError(undefined);
    try {
      onChanged(await unwrap(staffApi.sis.POST('/admissions/{id}/campus', { params: { path: { id: a.id } }, body: { version: a.version, campus_id: campus } })));
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  return (
    <Card p="lg">
      <Select
        label={t('campus.label')}
        placeholder={t('campus.none')}
        data={campuses.data!.map((c) => ({ value: c.id, label: localized(c.name, locale) }))}
        value={a.data.campus_id}
        onChange={(v) => void move(v)}
        allowDeselect={false}
        disabled={busy || !canProcess(me) || !['submitted', 'returned', 'waitlisted', 'meeting'].includes(a.status)}
      />
      <ErrorAlert error={error} />
    </Card>
  );
}

function History({ steps }: { steps: SisModel<'ApplicationStep'>[] }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  return (
    <Card>
      <CardTitle>{t('adm.log')}</CardTitle>
      <ol style={{ listStyle: 'none', margin: 0, padding: `0 ${tokens.space.xl}px` }} data-testid="application-log">
        {steps.map((s, i) => (
          <li key={`${s.kind}-${s.at}`} style={{ padding: '12px 0', borderTop: i ? `1px solid ${tokens.color.divider}` : undefined }}>
            <Text fw={600}>{t(`adm.log.${s.kind}`)}</Text>
            <Text fz="sm" c="dimmed">
              {when(s.at, locale)} · {s.by ? localized(s.by, locale) : t('adm.byGuardian')}
            </Text>
            {s.message && (
              <Text style={{ whiteSpace: 'pre-line' }}>
                <bdi>{s.message}</bdi>
              </Text>
            )}
            {s.internal_note && (
              <Text c="dimmed" style={{ whiteSpace: 'pre-line' }}>
                {t('adm.internal')}: <bdi>{s.internal_note}</bdi>
              </Text>
            )}
            {s.notice_status && (
              <Text fz="sm" c={s.notice_status === 'failed' ? tokens.color.danger : 'dimmed'}>
                {t(`adm.notice.${s.notice_status}`)}
              </Text>
            )}
          </li>
        ))}
      </ol>
    </Card>
  );
}
