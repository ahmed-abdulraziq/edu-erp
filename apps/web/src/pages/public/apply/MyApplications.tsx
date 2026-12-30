import { Alert, Button, Center, Group, Loader, Stack, Text, Title } from '@mantine/core';
import { useCallback, useEffect, useState, type ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { publicSis, unwrap } from '../../../api/client';
import { ErrorAlert, errorText } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { tokens } from '../../../theme/tokens';
import { money } from '../../staff/money';
import { formatDate, isolate } from '../../staff/ui';
import { schoolDay } from '../../staff/admissions/shared';
import { ApplicationForm } from './ApplicationForm';
import { ApplyFrame, Line, moment, Panel } from './parts';
import { draftDays, sessionEnded, signed, type Applicant, type MyApplication, type PageInfo } from './session';

/** طلبات صاحب الجوال: أين وصل كل منها، وما المطلوب منه الآن. */
export function MyApplications({ slug, page, applicant, onLeave }: { slug: string; page: PageInfo; applicant: Applicant; onLeave: (why?: unknown) => void }) {
  const { t } = useTranslation();
  const [list, setList] = useState<MyApplication[]>();
  const [editing, setEditing] = useState<MyApplication | 'new' | null>(null);
  const [error, setError] = useState<unknown>();
  const [justSent, setJustSent] = useState<string>();
  const failed = useCallback(
    (e: unknown) => {
      if (sessionEnded(e)) onLeave(e);
      else setError(e);
    },
    // onLeave دالة جديدة كل رسم، ومعناها واحد
    // eslint-disable-next-line react-hooks/exhaustive-deps
    [],
  );
  const load = useCallback(() => {
    setError(undefined);
    unwrap(publicSis.GET('/apply/{slug}/applications', { params: { path: { slug } }, ...signed(applicant) })).then(setList, failed);
  }, [slug, applicant, failed]);
  useEffect(load, [load]);

  const replace = (next: MyApplication) => setList((all) => (all?.some((a) => a.id === next.id) ? all.map((a) => (a.id === next.id ? next : a)) : [next, ...(all ?? [])]));
  if (editing) {
    return (
      <ApplicationForm
        slug={slug}
        page={page}
        applicant={applicant}
        application={editing === 'new' ? undefined : editing}
        onSaved={replace}
        onEnded={onLeave}
        onClose={(sent) => {
          setEditing(null);
          setJustSent(sent);
          load();
          window.scrollTo(0, 0);
        }}
      />
    );
  }
  const leave = () => {
    void publicSis.DELETE('/apply/{slug}/session', { params: { path: { slug } }, ...signed(applicant) }).catch(() => undefined);
    onLeave();
  };
  return (
    <ApplyFrame page={page} section={t('apply.mine')}>
      <Title order={1} fz={tokens.font.size.h2}>
        {t('apply.mine')}
      </Title>
      {!!error && (
        <Alert color="red" variant="light" role="alert" title={errorText(error)}>
          <Button size="xs" variant="default" onClick={load}>
            {t('action.retry')}
          </Button>
        </Alert>
      )}
      {!list && !error && (
        <Center p="xl">
          <Loader aria-label="loading" />
        </Center>
      )}
      {list?.length === 0 && <Text c="dimmed">{t('apply.none')}</Text>}
      {list?.map((a) => (
        <ApplicationCard key={a.id} slug={slug} application={a} applicant={applicant} highlight={a.id === justSent} onChanged={replace} onGone={() => setList((all) => all?.filter((x) => x.id !== a.id))} onEdit={() => setEditing(a)} onFailed={(e) => sessionEnded(e) && onLeave(e)} />
      ))}
      {list && page.rounds.length > 0 && (
        <Button size="lg" variant={list.length ? 'default' : 'filled'} onClick={() => setEditing('new')}>
          {t(list.length ? 'apply.newForAnother' : 'apply.newFirst')}
        </Button>
      )}
      <Button variant="subtle" color="gray" onClick={leave}>
        {t('apply.signOut')}
      </Button>
    </ApplyFrame>
  );
}

const tones: Record<string, [back: string, text: string]> = {
  accepted: [tokens.color.successSoft, '#154D2A'],
  registered: [tokens.color.successSoft, '#154D2A'],
  returned: [tokens.color.warningSoft, tokens.color.warningStrong],
  waitlisted: [tokens.color.warningSoft, tokens.color.warningStrong],
  draft: [tokens.color.warningSoft, tokens.color.warningStrong],
  submitted: [tokens.color.infoSoft, tokens.color.info],
  meeting: [tokens.color.infoSoft, tokens.color.info],
};

function ApplicationCard({ slug, application: a, applicant, highlight, onChanged, onGone, onEdit, onFailed }: {
  slug: string;
  application: MyApplication;
  applicant: Applicant;
  highlight: boolean;
  onChanged: (a: MyApplication) => void;
  onGone: () => void;
  onEdit: () => void;
  onFailed: (e: unknown) => void;
}) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [asking, setAsking] = useState(false);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const name = localized(a.data.legal_name, locale);
  const path = { params: { path: { slug, id: a.id } }, ...signed(applicant) };
  const run = async (work: () => Promise<void>) => {
    setBusy(true);
    setError(undefined);
    try {
      await work();
      setAsking(false);
    } catch (e) {
      setError(e);
      onFailed(e);
    } finally {
      setBusy(false);
    }
  };
  const confirm = () => run(async () => onChanged(await unwrap(publicSis.POST('/apply/{slug}/applications/{id}/confirm', { ...path, body: { version: a.version } }))));
  const withdraw = () => run(async () => onChanged(await unwrap(publicSis.POST('/apply/{slug}/applications/{id}/withdraw', { ...path, body: { version: a.version } }))));
  const discard = () =>
    run(async () => {
      await unwrap(publicSis.DELETE('/apply/{slug}/applications/{id}', path));
      onGone();
    });

  const [back, color] = tones[a.status] ?? [tokens.color.hover, tokens.color.text];
  const title = a.status === 'meeting' && !a.meeting ? 'submitted' : a.status;
  const text = a.status === 'accepted' && a.confirmed ? t('apply.bannerText.confirmed')
    : a.status === 'meeting' && a.meeting ? [t(`apply.kind.${a.meeting.kind}`), moment(a.meeting.starts_at, locale)].join(' · ')
    : t(`apply.bannerText.${a.status}`, { name, date: formatDate(a.confirm_by, locale), days: String(draftDays) });
  // آخر ما قالته المدرسة في الخطوة التي هو فيها
  const said = a.steps.find((s) => s.message);
  const current = said && ['returned', 'meeting', 'waitlisted', 'accepted', 'declined'].includes(a.status) && said.kind === a.status ? said.message : null;
  return (
    <Stack gap="md" component="section" aria-label={name} data-testid="application">
      <Alert color="gray" radius="lg" p="md" role={highlight ? 'status' : undefined} style={{ background: back, color, border: 0 }}>
        <Title order={2} fz={20} c={color}>
          {t(`apply.banner.${title}`, { name })}
        </Title>
        <Text mt={4} c={color} lh={1.8}>
          {text}
        </Text>
        {a.meeting && (
          <Text c={color} fw={600} mt={4}>
            <bdi>{a.meeting.place}</bdi>
          </Text>
        )}
        {current && (
          <Text c={color} mt="xs" style={{ whiteSpace: 'pre-line' }}>
            <strong>{t('apply.fromSchool')}: </strong>
            <bdi>{current}</bdi>
          </Text>
        )}
      </Alert>
      {a.editable && (
        <Button size="lg" onClick={onEdit}>
          {t('apply.finish')}
        </Button>
      )}
      {a.status === 'accepted' && <Fees application={a} />}
      {a.status === 'accepted' && !a.confirmed && (
        <Button size="lg" loading={busy && !asking} onClick={() => void confirm()}>
          {t('apply.confirm')}
        </Button>
      )}
      <ErrorAlert error={error} />
      {!['registered', 'declined', 'withdrawn'].includes(a.status) &&
        (asking ? (
          <Alert color="red" variant="light" role="alertdialog" aria-label={t(a.status === 'draft' ? 'apply.discard' : 'apply.withdraw')}>
            <Text>{t(a.status === 'draft' ? 'apply.discardAsk' : 'apply.withdrawAsk')}</Text>
            <Group mt="sm">
              <Button color="red" loading={busy} onClick={() => void (a.status === 'draft' ? discard() : withdraw())}>
                {t(a.status === 'draft' ? 'apply.discard' : 'apply.withdrawYes')}
              </Button>
              <Button variant="default" disabled={busy} onClick={() => setAsking(false)}>
                {t('action.cancel')}
              </Button>
            </Group>
          </Alert>
        ) : (
          <Button size={a.status === 'accepted' ? 'lg' : 'md'} variant={a.status === 'accepted' ? 'default' : 'subtle'} color={a.status === 'accepted' ? undefined : 'gray'} onClick={() => setAsking(true)}>
            {t(a.status === 'draft' ? 'apply.discard' : a.status === 'accepted' ? 'apply.giveUp' : 'apply.withdraw')}
          </Button>
        ))}
      {a.status !== 'draft' && (
        <Panel title={t('apply.track')} hint={<>{localized(a.grade, locale)} · {a.campus && `${localized(a.campus.name, locale)} · `}{isolate(a.academic_year)}<br />{t('apply.number', { number: isolate(a.number ?? '') })}</>}>
          <ol style={{ listStyle: 'none', margin: '8px 0 0', padding: 0 }}>
            {a.steps.map((s, i) => (
              <li key={`${s.kind}-${s.at}`} style={{ display: 'flex', gap: 12, padding: '10px 0', borderTop: `1px solid ${tokens.color.divider}` }}>
                <span aria-hidden style={{ width: 12, height: 12, borderRadius: 6, marginTop: 6, flexShrink: 0, background: i === 0 ? tokens.color.primary : tokens.color.borderStrong }} />
                <div>
                  <Text fw={i === 0 ? 700 : 500}>{t(`apply.stepKind.${s.kind}`)}</Text>
                  <Text fz="sm" c="dimmed">
                    {moment(s.at, locale)}
                  </Text>
                  {s.message && s.message !== current && (
                    <Text fz="sm" style={{ whiteSpace: 'pre-line' }}>
                      <bdi>{s.message}</bdi>
                    </Text>
                  )}
                </div>
              </li>
            ))}
          </ol>
        </Panel>
      )}
    </Stack>
  );
}

function Fees({ application: a }: { application: MyApplication }): ReactNode {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const title = t('apply.fees', { year: isolate(a.academic_year) });
  if (!a.fees) return <Panel title={title} hint={t('apply.feesUnknown')} />;
  const sar = (amount: number) => t('money.sar', { amount: money(amount) });
  const plan = a.fees.plans.find((p) => p.is_default) ?? a.fees.plans[0];
  const first = plan?.installments[0];
  return (
    <Panel title={title} hint={t('apply.feesNote')}>
      <div style={{ marginTop: 8 }} data-testid="application-fees">
        {a.fees.lines.map((l) => (
          <Line key={localized(l.item, 'ar')} label={localized(l.item, locale)} value={sar(l.amount)} />
        ))}
        <Line label={t('apply.vat')} value={sar(a.fees.lines.reduce((sum, l) => sum + l.tax, 0))} />
        <Line label={t('apply.total')} value={sar(a.fees.total)} strong />
        {first && plan.installments.length > 1 && <Line label={t('apply.firstInstallment')} value={`${sar(first.total)} · ${first.due_on < schoolDay(new Date()) ? t('apply.dueNow') : formatDate(first.due_on, locale)}`} />}
      </div>
    </Panel>
  );
}
