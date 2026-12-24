import { Alert, Anchor, Button, Checkbox, Group, SimpleGrid, Stack, Text, UnstyledButton } from '@mantine/core';
import { useState, type ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useParams } from 'react-router';
import { ApiError, staffApi, unwrap, type SisModel } from '../../../api/client';
import { ErrorAlert, errorText, LoadState, useLoad } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { tokens } from '../../../theme/tokens';
import { Line } from '../../public/apply/parts';
import { money } from '../money';
import { Card, CardTitle, formatDate, isolate, Ltr } from '../ui';
import { fetchAdmission, Field, schoolDay, type Detail } from './shared';

type Preview = SisModel<'RegistrationPreview'>;
type Done = SisModel<'AdmissionRegistered'>;

/** المقبول طالبًا: يختار الموظف الشعبة وخطة السداد فقط، وكل ما عداهما كما كتبه ولي الأمر. */
export function RegisterPage() {
  const { id = '' } = useParams();
  const { t } = useTranslation();
  const { locale } = useLocale();
  const loaded = useLoad(async () => {
    const [detail, preview] = await Promise.all([fetchAdmission(id), unwrap(staffApi.sis.GET('/admissions/{id}/registration', { params: { path: { id } } }))]);
    return { detail, preview };
  }, [id]);
  const [done, setDone] = useState<Done>();
  return (
    <LoadState loaded={loaded}>
      {({ detail, preview }) => {
        const name = localized(detail.data.legal_name, locale);
        return (
          <>
            <div>
              <Anchor component={Link} to={`/admissions/${id}`} fz="sm">
                {name}
              </Anchor>
              <Text component="h1" fz={tokens.font.size.h1} fw={700} m={0} mt={4}>
                {t('adm.reg.title', { name })}
              </Text>
              <Text c="dimmed" mt={4}>
                {t('adm.reg.subtitle', { grade: localized(detail.grade, locale) })} · {t(`gender.${detail.data.gender}`)} · {isolate(detail.academic_year)}
                {detail.confirmed_at && ` · ${t('adm.log.confirmed')}`}
              </Text>
            </div>
            {done ? <Registered name={name} done={done} /> : preview.problem ? <Blocked detail={detail} problem={preview.problem} /> : <Form detail={detail} preview={preview} onDone={setDone} />}
          </>
        );
      }}
    </LoadState>
  );
}

function Blocked({ detail: a, problem }: { detail: Detail; problem: string }) {
  const { t } = useTranslation();
  return (
    <Alert color="yellow" variant="light" title={t(problem === 'year_not_open' ? 'adm.reg.yearNotOpen' : 'error.application_status')}>
      <Button component={Link} to={a.student_id ? `/students/${a.student_id}` : `/admissions/${a.id}`} variant="default">
        {t(a.student_id ? 'adm.openStudent' : 'action.back')}
      </Button>
    </Alert>
  );
}

function Choice({ name, title, text, checked, disabled, onChange }: { name: string; title: ReactNode; text: ReactNode; checked: boolean; disabled?: boolean; onChange: () => void }) {
  return (
    <UnstyledButton role="radio" aria-checked={checked} aria-label={name} disabled={disabled} onClick={onChange} p="sm" ta="center"
      style={{ borderRadius: tokens.radius.md, border: checked ? `2px solid ${tokens.color.primary}` : `1px solid ${tokens.color.borderStrong}`, background: checked ? tokens.color.primarySoft : undefined, opacity: disabled ? 0.55 : 1 }}>
      <Text fw={700}>{title}</Text>
      <Text fz="sm" c="dimmed">
        {text}
      </Text>
    </UnstyledButton>
  );
}

function Form({ detail: a, preview, onDone }: { detail: Detail; preview: Preview; onDone: (d: Done) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const fits = (s: SisModel<'SectionChoice'>) => s.capacity == null || s.count < s.capacity;
  // المقترح: أقل الشعب عددًا وفيها مكان
  const [section, setSection] = useState<string | null>(() => [...preview.sections].filter(fits).sort((x, y) => x.count - y.count)[0]?.id ?? null);
  const fees = preview.fees;
  const [plan, setPlan] = useState<string | null>(() => (fees?.plans.find((p) => p.is_default) ?? fees?.plans[0])?.id ?? null);
  const [issue, setIssue] = useState(!!fees && preview.may_issue);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const first = fees?.plans.find((p) => p.id === plan)?.installments[0];
  const sar = (amount: number) => t('money.sar', { amount: money(amount) });
  const d = a.data;
  const submit = async () => {
    setBusy(true);
    setError(undefined);
    try {
      onDone(await unwrap(staffApi.sis.POST('/admissions/{id}/register', { params: { path: { id: a.id } }, body: { version: a.version, section_id: section, plan_id: plan, issue_invoice: issue } })));
    } catch (e) {
      setError(e);
      setBusy(false);
    }
  };
  return (
    <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(min(100%, 340px), 1fr))', gap: tokens.space.lg, alignItems: 'start' }}>
      <Stack gap="lg">
        <Card>
          <CardTitle>{t('adm.reg.section')}</CardTitle>
          <div style={{ padding: tokens.space.xl }}>
            <Text c="dimmed" mb="sm">
              {t('adm.reg.sectionHint')}
            </Text>
            <SimpleGrid cols={{ base: 2, xs: 3 }} role="radiogroup" aria-label={t('adm.reg.section')}>
              {preview.sections.map((s) => (
                <Choice key={s.id} name={s.code} title={<Ltr>{s.code}</Ltr>} text={s.capacity == null ? t('adm.reg.countOnly', { count: String(s.count) }) : t('adm.reg.count', { count: String(s.count), capacity: String(s.capacity) })}
                  checked={section === s.id} disabled={!fits(s)} onChange={() => setSection(s.id)} />
              ))}
              <Choice name={t('adm.reg.later')} title={t('adm.reg.later')} text={t('adm.reg.noSection')} checked={section === null} onChange={() => setSection(null)} />
            </SimpleGrid>
          </div>
        </Card>
        {fees && fees.plans.length > 0 && (
          <Card>
            <CardTitle>{t('adm.reg.plan')}</CardTitle>
            <SimpleGrid cols={{ base: 1, xs: 2 }} p="lg" role="radiogroup" aria-label={t('adm.reg.plan')}>
              {fees.plans.map((p) => (
                <Choice key={p.id} name={localized(p.name, locale)} title={localized(p.name, locale)} text={t('adm.reg.installments', { n: String(p.installments.length), date: formatDate(p.installments[0]?.due_on, locale) })} checked={plan === p.id} onChange={() => setPlan(p.id)} />
              ))}
            </SimpleGrid>
          </Card>
        )}
        <Card>
          <CardTitle>{t('adm.reg.moves')}</CardTitle>
          <SimpleGrid component="dl" cols={{ base: 1, xs: 2 }} p="lg" m={0} spacing="lg">
            <Field label={t(`idType.${d.id_type}`)}>
              <Ltr>{d.id_number}</Ltr>
            </Field>
            <Field label={t('adm.birth')}>{formatDate(d.birth_date, locale)}</Field>
            <Field label={t('adm.guardianCard')}>
              <bdi>{localized(d.guardian_name, locale)}</bdi> · {t(`relationship.${d.relationship}`)}
            </Field>
            {d.second_name && (
              <Field label={t('adm.second')}>
                <bdi>{localized(d.second_name, locale)}</bdi> · {t(`relationship.${d.second_relationship}`)}
              </Field>
            )}
            <Field label={t('adm.payer')}>
              <bdi>{localized(d.payer === 'second' ? d.second_name : d.guardian_name, locale)}</bdi>
            </Field>
            <Field label={t('adm.docs')}>{t('adm.reg.files', { n: String(a.files.length) })}</Field>
          </SimpleGrid>
        </Card>
        {a.known_guardian && a.known_guardian.children.length > 0 && (
          <Alert color="blue" variant="light" title={t('adm.known')}>
            {t('adm.knownText', { children: a.known_guardian.children.map((c) => localized(c.name, locale)).join(t('list.separator')) })}
          </Alert>
        )}
      </Stack>
      <Card>
        <CardTitle>{t('adm.reg.invoice')}</CardTitle>
        <Stack p="lg" gap="md">
          {fees ? (
            <div data-testid="registration-fees">
              {fees.lines.map((l) => (
                <Line key={localized(l.item, 'ar')} label={localized(l.item, locale)} value={sar(l.amount)} />
              ))}
              <Line label={t('apply.vat')} value={sar(fees.lines.reduce((sum, l) => sum + l.tax, 0))} />
              <Line label={t('adm.reg.yearTotal')} value={sar(fees.total)} strong />
              {first && <Line label={t('apply.firstInstallment')} value={sar(first.total)} />}
              {first && <Line label={t('adm.reg.due')} value={first.due_on < schoolDay(new Date()) ? t('adm.reg.dueNow') : formatDate(first.due_on, locale)} />}
              <Text fz="sm" c="dimmed">
                {t('adm.reg.beforeDiscount')}
              </Text>
            </div>
          ) : (
            <Text>{t('adm.reg.noFees')}</Text>
          )}
          {fees && (preview.may_issue ? <Checkbox label={t('adm.reg.issue')} checked={issue} onChange={(e) => setIssue(e.currentTarget.checked)} /> : <Text c="dimmed">{t('adm.reg.cannotIssue')}</Text>)}
          <ErrorAlert error={error} />
          {error instanceof ApiError && error.code === 'stale_version' && (
            <Button component={Link} to={`/admissions/${a.id}`} variant="default">
              {t('action.back')}
            </Button>
          )}
          <Button size="md" loading={busy} onClick={() => void submit()}>
            {t('adm.reg.do')}
          </Button>
        </Stack>
      </Card>
    </div>
  );
}

function Registered({ name, done }: { name: string; done: Done }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const problem = done.invoice_problem === 'nothing_to_bill' ? t('adm.reg.nothing') : done.invoice_problem && t('adm.reg.invoiceNot', { reason: errorText(new ApiError(409, done.invoice_problem)) });
  return (
    <Card>
      <Stack p="lg" role="status" data-testid="registered">
        <Text fw={700} fz={tokens.font.size.h2} c={tokens.color.success}>
          {t('adm.reg.done', { name, number: isolate(done.student_number) })}
        </Text>
        {done.invoices.map((i) => (
          <Text key={i.id}>{t('adm.reg.invoiceDone', { number: isolate(i.number), amount: money(i.total), date: formatDate(i.due_on, locale) })}</Text>
        ))}
        {problem && (
          <Alert color="yellow" variant="light">
            {problem}
          </Alert>
        )}
        <Group>
          <Button component={Link} to={`/students/${done.student_id}`}>
            {t('adm.openStudent')}
          </Button>
          {done.invoices[0] && (
            <Button component={Link} to={`/invoices/${done.invoices[0].id}`} variant="default">
              {t('adm.reg.openInvoice')}
            </Button>
          )}
          <Button component={Link} to="/admissions?tab=accepted" variant="subtle">
            {t('adm.title')}
          </Button>
        </Group>
      </Stack>
    </Card>
  );
}
