import { Alert, Box, Button, Checkbox, FileButton, Group, SegmentedControl, Select, Stack, Text, Textarea, TextInput, Title } from '@mantine/core';
import { useMemo, useState, type ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { ApiError, publicSis, unwrap, type SisModel } from '../../../api/client';
import { ErrorAlert } from '../../../components/common';
import { openLink } from '../../../components/download';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { tokens } from '../../../theme/tokens';
import { normalizePhone } from '../../ops/provision';
import { idError, relationships } from '../../staff/AddStudentPage';
import { formatDate, isolate } from '../../staff/ui';
import { ApplyFrame, countryName, Line, localPhone, Panel } from './parts';
import { draftDays, maxFileSize, sessionEnded, signed, type Applicant, type MyApplication, type PageInfo } from './session';

const idTypes = ['national_id', 'iqama', 'passport', 'gcc_id'] as const;
// الأكثر في مدارس المملكة أولًا، ثم كل دولة يعرفها المتصفح بالاسم
const common = ['SA', 'EG', 'YE', 'SY', 'JO', 'SD', 'PK', 'IN', 'BD', 'PH', 'KW', 'AE', 'BH', 'QA', 'OM', 'LB', 'PS', 'IQ', 'TN', 'MA', 'DZ', 'LY', 'TR', 'GB', 'US', 'CA', 'FR', 'DE', 'ID', 'NG', 'ET', 'SO', 'ER', 'TD', 'MM', 'AF', 'LK', 'NP'];

interface Values {
  year: string;
  grade: string | null;
  campus: string | null;
  gender: string;
  nameAr: string;
  nameEn: string;
  birthDate: string;
  nationality: string;
  idType: string;
  idNumber: string;
  previousSchool: string;
  address: string;
  guardianName: string;
  relationship: string | null;
  email: string;
  second: boolean;
  secondName: string;
  secondRelationship: string | null;
  secondPhone: string;
  payer: string;
  note: string;
}
type Field = keyof Values;

const stepOf: Record<Field, 1 | 2> = {
  year: 1, grade: 1, campus: 1, gender: 1, nameAr: 1, nameEn: 1, birthDate: 1, nationality: 1, idType: 1, idNumber: 1, previousSchool: 1, address: 1,
  guardianName: 2, relationship: 2, email: 2, second: 2, secondName: 2, secondRelationship: 2, secondPhone: 2, payer: 2, note: 2,
};
// حقول الخادم إلى خانات الشاشة، ليظهر خطأ كل حقل عنده
const serverFields: Record<string, Field> = {
  academic_year_id: 'year', grade_id: 'grade', campus_id: 'campus', gender: 'gender', legal_name: 'nameAr', 'legal_name.ar': 'nameAr', 'legal_name.en': 'nameEn', birth_date: 'birthDate', nationality: 'nationality', id_type: 'idType', id_number: 'idNumber',
  previous_school: 'previousSchool', address: 'address', guardian_name: 'guardianName', relationship: 'relationship', email: 'email', second_name: 'secondName', second_relationship: 'secondRelationship',
  second_phone: 'secondPhone', payer: 'payer', note: 'note',
};

const latin = (text: string) => text.replace(/[٠-٩]/g, (d) => String('٠١٢٣٤٥٦٧٨٩'.indexOf(d)));

function initial(page: PageInfo, a?: MyApplication): Values {
  const d = a?.data;
  return {
    year: a?.academic_year_id ?? page.rounds[0]?.academic_year_id ?? '',
    grade: a?.grade_id ?? null,
    campus: d?.campus_id ?? null,
    gender: d?.gender ?? '',
    nameAr: d?.legal_name?.ar ?? '',
    nameEn: d?.legal_name?.en ?? '',
    birthDate: d?.birth_date ?? '',
    nationality: d?.nationality ?? 'SA',
    idType: d?.id_type ?? 'national_id',
    idNumber: d?.id_number ?? '',
    previousSchool: d?.previous_school ?? '',
    address: d?.address ?? '',
    guardianName: d?.guardian_name?.ar ?? d?.guardian_name?.en ?? '',
    relationship: d?.relationship ?? null,
    email: d?.email ?? '',
    second: !!d?.second_name,
    secondName: d?.second_name?.ar ?? d?.second_name?.en ?? '',
    secondRelationship: d?.second_relationship ?? null,
    secondPhone: d?.second_phone ?? '',
    payer: d?.payer ?? 'applicant',
    note: d?.note ?? '',
  };
}

/** طلب واحد في أربع خطوات: الطالب، وولي الأمر، والمستندات، والمراجعة. يُحفظ من الخطوة الثانية فلا يضيع. */
export function ApplicationForm({ slug, page, applicant, application, onSaved, onEnded, onClose }: {
  slug: string;
  page: PageInfo;
  applicant: Applicant;
  application?: MyApplication;
  onSaved: (a: MyApplication) => void;
  onEnded: (why: unknown) => void;
  onClose: (sent?: string) => void;
}) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [saved, setSaved] = useState(application);
  const [step, setStep] = useState(1);
  const [v, setV] = useState(() => initial(page, application));
  const [errors, setErrors] = useState<Partial<Record<Field, string>>>({});
  const [error, setError] = useState<unknown>();
  const [busy, setBusy] = useState(false);
  const [consent, setConsent] = useState(false);

  const set = (patch: Partial<Values>) => {
    setV((old) => ({ ...old, ...patch }));
    setErrors((old) => Object.fromEntries(Object.entries(old).filter(([k]) => !(k in patch))));
  };
  const go = (next: number) => {
    setStep(next);
    setError(undefined);
    window.scrollTo(0, 0);
  };
  const keep = (next: MyApplication) => {
    setSaved(next);
    onSaved(next);
  };

  const wanted = v.gender === 'male' ? 'boys' : 'girls';
  const round = page.rounds.find((r) => r.academic_year_id === v.year);
  const pools = (round?.grades ?? []).filter((g) => v.gender && (g.gender === 'mixed' || g.gender === wanted));
  // صف في فرعين صف واحد هنا، ويُختار الفرع بعده
  const grades = [...new Set(pools.map((g) => g.grade_id))].map((id) => {
    const same = pools.filter((g) => g.grade_id === id);
    const name = localized(same[0]!.grade, locale);
    return { value: id, label: same.every((g) => g.full) ? t('apply.gradeWaiting', { grade: name }) : name };
  });
  // طلب أُعيد بعد إغلاق التقديم يُكمل في صفه
  if (saved?.status === 'returned' && saved.academic_year_id === v.year && saved.data.gender === v.gender && !grades.some((g) => g.value === saved.grade_id)) {
    grades.push({ value: saved.grade_id, label: localized(saved.grade, locale) });
  }
  const years = [...page.rounds.map((r) => ({ value: r.academic_year_id, label: r.academic_year }))];
  if (saved && !years.some((y) => y.value === saved.academic_year_id)) years.push({ value: saved.academic_year_id, label: saved.academic_year });
  const inGrade = pools.filter((g) => g.grade_id === v.grade);
  const campuses = inGrade.flatMap((g) => (g.campus ? [{ value: g.campus.id, label: g.full ? t('apply.gradeWaiting', { grade: localized(g.campus.name, locale) }) : localized(g.campus.name, locale) }] : []));
  if (saved?.campus && saved.grade_id === v.grade && !campuses.some((c) => c.value === saved.campus!.id)) campuses.push({ value: saved.campus.id, label: localized(saved.campus.name, locale) });
  const campus = campuses.length === 1 ? campuses[0]!.value : campuses.some((c) => c.value === v.campus) ? v.campus : null;
  const pool = inGrade.find((g) => !g.campus || g.campus.id === campus);

  const check = (upTo: 1 | 2): Partial<Record<Field, string>> => {
    const found: Partial<Record<Field, string>> = {};
    const need = (field: Field, ok: unknown, message = t('student.required')) => {
      if (!ok && stepOf[field] <= upTo) found[field] = message;
    };
    need('gender', v.gender);
    need('grade', v.grade && grades.some((g) => g.value === v.grade));
    need('campus', campuses.length === 0 || campus);
    need('nameAr', v.nameAr.trim());
    need('birthDate', v.birthDate);
    const id = idError(v.nationality, v.idType, latin(v.idNumber).trim().toUpperCase());
    need('idNumber', id !== 'id_number', t('apply.idInvalid'));
    need('idType', id !== 'id_type', t('apply.idTypeInvalid'));
    need('guardianName', v.guardianName.trim());
    need('relationship', v.relationship);
    if (v.second) {
      need('secondName', v.secondName.trim());
      need('secondRelationship', v.secondRelationship);
      need('secondPhone', normalizePhone(latin(v.secondPhone)), t('student.invalidPhone'));
      need('secondPhone', normalizePhone(latin(v.secondPhone)) !== applicant.phone, t('apply.samePhone'));
    }
    return found;
  };

  const run = async (work: () => Promise<void>) => {
    setBusy(true);
    setError(undefined);
    try {
      await work();
    } catch (e) {
      if (sessionEnded(e)) return onEnded(e);
      setError(e);
      if (e instanceof ApiError && e.code === 'validation') {
        const marked = Object.fromEntries(Object.keys(e.fields).flatMap((f) => (serverFields[f] ? [[serverFields[f], t('apply.checkField')]] : []))) as Partial<Record<Field, string>>;
        setErrors(marked);
        const first = Math.min(...(Object.keys(marked) as Field[]).map((f) => stepOf[f]));
        if (Number.isFinite(first)) setStep(first);
      } else if (e instanceof ApiError && (e.code === 'grade_not_open' || e.code === 'round_closed')) {
        setStep(1);
      }
      window.scrollTo(0, 0);
    } finally {
      setBusy(false);
    }
  };

  const path = saved && { params: { path: { slug, id: saved.id } }, ...signed(applicant) };
  const save = () => {
    const found = check(2);
    setErrors(found);
    const wrong = (Object.keys(found) as Field[]).map((f) => stepOf[f]);
    if (wrong.length > 0) return setStep(Math.min(...wrong));
    const body: SisModel<'ApplicationInput'> = {
      academic_year_id: v.year,
      grade_id: v.grade,
      campus_id: campus,
      legal_name: { ar: v.nameAr.trim(), en: v.nameEn.trim() || null },
      birth_date: v.birthDate,
      gender: v.gender,
      nationality: v.nationality,
      id_type: v.idType,
      id_number: latin(v.idNumber).trim(),
      address: v.address.trim() || null,
      previous_school: v.previousSchool.trim() || null,
      guardian_name: { ar: v.guardianName.trim(), en: null },
      relationship: v.relationship,
      email: v.email.trim() || null,
      second_name: v.second ? { ar: v.secondName.trim(), en: null } : null,
      second_relationship: v.second ? v.secondRelationship : null,
      second_phone: v.second ? normalizePhone(latin(v.secondPhone)) : null,
      payer: v.second ? v.payer : 'applicant',
      note: v.note.trim() || null,
      locale,
      version: saved?.version ?? null,
    };
    void run(async () => {
      keep(await unwrap(path ? publicSis.PUT('/apply/{slug}/applications/{id}', { ...path, body }) : publicSis.POST('/apply/{slug}/applications', { params: { path: { slug } }, ...signed(applicant), body })));
      go(3);
    });
  };

  const missing = saved?.documents.filter((d) => d.is_required && !saved.files.some((f) => f.document_id === d.id)) ?? [];
  const text = (field: 'nameAr' | 'nameEn' | 'idNumber' | 'previousSchool' | 'address' | 'guardianName' | 'email' | 'secondName' | 'secondPhone', label: string, more: Record<string, unknown> = {}) => (
    <TextInput size="md" label={label} value={v[field]} onChange={(e) => set({ [field]: e.currentTarget.value })} error={errors[field]} {...more} />
  );
  const relations = relationships.map((r) => ({ value: r, label: t(`relationship.${r}`) }));
  const student = v.nameAr.trim().split(/\s+/)[0] || t('apply.student');

  return (
    <ApplyFrame page={page} section={t('apply.newSection')}>
      <div>
        <Group gap={8} wrap="nowrap" aria-hidden>
          {[1, 2, 3, 4].map((n) => (
            <Box key={n} h={6} flex={1} style={{ borderRadius: 3, background: n <= step ? tokens.color.primary : tokens.color.borderStrong }} />
          ))}
        </Group>
        <Text c="dimmed" mt={8} role="status">
          {t('apply.step', { n: String(step) })}
        </Text>
      </div>
      <ErrorAlert error={error} />

      {step === 1 && (
        <Step title={t('apply.student')} hint={t('apply.studentHint')} onSubmit={() => {
          const found = check(1);
          setErrors(found);
          if (Object.keys(found).length === 0) go(2);
        }} actions={<Actions back={() => onClose()} backLabel={t('action.cancel')} next={t('apply.next')} />}>
          {years.length > 1 && <Select size="md" label={t('apply.year')} data={years} value={v.year} allowDeselect={false} onChange={(year) => year && set({ year, grade: null, campus: null })} dir="ltr" />}
          <div>
            <Text fw={500} fz="sm" mb={4} id="apply-gender">
              {t('student.field.gender')}
            </Text>
            <SegmentedControl fullWidth size="md" aria-labelledby="apply-gender" value={v.gender} onChange={(gender) => set({ gender, grade: null, campus: null })}
              data={[{ value: 'male', label: t('gender.male') }, { value: 'female', label: t('gender.female') }]} />
            {errors.gender && <Text c="red" fz="sm" mt={4}>{errors.gender}</Text>}
          </div>
          <Select size="md" label={t('apply.grade')} placeholder={v.gender ? undefined : t('apply.gradeFirst')} disabled={!v.gender} data={grades} value={v.grade} onChange={(grade) => set({ grade, campus: null })} error={errors.grade} />
          {campuses.length > 0 && <Select size="md" label={t('campus.label')} data={campuses} value={campus} onChange={(c) => set({ campus: c })} allowDeselect={false} error={errors.campus} />}
          {pool?.full && (
            <Alert color="yellow" variant="light">
              {t('apply.waitingNote')}
            </Alert>
          )}
          {text('nameAr', t('student.field.nameAr'), { dir: 'rtl', maxLength: 200 })}
          {text('nameEn', t('apply.nameEnOptional'), { dir: 'ltr', maxLength: 200 })}
          <TextInput size="md" type="date" label={t('student.field.birthDate')} value={v.birthDate} onChange={(e) => set({ birthDate: e.currentTarget.value })} error={errors.birthDate} />
          <Select size="md" label={t('apply.nationality')} searchable allowDeselect={false} data={common.map((c) => ({ value: c, label: countryName(c, locale) }))} value={v.nationality} error={errors.nationality}
            onChange={(n) => n && set({ nationality: n, idType: n === 'SA' ? 'national_id' : v.idType === 'national_id' ? 'iqama' : v.idType })} />
          {v.nationality !== 'SA' && (
            <Select size="md" label={t('student.field.idType')} allowDeselect={false} data={idTypes.filter((x) => x !== 'national_id').map((x) => ({ value: x, label: t(`idType.${x}`) }))} value={v.idType} onChange={(x) => x && set({ idType: x })} error={errors.idType} />
          )}
          {text('idNumber', t(`idType.${v.idType}`), { dir: 'ltr', inputMode: v.idType === 'passport' ? 'text' : 'numeric', maxLength: 20, autoComplete: 'off' })}
          {text('previousSchool', t('apply.previousSchool'), { maxLength: 120 })}
          {text('address', t('apply.address'), { maxLength: 300 })}
        </Step>
      )}

      {step === 2 && (
        <Step title={t('apply.guardian')} hint={t('apply.guardianHint', { phone: localPhone(applicant.phone) })} onSubmit={save} actions={<Actions back={() => go(1)} next={t('apply.toDocs')} busy={busy} />}>
          {text('guardianName', t('apply.guardianName'), { maxLength: 200, autoComplete: 'name' })}
          <Select size="md" label={t('apply.relationship')} data={relations} value={v.relationship} onChange={(relationship) => set({ relationship })} error={errors.relationship} />
          {text('email', t('student.field.email'), { type: 'email', dir: 'ltr', autoComplete: 'email', maxLength: 200 })}
          <Checkbox size="md" label={t('apply.second')} description={t('apply.secondHint')} checked={v.second} onChange={(e) => set({ second: e.currentTarget.checked })} />
          {v.second && (
            <>
              {text('secondName', t('apply.secondName'), { maxLength: 200 })}
              <Select size="md" label={t('apply.secondRelationship')} data={relations} value={v.secondRelationship} onChange={(secondRelationship) => set({ secondRelationship })} error={errors.secondRelationship} />
              {text('secondPhone', t('apply.secondPhone'), { dir: 'ltr', type: 'tel', placeholder: '05XXXXXXXX' })}
              <Select size="md" label={t('apply.payer')} allowDeselect={false} data={[{ value: 'applicant', label: t('apply.payerMe') }, { value: 'second', label: t('apply.payerSecond') }]} value={v.payer} onChange={(payer) => payer && set({ payer })} />
            </>
          )}
          <Textarea size="md" label={t('apply.note')} description={t('apply.noteHint')} value={v.note} onChange={(e) => set({ note: e.currentTarget.value })} maxLength={500} autosize minRows={2} error={errors.note} />
        </Step>
      )}

      {step === 3 && saved && (
        <Step title={`${t('apply.docs')} · ${student}`} hint={t(saved.documents.length ? 'apply.docsHint' : 'apply.docsNone')} onSubmit={() => go(4)} actions={<Actions back={() => go(2)} next={t('apply.toReview')} disabled={missing.length > 0} />}>
          {saved.documents.map((d) => (
            <DocumentSlot key={d.id} slug={slug} applicant={applicant} application={saved} document={d} onChanged={keep} onEnded={onEnded} />
          ))}
          {missing.length > 0 && <Text c="dimmed">{t('apply.missing', { names: missing.map((d) => localized(d.name, locale)).join(t('list.separator')) })}</Text>}
          <Box p="md" bg={tokens.color.hover} style={{ borderRadius: tokens.radius.lg }}>
            <Text fw={600}>{t('apply.saved')}</Text>
            {saved.status === 'draft' && <Text c="dimmed">{t('apply.savedText', { days: String(draftDays) })}</Text>}
          </Box>
        </Step>
      )}

      {step === 4 && saved && (
        <Step title={t('apply.review')} hint={t('apply.reviewText')} onSubmit={() =>
          void run(async () => {
            keep(await unwrap(publicSis.POST('/apply/{slug}/applications/{id}/submit', { ...path!, body: { version: saved.version, consent } })));
            onClose(saved.id);
          })
        } actions={<Actions back={() => go(3)} next={t('apply.submit')} busy={busy} disabled={!consent} />}>
          <Review title={t('apply.student')} onEdit={() => go(1)}>
            <Line label={t('student.field.nameAr')} value={<bdi>{v.nameAr}</bdi>} />
            {v.nameEn && <Line label={t('student.field.nameEn')} value={<bdi>{v.nameEn}</bdi>} />}
            <Line label={t('apply.grade')} value={`${localized(saved.grade, locale)} · ${isolate(saved.academic_year)}`} />
            {saved.campus && <Line label={t('campus.label')} value={localized(saved.campus.name, locale)} />}
            <Line label={t('student.field.birthDate')} value={formatDate(v.birthDate, locale)} />
            <Line label={t('apply.nationality')} value={countryName(v.nationality, locale)} />
            <Line label={t(`idType.${v.idType}`)} value={isolate(saved.data.id_number ?? '')} />
          </Review>
          <Review title={t('apply.guardian')} onEdit={() => go(2)}>
            <Line label={t('apply.guardianName')} value={<><bdi>{v.guardianName}</bdi> · {t(`relationship.${v.relationship}`)}</>} />
            <Line label={t('apply.phone')} value={localPhone(applicant.phone)} />
            {v.second && <Line label={t('adm.second')} value={<><bdi>{v.secondName}</bdi> · {localPhone(saved.data.second_phone ?? '')}</>} />}
          </Review>
          {saved.documents.length > 0 && (
            <Review title={t('apply.docs')} onEdit={() => go(3)}>
              {saved.documents.map((d) => (
                <Line key={d.id} label={localized(d.name, locale)} value={saved.files.some((f) => f.document_id === d.id) ? t('apply.received') : '—'} />
              ))}
            </Review>
          )}
          <Checkbox size="md" label={t('apply.consent')} checked={consent} onChange={(e) => setConsent(e.currentTarget.checked)} />
        </Step>
      )}
    </ApplyFrame>
  );
}

function Step({ title, hint, children, actions, onSubmit }: { title: string; hint: string; children: ReactNode; actions: ReactNode; onSubmit: () => void }) {
  return (
    <form noValidate onSubmit={(e) => (e.preventDefault(), onSubmit())}>
      <Stack gap="md">
        <div>
          <Title order={1} fz={tokens.font.size.h2}>
            {title}
          </Title>
          <Text c="dimmed" mt={4} lh={1.8}>
            {hint}
          </Text>
        </div>
        {children}
        {actions}
      </Stack>
    </form>
  );
}

function Actions({ back, backLabel, next, busy, disabled }: { back: () => void; backLabel?: string; next: string; busy?: boolean; disabled?: boolean }) {
  const { t } = useTranslation();
  return (
    <Group wrap="nowrap" mt="sm">
      <Button type="button" variant="default" size="lg" px="lg" onClick={back} disabled={busy}>
        {backLabel ?? t('apply.previous')}
      </Button>
      <Button type="submit" size="lg" flex={1} loading={busy} disabled={disabled}>
        {next}
      </Button>
    </Group>
  );
}

function Review({ title, onEdit, children }: { title: string; onEdit: () => void; children: ReactNode }) {
  const { t } = useTranslation();
  return (
    <Panel
      title={
        <Group justify="space-between" component="span">
          {title}
          <Button type="button" variant="subtle" size="xs" onClick={onEdit} aria-label={t('apply.editLabel', { name: title })}>
            {t('apply.edit')}
          </Button>
        </Group>
      }
    >
      {children}
    </Panel>
  );
}

function DocumentSlot({ slug, applicant, application: a, document: d, onChanged, onEnded }: {
  slug: string;
  applicant: Applicant;
  application: MyApplication;
  document: SisModel<'RequiredDocument'>;
  onChanged: (a: MyApplication) => void;
  onEnded: (why: unknown) => void;
}) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const name = localized(d.name, locale);
  const files = useMemo(() => a.files.filter((f) => f.document_id === d.id), [a.files, d.id]);
  const run = async (work: () => Promise<MyApplication>) => {
    setBusy(true);
    setError(undefined);
    try {
      onChanged(await work());
    } catch (e) {
      if (sessionEnded(e)) return onEnded(e);
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  const upload = (file: File | null) => {
    if (!file) return;
    if (file.size > maxFileSize && file.type === 'application/pdf') return setError(new ApiError(409, 'file_too_large'));
    void run(async () => {
      const form = new FormData();
      form.append('file', await smaller(file));
      return unwrap(publicSis.POST('/apply/{slug}/applications/{id}/documents/{documentId}', { params: { path: { slug, id: a.id, documentId: d.id } }, ...signed(applicant), body: { file: file.name }, bodySerializer: () => form }));
    });
  };
  const remove = (fileId: string) => void run(() => unwrap(publicSis.DELETE('/apply/{slug}/applications/{id}/files/{fileId}', { params: { path: { slug, id: a.id, fileId } }, ...signed(applicant) })));
  // رابط الملف خمس دقائق: يُطلب جديدًا مع كل فتح
  const open = (fileId: string) =>
    openLink(
      unwrap(publicSis.GET('/apply/{slug}/applications', { params: { path: { slug } }, ...signed(applicant) })).then((all) => {
        const file = all.flatMap((x) => x.files).find((f) => f.id === fileId);
        if (!file) throw new ApiError(404, 'not_found');
        return file.link;
      }),
    ).catch((e: unknown) => (sessionEnded(e) ? onEnded(e) : setError(e)));
  const done = files.length > 0;
  return (
    <Box p="md" data-testid="document" role="group" aria-label={name} style={{ borderRadius: tokens.radius.lg, background: done ? '#F3FAF5' : tokens.color.surface, border: done ? '1px solid #CBE6D3' : `1px dashed ${tokens.color.borderStrong}` }}>
      <Group justify="space-between" wrap="nowrap" align="flex-start">
        <div style={{ minWidth: 0 }}>
          <Text fw={700}>{name}</Text>
          <Text fz="sm" c="dimmed">
            {done ? t('apply.received') : t(d.is_required ? 'apply.required' : 'apply.optional')}
          </Text>
        </div>
        {files.length < 3 && (
          <FileButton onChange={upload} accept="image/jpeg,image/png,image/webp,application/pdf" inputProps={{ 'aria-label': t('apply.uploadLabel', { name }) }}>
            {(props) => (
              <Button {...props} type="button" variant="default" loading={busy} style={{ flexShrink: 0 }}>
                {t(done ? 'apply.another' : 'apply.upload')}
              </Button>
            )}
          </FileButton>
        )}
      </Group>
      {files.map((f, i) => {
        const label = files.length > 1 ? `${name} ${i + 1}` : name;
        return (
          <Group key={f.id} justify="space-between" mt="xs" pt="xs" style={{ borderTop: `1px solid ${tokens.color.divider}` }}>
            <Text fz="sm">{t(f.content_type === 'application/pdf' ? 'apply.pdf' : 'apply.photo')}</Text>
            <Group gap={4}>
              <Button type="button" size="xs" variant="subtle" onClick={() => void open(f.id)} aria-label={t('apply.fileOpenLabel', { name: label })}>
                {t('apply.fileOpen')}
              </Button>
              <Button type="button" size="xs" variant="subtle" color="red" disabled={busy} onClick={() => remove(f.id)} aria-label={t('apply.fileRemoveLabel', { name: label })}>
                {t('apply.fileRemove')}
              </Button>
            </Group>
          </Group>
        );
      })}
      {!!error && (
        <Box mt="xs">
          <ErrorAlert error={error} />
        </Box>
      )}
    </Box>
  );
}

const maxSide = 2400;

/** صورة الجوال تُصغَّر قبل إرسالها فلا يرفضها الحد ولا تستهلك باقته. وما تعذّرت قراءته يُرسل كما هو ويحكم فيه الخادم. */
async function smaller(file: File): Promise<File> {
  if (!file.type.startsWith('image/') || file.size < 1_500_000 || typeof createImageBitmap !== 'function') return file;
  try {
    const image = await createImageBitmap(file, { imageOrientation: 'from-image' });
    const scale = Math.min(1, maxSide / Math.max(image.width, image.height));
    const canvas = document.createElement('canvas');
    canvas.width = Math.round(image.width * scale);
    canvas.height = Math.round(image.height * scale);
    canvas.getContext('2d')!.drawImage(image, 0, 0, canvas.width, canvas.height);
    const blob = await new Promise<Blob | null>((resolve) => canvas.toBlob(resolve, 'image/jpeg', 0.85));
    return blob && blob.size < file.size ? new File([blob], 'photo.jpg', { type: 'image/jpeg' }) : file;
  } catch {
    return file;
  }
}
