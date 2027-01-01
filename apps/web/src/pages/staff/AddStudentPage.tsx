import { ActionIcon, Alert, Button, Checkbox, Group, Select, SimpleGrid, Stack, Text, TextInput, UnstyledButton } from '@mantine/core';
import { useForm } from '@mantine/form';
import { useDebouncedValue } from '@mantine/hooks';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { useNavigate } from 'react-router';
import { ApiError, staffApi, unwrap, type SisModel } from '../../api/client';
import { ErrorAlert, useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { tokens } from '../../theme/tokens';
import { normalizePhone } from '../ops/provision';
import { CampusSelect } from './campuses';
import { Card, CardTitle, PageHeader } from './ui';

export const relationships = ['father', 'mother', 'guardian', 'other'] as const;
const idTypes = ['national_id', 'iqama', 'passport', 'gcc_id'] as const;
const nationalities = ['SA', 'EG', 'YE', 'SY', 'JO', 'SD', 'PK', 'IN', 'BD', 'PH', 'KW', 'AE', 'BH', 'QA', 'OM'];

export interface GuardianDraft {
  profileId: string | null;
  existingName: string;
  nameAr: string;
  phone: string;
  email: string;
  relationship: string;
  financial: boolean;
  pickup: boolean;
  primary: boolean;
}

export const emptyGuardian = (first: boolean): GuardianDraft => ({
  profileId: null, existingName: '', nameAr: '', phone: '', email: '',
  relationship: first ? 'father' : 'mother', financial: first, pickup: true, primary: first,
});

interface StudentForm {
  nameAr: string;
  nameEn: string;
  birthDate: string;
  gender: string;
  nationality: string;
  idType: string;
  idNumber: string;
  address: string;
  gradeId: string | null;
  sectionId: string | null;
  campusId: string | null;
  guardians: GuardianDraft[];
}

/** رقم الهوية بالقواعد نفسها في الخادم (StudentIdentity)، لينبّه قبل الإرسال. */
export function idError(nationality: string, idType: string, id: string): string | null {
  const saudi = nationality === 'SA';
  if (saudi !== (idType === 'national_id')) return 'id_type';
  if (idType === 'national_id' || idType === 'iqama') {
    if (!new RegExp(`^${idType === 'national_id' ? 1 : 2}\\d{9}$`).test(id)) return 'id_number';
    const sum = [...id].reverse().reduce((acc, ch, i) => {
      let d = Number(ch);
      if (i % 2 === 1) d = d * 2 > 9 ? d * 2 - 9 : d * 2;
      return acc + d;
    }, 0);
    return sum % 10 === 0 ? null : 'id_number';
  }
  if (idType === 'passport') return /^[A-Z0-9]{5,20}$/.test(id) ? null : 'id_number';
  return /^\d{6,15}$/.test(id) ? null : 'id_number';
}

export function guardianBody(g: GuardianDraft): SisModel<'GuardianInput'> {
  return {
    profile_id: g.profileId,
    name: g.profileId ? null : { ar: g.nameAr.trim(), en: null },
    phone: g.profileId ? null : normalizePhone(g.phone),
    email: g.profileId || !g.email.trim() ? null : g.email.trim(),
    relationship: g.relationship,
    is_financially_responsible: g.financial,
    is_authorized_pickup: g.pickup,
    is_primary_contact: g.primary,
  };
}

/** بحث عن ولي أمر مسجل باسمه، ليرتبط الأخ بملف أبيه نفسه. */
export function GuardianSearch({ onPick }: { onPick: (profileId: string, name: string) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [search, setSearch] = useState('');
  const [q] = useDebouncedValue(search.trim(), 300);
  const found = useLoad(() => (q.length < 2 ? Promise.resolve([]) : unwrap(staffApi.sis.GET('/guardians', { params: { query: { q } } }))), [q]);
  return (
    <Stack gap={6}>
      <TextInput label={t('student.new.findGuardian')} value={search} onChange={(e) => setSearch(e.currentTarget.value)} />
      {(found.data ?? []).map((g) => (
        <UnstyledButton
          key={g.profile_id}
          onClick={() => onPick(g.profile_id, localized(g.name, locale))}
          p="sm"
          style={{ border: `1px solid ${tokens.color.border}`, borderRadius: tokens.radius.sm }}
        >
          <Text fw={600}>{localized(g.name, locale)}</Text>
          <Text fz="sm" c="dimmed">
            {t('student.new.existing', { children: g.children.map((c) => localized(c.legal_name, locale)).join('، ') })}
          </Text>
        </UnstyledButton>
      ))}
    </Stack>
  );
}

/** بيانات ولي أمر: موجود (بعد البحث) أو جديد بالاسم والجوال، مع الصلة والصلاحيات. */
export function GuardianFields({ value, onChange, errors }: { value: GuardianDraft; onChange: (g: GuardianDraft) => void; errors: Record<string, string | undefined> }) {
  const { t } = useTranslation();
  const set = (patch: Partial<GuardianDraft>) => onChange({ ...value, ...patch });
  return (
    <Stack gap="sm">
      {value.profileId ? (
        <Group justify="space-between" p="sm" style={{ background: tokens.color.primarySoft, borderRadius: tokens.radius.sm }}>
          <Text fw={600}>{value.existingName}</Text>
          <Button variant="subtle" size="xs" onClick={() => set({ profileId: null, existingName: '' })}>
            {t('student.new.newGuardian')}
          </Button>
        </Group>
      ) : (
        <>
          <GuardianSearch onPick={(profileId, existingName) => set({ profileId, existingName })} />
          <SimpleGrid cols={{ base: 1, sm: 3 }}>
            <TextInput label={t('staffPage.name')} value={value.nameAr} onChange={(e) => set({ nameAr: e.currentTarget.value })} error={errors.nameAr} required />
            <TextInput label={t('student.field.phone')} dir="ltr" value={value.phone} onChange={(e) => set({ phone: e.currentTarget.value })} error={errors.phone} required placeholder="05XXXXXXXX" />
            <TextInput label={t('student.field.email')} dir="ltr" type="email" value={value.email} onChange={(e) => set({ email: e.currentTarget.value })} />
          </SimpleGrid>
        </>
      )}
      <Group gap="lg" wrap="wrap" align="flex-end">
        <Select
          label={t('student.field.relationship')}
          data={relationships.map((r) => ({ value: r, label: t(`relationship.${r}`) }))}
          value={value.relationship}
          onChange={(v) => v && set({ relationship: v })}
          allowDeselect={false}
          w={180}
        />
        <Checkbox label={t('student.flag.financial')} checked={value.financial} onChange={(e) => set({ financial: e.currentTarget.checked })} />
        <Checkbox label={t('student.flag.pickup')} checked={value.pickup} onChange={(e) => set({ pickup: e.currentTarget.checked })} />
        <Checkbox label={t('student.flag.primary')} checked={value.primary} onChange={(e) => set({ primary: e.currentTarget.checked })} />
      </Group>
    </Stack>
  );
}

export function AddStudentPage() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const navigate = useNavigate();
  const [key] = useState(() => crypto.randomUUID()); // إعادة الإرسال بعد انقطاع لا تكرر الملفات
  const [error, setError] = useState<unknown>();
  const [busy, setBusy] = useState(false);
  const structure = useLoad(() => unwrap(staffApi.sis.GET('/academic/structure', {})), []);
  const required = (v: string) => (v.trim() ? null : t('student.required'));

  const form = useForm<StudentForm>({
    mode: 'controlled',
    initialValues: {
      nameAr: '', nameEn: '', birthDate: '', gender: '', nationality: 'SA', idType: 'national_id', idNumber: '', address: '',
      gradeId: null, sectionId: null, campusId: null, guardians: [emptyGuardian(true)],
    },
    validate: {
      nameAr: required,
      birthDate: required,
      gender: required,
      idNumber: (v, all) => (idError(all.nationality, all.idType, v.trim()) === 'id_number' ? t('error.validation') : null),
      idType: (v, all) => (idError(all.nationality, v, all.idNumber.trim()) === 'id_type' ? t('error.validation') : null),
      gradeId: (v) => (v ? null : t('student.required')),
      guardians: {
        nameAr: (v, all, path) => (all.guardians[Number(path.split('.')[1])]?.profileId ? null : required(v)),
        phone: (v, all, path) => (all.guardians[Number(path.split('.')[1])]?.profileId || normalizePhone(v) ? null : t('student.invalidPhone')),
      },
    },
  });

  const grades = (structure.data?.stages ?? []).flatMap((s) => s.grades);
  const grade = grades.find((g) => g.id === form.values.gradeId);
  const wanted = form.values.gender === 'male' ? 'boys' : 'girls';
  const sections = (grade?.sections ?? []).filter((s) => !s.gender || s.gender === 'mixed' || s.gender === wanted);

  const submit = form.onSubmit(async (v) => {
    setBusy(true);
    setError(undefined);
    try {
      const created = await unwrap(
        staffApi.sis.POST('/students', {
          body: {
            legal_name: { ar: v.nameAr.trim(), en: v.nameEn.trim() || null },
            birth_date: v.birthDate,
            gender: v.gender,
            nationality: v.nationality,
            id_type: v.idType,
            id_number: v.idNumber.trim().toUpperCase(),
            address: v.address.trim() || null,
            grade_id: v.gradeId,
            section_id: v.sectionId,
            campus_id: v.sectionId ? null : v.campusId,
            enrolled_on: null,
            guardians: v.guardians.map(guardianBody),
          },
          headers: { 'Idempotency-Key': key },
        }),
      );
      navigate(`/students/${created.id}`, { replace: true });
    } catch (e) {
      if (e instanceof ApiError && e.code === 'validation') {
        const map: Record<string, keyof StudentForm> = { id_number: 'idNumber', id_type: 'idType', birth_date: 'birthDate', legal_name: 'nameAr', grade_id: 'gradeId', section_id: 'sectionId', campus_id: 'campusId' };
        Object.entries(e.fields).forEach(([field, messages]) => map[field] && form.setFieldError(map[field], messages[0]));
      }
      setError(e);
    } finally {
      setBusy(false);
    }
  });

  return (
    <form onSubmit={submit} noValidate>
      <Stack gap="lg">
        <PageHeader title={t('student.new.title')} />
        <Card>
          <CardTitle>{t('student.new.basics')}</CardTitle>
          <SimpleGrid cols={{ base: 1, sm: 2 }} p="lg">
            <TextInput label={t('student.field.nameAr')} required {...form.getInputProps('nameAr')} />
            <TextInput label={t('student.field.nameEn')} dir="ltr" {...form.getInputProps('nameEn')} />
            <TextInput label={t('student.field.birthDate')} type="date" required {...form.getInputProps('birthDate')} />
            <Select
              label={t('student.field.gender')}
              required
              data={[
                { value: 'male', label: t('gender.male') },
                { value: 'female', label: t('gender.female') },
              ]}
              {...form.getInputProps('gender')}
              onChange={(v) => {
                form.setFieldValue('gender', v ?? '');
                form.setFieldValue('sectionId', null);
              }}
            />
            <Select
              label={t('student.field.nationality')}
              data={nationalities}
              searchable
              allowDeselect={false}
              {...form.getInputProps('nationality')}
              onChange={(v) => {
                form.setFieldValue('nationality', v ?? 'SA');
                form.setFieldValue('idType', v === 'SA' ? 'national_id' : 'iqama');
              }}
            />
            <Select label={t('student.field.idType')} data={idTypes.map((x) => ({ value: x, label: t(`idType.${x}`) }))} allowDeselect={false} {...form.getInputProps('idType')} />
            <TextInput label={t('student.field.idNumber')} dir="ltr" required {...form.getInputProps('idNumber')} />
            <TextInput label={t('student.field.address')} {...form.getInputProps('address')} />
          </SimpleGrid>
        </Card>

        <Card>
          <CardTitle>{t('student.new.placement')}</CardTitle>
          <SimpleGrid cols={{ base: 1, sm: 2 }} p="lg">
            <Select
              label={t('staff.students.grade')}
              required
              data={grades.map((g) => ({ value: g.id, label: localized(g.name, locale) }))}
              {...form.getInputProps('gradeId')}
              onChange={(v) => {
                form.setFieldValue('gradeId', v);
                form.setFieldValue('sectionId', null);
              }}
            />
            <Select
              label={t('staff.students.section')}
              placeholder={t('student.new.noSection')}
              disabled={!grade || !form.values.gender}
              clearable
              data={sections.map((s) => ({
                value: s.id,
                label: `${s.code} · ${t('academic.enrolled', { enrolled: String(s.enrolled), capacity: String(s.capacity ?? '∞') })}`,
                disabled: s.capacity != null && s.enrolled >= s.capacity,
              }))}
              {...form.getInputProps('sectionId')}
            />
            {!form.values.sectionId && <CampusSelect value={form.values.campusId} onChange={(v) => form.setFieldValue('campusId', v)} error={form.errors.campusId as string | undefined} />}
          </SimpleGrid>
        </Card>

        <Card>
          <CardTitle
            actions={
              <Button variant="light" size="xs" onClick={() => form.insertListItem('guardians', emptyGuardian(false))}>
                {t('student.new.addGuardian')}
              </Button>
            }
          >
            {t('student.new.guardians')}
          </CardTitle>
          <Stack p="lg" gap="lg">
            <Text fz="sm" c="dimmed">
              {t('student.new.guardiansHint')}
            </Text>
            {form.values.guardians.map((g, i) => (
              <Group key={i} align="flex-start" wrap="nowrap" pb="md" style={{ borderBottom: `1px solid ${tokens.color.divider}` }}>
                <div style={{ flex: 1 }} data-testid={`guardian-${i}`}>
                  <GuardianFields
                    value={g}
                    onChange={(next) => {
                      form.setFieldValue(`guardians.${i}`, next);
                      if (next.primary && !g.primary) form.values.guardians.forEach((_, j) => j !== i && form.setFieldValue(`guardians.${j}.primary`, false));
                    }}
                    errors={{ nameAr: form.errors[`guardians.${i}.nameAr`] as string, phone: form.errors[`guardians.${i}.phone`] as string }}
                  />
                </div>
                {form.values.guardians.length > 1 && (
                  <ActionIcon variant="subtle" color="gray" aria-label={t('action.cancel')} onClick={() => form.removeListItem('guardians', i)}>
                    ×
                  </ActionIcon>
                )}
              </Group>
            ))}
          </Stack>
        </Card>

        {error !== undefined && !(error instanceof ApiError && error.code === 'validation') && <ErrorAlert error={error} />}
        {error instanceof ApiError && error.code === 'validation' && (
          <Alert color="red" variant="light" role="alert">
            {t('error.validation')}
          </Alert>
        )}
        <Group>
          <Button type="submit" loading={busy}>
            {t('student.new.save')}
          </Button>
          <Button variant="subtle" color="gray" onClick={() => navigate('/students')}>
            {t('action.cancel')}
          </Button>
        </Group>
      </Stack>
    </form>
  );
}
