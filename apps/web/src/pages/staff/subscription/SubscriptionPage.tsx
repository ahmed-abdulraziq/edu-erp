import { Alert, Button, Grid, Group, Modal, NumberInput, Progress, SegmentedControl, Select, Stack, Table, Text } from '@mantine/core';
import { useCallback, useEffect, useState, type ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { useSearchParams } from 'react-router';
import { ApiError, staffApi, unwrap, type CoreModel } from '../../../api/client';
import { sessions } from '../../../auth/session';
import { ErrorAlert, LoadState, useLoad } from '../../../components/common';
import { openFile } from '../../../components/download';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { tokens } from '../../../theme/tokens';
import { daysFromNow, money } from '../money';
import { ReportTable } from '../reports/parts';
import { isGroup, useMe } from '../StaffShell';
import { Card, CardTitle, formatDate, Ltr, PageHeader } from '../ui';
import { isOpen, StartGuideCard, useGuide } from '../StartGuide';
import { ExportCard } from './ExportCard';
import { JustSubscribed, refreshSession, Subscribe } from './Subscribe';
import { BillReason, BillStatus, dayBefore, PayModal, Row, StageBadge, unpaid, type Bill, type Subscription } from './shared';

export function SubscriptionPage() {
  const { t } = useTranslation();
  const group = isGroup(useMe());
  const loaded = useLoad(
    () =>
      unwrap(staffApi.core.GET('/subscription')).catch((e: unknown) => {
        if (group && e instanceof ApiError && e.status === 404) return null;
        throw e;
      }),
    [group],
  );
  return (
    <LoadState loaded={loaded}>
      {(data) =>
        data ? (
          data.covered_by ? (
            <CoveredSchool view={data} group={data.covered_by} />
          ) : (
            <Page first={data} group={group} />
          )
        ) : (
          <>
            <PageHeader title={t('nav.groupContract')} />
            <Card p="lg">
              <Text c="dimmed">{t('sub.group.none')}</Text>
            </Card>
          </>
        )
      }
    </LoadState>
  );
}

/** مدرسة يغطيها عقد مجموعتها: الخطة والمدة والاستعمال، والفواتير عند المجموعة. */
function CoveredSchool({ view, group }: { view: Subscription; group: CoreModel<'Payer'> }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const manage = useMe().permissions.includes('core.billing.manage');
  return (
    <>
      <PageHeader title={t('sub.title')} subtitle={t('sub.planOf', { plan: localized(view.plan_name, locale) })} actions={<StageBadge state={view.stage.state} />} />
      <Alert variant="light" color="blue" title={t('sub.covered.title', { group: localized(group.name, locale) })}>
        {t(['read_only', 'suspended', 'cancelled'].includes(view.stage.state) ? 'sub.covered.stopped' : 'sub.covered.text')}
      </Alert>
      <Grid gap="lg">
        <Grid.Col span={{ base: 12, md: 8 }}>
          <Usage view={view} />
        </Grid.Col>
        <Grid.Col span={{ base: 12, md: 4 }}>{manage && <ExportCard title={t('sub.export.title')} hint={t('sub.export.hint')} />}</Grid.Col>
      </Grid>
    </>
  );
}

/** نصيب كل مدرسة من عقد المجموعة، وما كانت تدفعه وحدها. */
function Shares({ schools }: { schools: Subscription['schools'] }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const sum = (of: 'students' | 'enrolled' | 'share' | 'alone') => schools.reduce((n, s) => n + (s[of] ?? 0), 0);
  const people = (n: number | null) => (n === null ? '—' : n.toLocaleString('en-US'));
  return (
    <Card>
      <CardTitle>{t('sub.group.schools')}</CardTitle>
      <ReportTable<Subscription['schools'][number]>
        rows={schools}
        keyOf={(s) => s.tenant_id}
        empty={t('sub.group.noSchools')}
        columns={[
          { title: t('ops.col.school'), cell: (s) => localized(s.name, locale), total: t('group.total') },
          { title: t('ops.group.students'), cell: (s) => people(s.students), total: people(sum('students')) },
          { title: t('sub.group.enrolled'), cell: (s) => people(s.enrolled), total: people(sum('enrolled')) },
          { title: t('ops.group.share'), cell: (s) => money(s.share), total: money(sum('share')) },
          { title: t('ops.group.alone'), cell: (s) => money(s.alone), total: money(sum('alone')) },
        ]}
      />
      <Text fz="xs" c="dimmed" p="lg" pt="sm">
        {t('sub.group.note')}
      </Text>
    </Card>
  );
}

function Page({ first, group }: { first: Subscription; group: boolean }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const manage = useMe().permissions.includes('core.billing.manage');
  const [view, setView] = useState(first);
  const [paying, setPaying] = useState<Bill>();
  const [params] = useSearchParams();
  // دفعته هذه بدأت اشتراكه: رسالة واحدة تقول الأمرين
  const justPaid = view.contracted && params.get('payment') === 'paid' && daysFromNow(view.period_start, locale).days >= -1;
  return (
    <>
      <PageHeader
        title={t(group ? 'nav.groupContract' : 'sub.title')}
        subtitle={`${t('sub.planOf', { plan: localized(view.plan_name, locale) })} · ${t('sub.period', { from: formatDate(view.period_start, locale), to: formatDate(dayBefore(view.period_end), locale) })}`}
        actions={<StageBadge state={view.stage.state} />}
      />
      {view.contracted && !group && <Started view={view} justPaid={justPaid} />}
      {!justPaid && <PaymentReturn contracted={view.contracted} />}
      {view.contracted ? <StageNotice view={view} onPay={manage ? setPaying : undefined} /> : !group && <NotYet view={view} manage={manage} />}
      <Grid gap="lg">
        <Grid.Col span={{ base: 12, md: 8 }}>
          <Stack gap="lg">
            {group && <Shares schools={view.schools} />}
            {(view.contracted || view.invoices.length > 0) && <Bills view={view} onPay={manage ? setPaying : undefined} />}
            <Usage view={view} />
          </Stack>
        </Grid.Col>
        <Grid.Col span={{ base: 12, md: 4 }}>
          <Stack gap="lg">
            {view.contracted && <CardOnFile view={view} manage={manage} onChanged={setView} />}
            {view.next && <NextYear view={view} next={view.next} manage={manage} onChanged={setView} />}
            {manage && !group && view.stage.state !== 'trial' && <ExportCard title={t('sub.export.title')} hint={t('sub.export.hint')} />}
          </Stack>
        </Grid.Col>
      </Grid>
      {paying && <PayModal bill={paying} card={view.online_payment} onClose={() => setPaying(undefined)} />}
    </>
  );
}

/** العودة من صفحة البوابة: النتيجة كما قالتها البوابة لخادمنا، لا كما في العنوان وحده؛ الفاتورة أدناه هي الحقيقة. */
function PaymentReturn({ contracted }: { contracted: boolean }) {
  const { t } = useTranslation();
  const [params] = useSearchParams();
  const outcome = params.get('payment');
  // دُفع طلب الاشتراك ولم يصل العقد بعد: الصفحة تسأل، ولا تقول «وصلت» وتحتها نموذج الدفع
  const waiting = outcome === 'paid' && !contracted;
  useEffect(() => {
    if (!waiting) return;
    const timer = setInterval(async () => {
      const { data } = await staffApi.core.GET('/subscription').catch(() => ({ data: undefined }));
      if (data?.contracted) refreshSession();
    }, 2000);
    return () => clearInterval(timer);
  }, [waiting]);
  if (outcome !== 'paid' && outcome !== 'failed' && outcome !== 'pending') return null;
  return (
    <Alert variant="light" color={outcome === 'paid' ? 'teal' : outcome === 'failed' ? 'red' : 'yellow'} role="status">
      {t(`sub.return.${outcome}`)}
    </Alert>
  );
}

/** بعد الدفع: من التجربة إلى العمل. القائمة تبقى حتى تكتمل أو يخفيها، ومن لم يمر بتجربة لا يراها. */
function Started({ view, justPaid }: { view: Subscription; justPaid: boolean }) {
  const { locale } = useLocale();
  const guide = useGuide();
  const moving = !!guide.data?.trial;
  const { reload } = guide;
  useEffect(() => {
    if (!moving) return;
    const timer = setTimeout(reload, 1500);
    return () => clearTimeout(timer);
  }, [moving, reload, guide.data]);
  if (guide.loading && guide.data === undefined) return null; // لا نقول «حُذفت» قبل أن نعرف
  return (
    <>
      {(moving || justPaid) && <JustSubscribed plan={localized(view.plan_name, locale)} until={formatDate(dayBefore(view.period_end), locale)} moving={moving} />}
      {!moving && isOpen(guide.data) && <StartGuideCard guide={guide.data} onClosed={reload} />}
    </>
  );
}

/** بلا عقد بعد: تجربة قائمة أو انتهت، أو مدرسة خرجت من مجموعتها. من يملك الدفع يشترك من هنا. */
function NotYet({ view, manage }: { view: Subscription; manage: boolean }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const started = useCallback(() => refreshSession('/subscription?payment=paid'), []);
  const running = view.stage.state === 'trial';
  const left = view.left_group;
  return (
    <>
      <Alert variant="light" color={running ? 'blue' : 'orange'} role="status">
        <Text fz="sm">
          <Text span fw={700} fz="sm">
            {left ? t('sub.left.title') : running ? t('sub.trial.title', { date: view.stage.until ? formatDate(dayBefore(view.stage.until), locale) : '' }) : t('trial.over')}
          </Text>{' '}
          {left && view.stage.state === 'grace' ? t('sub.left.text', { date: formatDate(view.stage.until, locale) }) : t(running ? 'trial.text' : 'trial.overText')}
        </Text>
      </Alert>
      {manage && <Subscribe onStarted={started} />}
    </>
  );
}

function StageNotice({ view, onPay }: { view: Subscription; onPay?: (bill: Bill) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const { stage } = view;
  const [due] = unpaid(view.invoices);
  const until = stage.until ? formatDate(stage.until, locale) : '';
  const pay = onPay && due && (
    <Button onClick={() => onPay(due)}>{t('sub.pay.now', { amount: money(due.outstanding) })}</Button>
  );
  const notice = (color: string, title: string, text: string, action?: ReactNode) => (
    <Alert variant="light" color={color} role="status">
      <Group justify="space-between" wrap="wrap" gap="md">
        <Text fz="sm" flex={1} miw={240}>
          <Text span fw={700} fz="sm">
            {title}
          </Text>{' '}
          {text}
        </Text>
        {action}
      </Group>
    </Alert>
  );
  const why = stage.reason === 'ended' ? t('sub.ended', { date: formatDate(stage.since, locale) }) : due ? t('sub.late', { since: daysFromNow(due.due_on, locale).text }) : '';
  if (stage.hold_until && stage.state !== 'active') return notice('yellow', why, t('sub.held', { date: formatDate(stage.hold_until, locale) }), pay);
  if (stage.state === 'grace') return notice('yellow', why, t('sub.grace', { date: until }), pay);
  if (stage.state === 'read_only') return notice('orange', why, t('sub.readOnly', { date: until }), pay);
  return null;
}

function Bills({ view, onPay }: { view: Subscription; onPay?: (bill: Bill) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [error, setError] = useState<unknown>();
  const pdf = (id: string, number: string, note?: string) =>
    openFile(
      unwrap(staffApi.core.GET('/subscription/invoices/{id}/pdf', { params: { path: { id }, query: { note } }, parseAs: 'blob' })) as unknown as Promise<Blob>,
      `${number}.pdf`,
    ).catch(setError);
  return (
    <Card>
      <CardTitle>{t('sub.bills.title')}</CardTitle>
      <ErrorAlert error={error} />
      {view.invoices.length === 0 ? (
        <Text p="lg" c="dimmed">
          {t('sub.bills.empty')}
        </Text>
      ) : (
        <Table.ScrollContainer minWidth={640}>
          <Table verticalSpacing="sm" horizontalSpacing="md" data-testid="bills">
            <Table.Thead bg={tokens.color.surfaceMuted}>
              <Table.Tr>
                <Table.Th>{t('sub.col.number')}</Table.Th>
                <Table.Th>{t('sub.col.for')}</Table.Th>
                <Table.Th>{t('sub.col.total')}</Table.Th>
                <Table.Th>{t('sub.col.status')}</Table.Th>
                <Table.Th />
              </Table.Tr>
            </Table.Thead>
            <Table.Tbody>
              {view.invoices.map((b) => (
                <Table.Tr key={b.id}>
                  <Table.Td style={{ whiteSpace: 'nowrap' }}>
                    <Ltr>{b.number}</Ltr>
                    <Text fz="xs" c="dimmed">
                      {formatDate(b.issued_on, locale)}
                    </Text>
                    {b.credit_notes.map((n) => (
                      <Button key={n.id} variant="subtle" size="compact-xs" px={0} onClick={() => pdf(b.id, n.number, n.id)}>
                        {t('sub.bill.note', { number: n.number, amount: money(n.total) })}
                      </Button>
                    ))}
                  </Table.Td>
                  <Table.Td>
                    <BillReason bill={b} />
                  </Table.Td>
                  <Table.Td>{money(b.total)}</Table.Td>
                  <Table.Td>
                    <BillStatus bill={b} />
                  </Table.Td>
                  <Table.Td>
                    <Group gap="xs" justify="flex-end" wrap="nowrap">
                      {onPay && b.outstanding > 0 && (
                        <Button size="sm" onClick={() => onPay(b)}>
                          {t('sub.pay.short')}
                        </Button>
                      )}
                      <Button size="sm" variant="default" onClick={() => pdf(b.id, b.number)} aria-label={t('sub.bill.open', { number: b.number })}>
                        PDF
                      </Button>
                    </Group>
                  </Table.Td>
                </Table.Tr>
              ))}
            </Table.Tbody>
          </Table>
        </Table.ScrollContainer>
      )}
    </Card>
  );
}

function Usage({ view }: { view: Subscription }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const meter = (label: string, m: CoreModel<'UsageMeter'>) => {
    const share = m.included > 0 ? Math.min(100, (m.used / m.included) * 100) : 0;
    return (
      <div>
        <Row label={label} value={t('sub.usage.of', { used: m.used.toLocaleString('en-US'), included: m.included.toLocaleString('en-US') })} />
        <Progress value={share} color={m.used > m.included ? 'orange' : 'brand'} aria-label={label} />
      </div>
    );
  };
  return (
    <Card>
      <CardTitle>{t('sub.usage.title')}</CardTitle>
      <Stack p="lg" gap="md">
        {meter(t('sub.usage.students'), view.student_usage)}
        {meter(t('sub.usage.messages'), view.messages)}
        <Text fz="xs" c="dimmed" lh={1.7}>
          {t(view.contracted || view.left_group ? 'sub.usage.never' : 'sub.usage.trial')} {view.contracted && (view.counted_on ? t('sub.usage.counted', { date: formatDate(view.counted_on, locale) }) : t('sub.usage.count', { date: formatDate(countDay(view.period_start), locale) }))}
        </Text>
      </Stack>
    </Card>
  );
}

/** يوم العد: بعد 45 يومًا من بداية الفترة، كما في الخادم. */
function countDay(start: string): string {
  const day = new Date(`${start}T00:00:00Z`);
  day.setUTCDate(day.getUTCDate() + 45);
  return day.toISOString().slice(0, 10);
}

interface Changes {
  view: Subscription;
  manage: boolean;
  onChanged: (view: Subscription) => void;
}

function CardOnFile({ view, manage, onChanged }: Changes) {
  const { t } = useTranslation();
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const remove = async () => {
    setBusy(true);
    setError(undefined);
    try {
      await unwrap(staffApi.core.DELETE('/subscription/card'));
      onChanged({ ...view, card: null });
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  return (
    <Card>
      <CardTitle>{t('sub.card.title')}</CardTitle>
      <Stack p="lg" gap="sm">
        {view.card ? (
          <>
            <div>
              <Row label={t('sub.card.saved')} value={t('sub.card.ending', { brand: t(`sub.brand.${view.card.brand}`, { defaultValue: view.card.brand }), last: view.card.last_four })} />
              <Row label={t('sub.card.auto')} value={t('sub.card.onDue')} />
            </div>
            <ErrorAlert error={error} />
            {manage && (
              <Button variant="default" loading={busy} onClick={remove}>
                {t('sub.card.remove')}
              </Button>
            )}
          </>
        ) : (
          <Text fz="sm" c="dimmed" lh={1.7}>
            {t(view.online_payment ? 'sub.card.none' : 'sub.card.transfer')}
          </Text>
        )}
      </Stack>
    </Card>
  );
}

function NextYear({ view, next, manage, onChanged }: Changes & { next: CoreModel<'NextYear'> }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [editing, setEditing] = useState(false);
  return (
    <Card>
      <CardTitle>{t('sub.next.title')}</CardTitle>
      <Stack p="lg" gap="sm">
        {next.renews ? (
          <div>
            <Row label={t('sub.next.starts')} value={formatDate(next.on, locale)} />
            <Row label={t('sub.next.plan')} value={localized(next.plan_name, locale)} />
            <Row label={t('sub.next.students')} value={next.students.toLocaleString('en-US')} />
            {next.discount_percent > 0 && <Row label={t('sub.next.discount')} value={`${next.discount_percent}%`} />}
            <Row label={t('sub.next.price')} value={t('money.sar', { amount: money(next.net) })} strong />
          </div>
        ) : (
          <Text fz="sm" lh={1.7}>
            {t('sub.next.stops', { date: formatDate(dayBefore(next.on), locale) })}
          </Text>
        )}
        {manage && (
          <Button variant="default" onClick={() => setEditing(true)}>
            {t('sub.next.change')}
          </Button>
        )}
        {manage && view.plan === 'sis-essentials' && view.stage.state === 'active' && view.contracted && <Upgrade onChanged={onChanged} />}
      </Stack>
      {editing && <NextYearModal next={next} onClose={() => setEditing(false)} onChanged={onChanged} />}
    </Card>
  );
}

function NextYearModal({ next, onClose, onChanged }: { next: CoreModel<'NextYear'>; onClose: () => void; onChanged: (view: Subscription) => void }) {
  const { t } = useTranslation();
  const [renew, setRenew] = useState(next.renews);
  const [plan, setPlan] = useState(next.plan);
  const [students, setStudents] = useState<number | string>(next.students);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const save = async () => {
    setBusy(true);
    setError(undefined);
    try {
      onChanged(await unwrap(staffApi.core.PUT('/subscription/renewal', { body: renew ? { renew, plan, students: Number(students) } : { renew, plan: null, students: null } })));
      onClose();
    } catch (e) {
      setError(e);
      setBusy(false);
    }
  };
  return (
    <Modal opened onClose={onClose} title={t('sub.next.title')} centered>
      <Stack>
        <SegmentedControl
          value={renew ? 'yes' : 'no'}
          onChange={(v) => setRenew(v === 'yes')}
          data={[
            { value: 'yes', label: t('sub.next.renew') },
            { value: 'no', label: t('sub.next.stop') },
          ]}
        />
        {renew ? (
          <>
            <Select
              label={t('sub.next.plan')}
              value={plan}
              allowDeselect={false}
              onChange={(v) => v && setPlan(v)}
              data={['sis-essentials', 'sis-complete'].map((code) => ({ value: code, label: t(`plan.${code}`) }))}
            />
            <NumberInput label={t('sub.next.students')} description={t('sub.next.studentsHint')} value={students} onChange={setStudents} min={1} max={100000} allowDecimal={false} thousandSeparator="," />
          </>
        ) : (
          <Text fz="sm" lh={1.7}>
            {t('sub.next.stopHint')}
          </Text>
        )}
        {next.invoiced && (
          <Text fz="sm" c="dimmed" lh={1.7}>
            {t('sub.next.invoiced')}
          </Text>
        )}
        <ErrorAlert error={error} />
        <Button loading={busy} disabled={renew && !(Number(students) >= 1)} color={renew ? undefined : 'red'} onClick={save}>
          {t(renew ? 'action.save' : 'sub.next.confirmStop')}
        </Button>
      </Stack>
    </Modal>
  );
}

function Upgrade({ onChanged }: { onChanged: (view: Subscription) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [offer, setOffer] = useState<CoreModel<'UpgradeOffer'>>();
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const run = async (work: () => Promise<void>) => {
    setBusy(true);
    setError(undefined);
    try {
      await work();
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  const ask = () => run(async () => setOffer(await unwrap(staffApi.core.GET('/subscription/upgrade', { params: { query: { plan: 'sis-complete' } } }))));
  const accept = () =>
    run(async () => {
      onChanged(await unwrap(staffApi.core.POST('/subscription/upgrade', { body: { plan: 'sis-complete' } })));
      setOffer(undefined);
      // مزايا الخطة في رمز الدخول: يُجدَّد الآن لتظهر صفحاتها في القائمة، لا بعد عشر دقائق
      const tokens = sessions.get('staff');
      if (tokens?.refreshToken) {
        sessions.set('staff', { ...tokens, expiresAt: 0 });
        window.location.reload();
      }
    });
  return (
    <>
      <Button variant="light" loading={busy && !offer} onClick={ask}>
        {t('sub.upgrade.ask')}
      </Button>
      {!offer && <ErrorAlert error={error} />}
      {offer && (
        <Modal opened onClose={() => setOffer(undefined)} title={t('sub.upgrade.title', { plan: localized(offer.name, locale) })} centered>
          <Stack>
            <Text fz="sm" lh={1.7}>
              {t('sub.upgrade.text')}
            </Text>
            <div>
              <Row label={t('sub.upgrade.months')} value={String(offer.months_left)} />
              <Row label={t('sub.upgrade.net')} value={money(offer.net)} />
              <Row label={t('sub.upgrade.tax')} value={money(offer.tax)} />
              <Row label={t('sub.upgrade.total')} value={t('money.sar', { amount: money(offer.total) })} strong />
            </div>
            <ErrorAlert error={error} />
            <Button loading={busy} onClick={accept}>
              {t('sub.upgrade.accept')}
            </Button>
          </Stack>
        </Modal>
      )}
    </>
  );
}
