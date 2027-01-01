import { Alert, Button, Checkbox, Grid, Group, NumberInput, Radio, SegmentedControl, SimpleGrid, Stack, Text, TextInput, Title } from '@mantine/core';
import { useDebouncedValue } from '@mantine/hooks';
import { useEffect, useState } from 'react';
import { Trans, useTranslation } from 'react-i18next';
import { ApiError, staffApi, unwrap, type CoreModel } from '../../../api/client';
import { sessions } from '../../../auth/session';
import { ErrorAlert, LoadState, useLoad } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { tokens } from '../../../theme/tokens';
import { legalLinks } from '../../public/legal';
import { money, round2 } from '../money';
import { useGuide, type Guide } from '../StartGuide';
import { Card, CardTitle, formatDate, isolate } from '../ui';
import { Row, SadadCopy, sadadText } from './shared';

type OrderPage = CoreModel<'OrderPage'>;
type Order = NonNullable<OrderPage['order']>;
type Details = CoreModel<'PartyDetails'>;

const askEvery = 5000;

/** الاشتراك من داخل المنتج: الخطة والعدد والسعر أمامه، ثم البطاقة أو رقم سداد. لا يبدأ شيء قبل وصول المال. */
export function Subscribe({ onStarted }: { onStarted: () => void }) {
  const { t } = useTranslation();
  const page = useLoad(() => unwrap(staffApi.core.GET('/subscription/order')), []);
  const guide = useGuide();
  const [saved, setSaved] = useState<OrderPage>();
  const [changing, setChanging] = useState(false);
  return (
    <LoadState loaded={page}>
      {(first) => {
        const now = saved ?? first;
        if (now.obstacle)
          return (
            <Alert variant="light" color="blue" role="status">
              {t('subscribe.contact')}
            </Alert>
          );
        return now.order && !changing ? (
          <Placed order={now.order} guide={guide.data} onChange={() => setChanging(true)} onStarted={onStarted} />
        ) : (
          <Choose page={now} guide={guide.data} onPlaced={(p) => (setSaved(p), setChanging(false))} />
        );
      }}
    </LoadState>
  );
}

const blank: Details = { name: '', vat_number: null, commercial_registration: '', street: '', building_number: '', district: '', city: '', postal_zone: '' };
const patterns: Partial<Record<keyof Details, RegExp>> = { commercial_registration: /^\d{10}$/, vat_number: /^(3\d{13}3)?$/, building_number: /^\d{4}$/, postal_zone: /^\d{5}$/ };
const codes = new Set<keyof Details>(['commercial_registration', 'vat_number', 'building_number', 'postal_zone']);
const order = ['name', 'commercial_registration', 'vat_number', 'street', 'building_number', 'district', 'city', 'postal_zone'] as const;

function Choose({ page, guide, onPlaced }: { page: OrderPage; guide?: Guide | null; onPlaced: (p: OrderPage) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [plan, setPlan] = useState(page.order?.plan ?? 'sis-complete');
  const [students, setStudents] = useState<number | string>(page.order?.students ?? Math.max(page.expected ?? 0, page.enrolled, 1));
  const [years, setYears] = useState(String(page.order?.term_years ?? 1));
  const [installments, setInstallments] = useState(String(page.order?.installments ?? 1));
  const [details, setDetails] = useState<Details>(page.details ?? { ...blank, commercial_registration: page.registration ?? '', name: page.school_name ?? '' });
  const [save, setSave] = useState(true);
  const [busy, setBusy] = useState<'card' | 'sadad'>();
  const [error, setError] = useState<unknown>();
  const count = Number(students);
  const [asked] = useDebouncedValue(count, 300);
  const offers = useLoad(
    () => (asked >= 1 && asked <= 20000 ? unwrap(staffApi.core.GET('/subscription/offers', { params: { query: { students: asked, term_years: Number(years), installments: Number(installments) } } })) : Promise.resolve([])),
    [asked, years, installments],
  );
  const chosen = offers.data?.find((o) => o.plan === plan);
  const [now, later] = chosen?.quote.invoices ?? [];
  const fields = error instanceof ApiError ? error.fields : {};
  const wrong = (key: keyof Details) => (!!details[key] && patterns[key] && !patterns[key].test(details[key])) || !!fields[key];
  const complete = order.every((k) => (k === 'vat_number' || (details[k] ?? '').trim() !== '') && !wrong(k));
  const ready = complete && !!now && asked === count && !offers.loading;

  const place = async (way: 'card' | 'sadad') => {
    setBusy(way);
    setError(undefined);
    try {
      await unwrap(staffApi.core.PUT('/subscription/details', { body: { ...details, vat_number: details.vat_number?.trim() || null } }));
      const placed = await unwrap(
        staffApi.core.POST('/subscription/order', { body: { plan, students: count, term_years: Number(years), installments: Number(installments), terms_version: page.terms_version } }),
      );
      if (way === 'card') window.location.assign((await unwrap(staffApi.core.POST('/subscription/order/card', { body: { save_card: save } }))).url);
      else onPlaced(placed);
    } catch (e) {
      setError(e);
      setBusy(undefined);
    }
  };

  return (
    <Grid gap="lg">
      <Grid.Col span={{ base: 12, md: 8 }}>
        <Stack gap="lg">
          <Card>
            <CardTitle>{t('subscribe.title')}</CardTitle>
            <Stack p="lg" gap="md">
              <Text fz="sm" c="dimmed">
                {t('subscribe.subtitle')}
              </Text>
              <NumberInput label={t('subscribe.students')} description={t('subscribe.studentsHint')} value={students} onChange={setStudents} min={1} max={20000} allowDecimal={false} thousandSeparator="," maw={360} error={count >= 1 && count <= 20000 ? undefined : t('signup.fix.students')} />
              <Radio.Group aria-label={t('subscribe.title')} value={plan} onChange={setPlan}>
                <SimpleGrid cols={{ base: 1, xs: 2 }}>
                  {[...(offers.data ?? [])].reverse().map((o) => (
                    <Radio.Card key={o.plan} value={o.plan} radius="md" p="md" data-testid={`offer-${o.plan}`} aria-label={localized(o.name, locale)} style={{ border: `2px solid ${plan === o.plan ? tokens.color.primary : tokens.color.border}`, background: plan === o.plan ? tokens.color.primarySoft : undefined }}>
                      <Text fw={700}>{localized(o.name, locale)}</Text>
                      <Text fz={tokens.font.size.h1} fw={700}>
                        {money(o.quote.net)}{' '}
                        <Text span fz="sm" c="dimmed" fw={400}>
                          {t('subscribe.perYear')}
                        </Text>
                      </Text>
                      <Text fz="sm" c="dimmed">
                        {t('subscribe.perStudent', { price: money(round2(o.quote.net / Math.max(asked, 1))) })}
                      </Text>
                      <Text fz="sm" mt="xs" lh={1.7}>
                        {t(`subscribe.about.${o.plan}`)}
                      </Text>
                    </Radio.Card>
                  ))}
                </SimpleGrid>
              </Radio.Group>
              <ErrorAlert error={offers.error} />
              {plan === 'sis-essentials' && (
                <Text fz="sm" c="dimmed" lh={1.7}>
                  {t('subscribe.essentials')}
                </Text>
              )}
              <Group gap="xl">
                <Choice label={t('subscribe.term')} value={years} onChange={setYears} options={['1', '2', '3'].map((v) => ({ value: v, label: t(`subscribe.term.${v}`) }))} />
                <Choice label={t('subscribe.pay')} value={installments} onChange={setInstallments} options={['1', '2'].map((v) => ({ value: v, label: t(`subscribe.pay.${v}`) }))} />
              </Group>
            </Stack>
          </Card>
          <Card>
            <CardTitle>{t('subscribe.details')}</CardTitle>
            <Stack p="lg">
              <Text fz="sm" c="dimmed">
                {t('subscribe.detailsHint')}
              </Text>
              <SimpleGrid cols={{ base: 1, xs: 2 }}>
                {order.map((key) => (
                  <TextInput
                    key={key}
                    label={t(key === 'vat_number' ? 'subscribe.vat' : key === 'name' ? 'einvoice.seller.registration_name' : `einvoice.seller.${key}`)}
                    value={details[key] ?? ''}
                    onChange={(e) => setDetails({ ...details, [key]: e.currentTarget.value })}
                    dir={codes.has(key) ? 'ltr' : undefined}
                    inputMode={codes.has(key) ? 'numeric' : undefined}
                    error={wrong(key) ? t(`einvoice.seller.${key}.error`, { defaultValue: t('error.validation') }) : undefined}
                  />
                ))}
              </SimpleGrid>
            </Stack>
          </Card>
        </Stack>
      </Grid.Col>
      <Grid.Col span={{ base: 12, md: 4 }}>
        <Stack gap="lg">
          <Card>
            <CardTitle>{t('subscribe.due')}</CardTitle>
            <Stack p="lg" gap="md">
              {chosen && now && (
                <div data-testid="due">
                  <Row label={t('subscribe.line', { plan: localized(chosen.name, locale), students: money(count) })} value={money(now.net)} />
                  <Row label={t('subscribe.tax')} value={money(now.tax)} />
                  <Row label={t('subscribe.total')} value={t('money.sar', { amount: money(now.total) })} strong />
                  {later && (
                    <Text fz="sm" c="dimmed" mt="xs">
                      {t('subscribe.later', { amount: money(later.total), date: formatDate(later.due_on, locale) })}
                    </Text>
                  )}
                </div>
              )}
              {Object.keys(fields).length === 0 && <ErrorAlert error={error} />}
              <Button size="md" loading={busy === 'card'} disabled={!ready || !!busy} onClick={() => place('card')}>
                {t('sub.pay.card')}
              </Button>
              <Checkbox checked={save} onChange={(e) => setSave(e.currentTarget.checked)} label={t('sub.pay.save')} description={t('sub.pay.saveHint')} />
              <Button size="md" variant="default" loading={busy === 'sadad'} disabled={!ready || !!busy} onClick={() => place('sadad')}>
                {t('subscribe.sadad')}
              </Button>
              <Text fz="xs" c="dimmed" lh={1.8}>
                {t('subscribe.note')} <Trans t={t} i18nKey="subscribe.agree" components={legalLinks()} />
              </Text>
            </Stack>
          </Card>
          <WhatHappens guide={guide} />
        </Stack>
      </Grid.Col>
    </Grid>
  );
}

function Choice({ label, ...props }: { label: string; value: string; onChange: (v: string) => void; options: { value: string; label: string }[] }) {
  const { options, ...rest } = props;
  return (
    <div>
      <Text fz="sm" fw={500} mb={6}>
        {label}
      </Text>
      <SegmentedControl aria-label={label} data={options} {...rest} />
    </div>
  );
}

/** ما يحدث لبياناته لحظة الدفع، بأعداده هو. */
function WhatHappens({ guide }: { guide?: Guide | null }) {
  const { t } = useTranslation();
  if (!guide?.trial) return null;
  const { invoices, payments, documents, messages } = guide.documents;
  const part = (title: string, text: string) => (
    <div>
      <Text fw={600} fz="sm">
        {title}
      </Text>
      <Text fz="sm" c="dimmed" lh={1.8}>
        {text}
      </Text>
    </div>
  );
  return (
    <Card data-testid="what-happens">
      <CardTitle>{t('subscribe.start')}</CardTitle>
      <Stack p="lg" gap="md">
        {part(t('subscribe.keeps'), t('subscribe.keepsText', { students: money(guide.students) }))}
        {part(t('subscribe.removes'), t('subscribe.removesText', { invoices: money(invoices), payments: money(payments), documents: money(documents), messages: money(messages) }))}
        {part(t('subscribe.relinks'), t('subscribe.relinksText'))}
      </Stack>
    </Card>
  );
}

/** طلب ينتظر المال. الصفحة تسأل ما دامت أمامه، ومن عاد من تطبيق بنكه يجدها تغيّرت. */
function Placed({ order: o, guide, onChange, onStarted }: { order: Order; guide?: Guide | null; onChange: () => void; onStarted: () => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [bill, setBill] = useState(o.sadad);
  const [save, setSave] = useState(true);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  useEffect(() => {
    const ask = async () => {
      if (document.hidden) return;
      const { data } = await staffApi.core.GET('/subscription/order').catch(() => ({ data: undefined }));
      if (data?.obstacle === 'contracted') onStarted();
      else if (data?.order?.sadad) setBill(data.order.sadad);
    };
    const timer = setInterval(() => void ask(), askEvery);
    document.addEventListener('visibilitychange', ask);
    return () => {
      clearInterval(timer);
      document.removeEventListener('visibilitychange', ask);
    };
  }, [onStarted]);
  const card = async () => {
    setBusy(true);
    setError(undefined);
    try {
      window.location.assign((await unwrap(staffApi.core.POST('/subscription/order/card', { body: { save_card: save } }))).url);
    } catch (e) {
      setError(e);
      setBusy(false);
    }
  };
  return (
    <Grid gap="lg">
      <Grid.Col span={{ base: 12, md: 8 }}>
        <Card data-testid="order">
          <CardTitle
            actions={
              <Button variant="default" size="sm" onClick={onChange}>
                {t('subscribe.change')}
              </Button>
            }
          >
            {t('subscribe.order', { number: isolate(o.number) })}
          </CardTitle>
          <Stack p="lg">
            <Text lh={1.8}>{t('subscribe.orderText')}</Text>
            <div>
              <Row label={t('subscribe.line', { plan: localized(o.plan_name, locale), students: money(o.students) })} value={t(`subscribe.term.${o.term_years}`)} />
              <Row label={t('subscribe.due')} value={t('money.sar', { amount: money(o.amount) })} strong />
              {bill && (
                <>
                  <Row label={t('sadad.number')} value={sadadText(bill.number)} strong />
                  {bill.biller_name && <Row label={t('sadad.biller')} value={[bill.biller_name, bill.biller_code].filter(Boolean).join(' · ')} />}
                </>
              )}
            </div>
            {bill ? (
              <ol style={{ margin: 0, paddingInlineStart: 20, lineHeight: 2, fontSize: 14 }}>
                <li>{t('sadad.step1')}</li>
                <li>{bill.biller_name ? t('sadad.step2', { biller: [bill.biller_name, bill.biller_code].filter(Boolean).join(' · ') }) : t('sadad.step2.any')}</li>
                <li>{t('sadad.step3')}</li>
              </ol>
            ) : (
              <Text fz="sm" c="dimmed">
                {t('subscribe.waiting')}
              </Text>
            )}
            <ErrorAlert error={error} />
            <Group>
              {bill && <SadadCopy number={bill.number} />}
              <Button loading={busy} onClick={card}>
                {t('sub.pay.card')}
              </Button>
            </Group>
            <Checkbox checked={save} onChange={(e) => setSave(e.currentTarget.checked)} label={t('sub.pay.save')} description={t('sub.pay.saveHint')} />
            <Text fz="xs" c="dimmed">
              {t('subscribe.orderUntil', { date: formatDate(o.valid_until, locale) })}
            </Text>
          </Stack>
        </Card>
      </Grid.Col>
      <Grid.Col span={{ base: 12, md: 4 }}>
        <WhatHappens guide={guide} />
      </Grid.Col>
    </Grid>
  );
}

/** الخطة ومزاياها في رمز الدخول: يُجدَّد قبل أن تُحمَّل الصفحة، فلا تبقى في القائمة صفحات خطة أخرى. */
export function refreshSession(to?: string) {
  const saved = sessions.get('staff');
  if (saved?.refreshToken) sessions.set('staff', { ...saved, expiresAt: 0 });
  if (to) window.location.assign(to);
  else window.location.reload();
}

/** بعد الدفع: تُحذف مستندات التجربة خلال لحظات، ثم تظهر خطوات ما قبل أول فاتورة حقيقية. */
export function JustSubscribed({ plan, until, moving }: { plan: string; until: string; moving: boolean }) {
  const { t } = useTranslation();
  return (
    <Alert variant="light" color={moving ? 'blue' : 'teal'} role="status" data-testid="just-subscribed">
      {moving ? (
        t('subscribe.moving')
      ) : (
        <>
          <Title order={2} fz={tokens.font.size.h3}>
            {t('subscribe.done')}
          </Title>
          <Text mt={4}>{t('subscribe.doneText', { plan, date: until })}</Text>
        </>
      )}
    </Alert>
  );
}
