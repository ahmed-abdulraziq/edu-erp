import { Alert, Box, Button, Center, Group, Loader, Paper, Radio, SimpleGrid, Stack, Text, Title } from '@mantine/core';
import { useEffect, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { useParams, useSearchParams } from 'react-router';
import { publicSis, unwrap, type SisModel } from '../../api/client';
import { ErrorAlert, Logo } from '../../components/common';
import { LanguageSwitch, useLocale } from '../../components/locale';
import { billerOf, SadadNumber } from '../../components/SadadNumber';
import { localized } from '../../i18n';
import { tokens } from '../../theme/tokens';
import { money } from '../staff/money';
import { formatDate, isolate } from '../staff/ui';

type Page = SisModel<'PayPage'>;

const askEvery = 3000;
const askTimes = 20;

/** صفحة الدفع من رابط الرسالة، بلا دخول. البطاقة تُكتب في صفحة البوابة لا هنا. */
export function PayPage() {
  const { token = '' } = useParams();
  const [params] = useSearchParams();
  const back = params.has('back');
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [page, setPage] = useState<Page>();
  const [error, setError] = useState<unknown>();
  const [asked, setAsked] = useState(0);
  const [busy, setBusy] = useState(false);
  const [chosen, setChosen] = useState<'now' | 'sadad'>();
  const path = { params: { path: { token } } };

  // عاد من البوابة: نسأل الخادم فيسألها، حتى تُسجَّل الدفعة أو تنقضي دقيقة
  useEffect(() => {
    let live = true;
    const load = async () => {
      try {
        const next = await unwrap(back ? publicSis.POST('/pay/{token}/refresh', path) : publicSis.GET('/pay/{token}', path));
        if (live) setPage(next);
        if (live && back) setAsked((n) => n + 1);
      } catch (e) {
        if (live) setError(e);
      }
    };
    const timer = setTimeout(load, asked === 0 ? 0 : askEvery);
    return () => {
      live = false;
      clearTimeout(timer);
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [token, back, back && page && page.outstanding > 0 && page.waiting && asked < askTimes ? asked : 'settled']);

  // عاد من تطبيق بنكه: نقرأ الصفحة ثانية، فقد وصل إشعار سداد
  useEffect(() => {
    const again = () => {
      if (!document.hidden) publicSis.GET('/pay/{token}', path).then(({ data }) => data && setPage(data), () => undefined);
    };
    document.addEventListener('visibilitychange', again);
    return () => document.removeEventListener('visibilitychange', again);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [token]);

  const sadad = async () => {
    setBusy(true);
    setError(undefined);
    try {
      const bill = await unwrap(publicSis.POST('/pay/{token}/sadad', path));
      setPage((p) => p && { ...p, sadad: bill });
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };

  const pay = async () => {
    setBusy(true);
    setError(undefined);
    try {
      window.location.assign((await unwrap(publicSis.POST('/pay/{token}/checkout', path))).url);
    } catch (e) {
      setError(e);
      setBusy(false);
    }
  };

  const payTrial = async () => {
    setBusy(true);
    setError(undefined);
    try {
      setPage(await unwrap(publicSis.POST('/pay/{token}/trial', path)));
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };

  const row = (label: string, value: string, strong = false) => (
    <Group justify="space-between" wrap="nowrap" align="baseline">
      <Text fw={strong ? 700 : 400}>{label}</Text>
      <Text fw={strong ? 700 : 600} fz={strong ? 20 : undefined} style={{ whiteSpace: 'nowrap' }}>
        {value}
      </Text>
    </Group>
  );
  const paid = page?.outstanding === 0;
  const way = page?.can_pay_sadad && (chosen === 'sadad' || !page.can_pay_online) ? 'sadad' : page?.can_pay_online ? 'now' : null;
  const waiting = back && !!page?.waiting && !paid && asked < askTimes;
  return (
    <Box mih="100vh" p="md">
      <Box style={{ display: 'flex', justifyContent: 'flex-end' }}>
        <LanguageSwitch variant="subtle" />
      </Box>
      <Center>
        <Paper component="main" withBorder radius="lg" p="lg" w="100%" maw={460} style={{ borderColor: tokens.color.border }}>
          {!page && !error && (
            <Center p="xl">
              <Loader />
            </Center>
          )}
          {!page && !!error && (
            <Stack>
              <Logo size={44} />
              <ErrorAlert error={error} />
            </Stack>
          )}
          {page && (
            <Stack>
              {page.trial && (
                <Alert color="yellow" variant="light" title={t('pay.trialTitle')} data-testid="trial-mark">
                  {t('pay.trialText')}
                </Alert>
              )}
              <Group wrap="nowrap">
                <Logo size={44} />
                <div>
                  <Title order={1} fz={tokens.font.size.h2}>
                    {localized(page.school, locale)}
                  </Title>
                  <Text fz="sm" c="dimmed">
                    {page.is_opening_balance ? t('pay.opening') : page.is_final ? t('pay.final') : t('pay.invoice', { n: String(page.installment_seq) })} · {isolate(page.number)}
                  </Text>
                </div>
              </Group>
              <div>
                <Text>{t('pay.for', { names: page.students.map((s) => localized(s, locale)).join(t('list.separator')) })}</Text>
                <Text fz="sm" c="dimmed">
                  {t('pay.due', { date: formatDate(page.due_on, locale) })} · {localized(page.due_on_hijri, locale)}
                </Text>
              </div>
              <Stack gap="xs" p="md" style={{ background: tokens.color.surfaceMuted, borderRadius: tokens.radius.sm }}>
                {row(t('pay.total'), money(page.total))}
                {page.credited > 0 && row(t('pay.credited'), money(-page.credited))}
                {page.payments.map((p) => (
                  <div key={p.receipt_number}>
                    {row(t('pay.paidOn', { date: formatDate(p.received_at, locale) }), money(-p.amount))}
                    <Text fz="xs" c="dimmed">
                      {t('pay.receipt', { number: isolate(p.receipt_number), method: t(`method.${p.method}`) })}
                    </Text>
                  </div>
                ))}
                {row(t('pay.left'), t('money.sar', { amount: money(page.outstanding) }), true)}
              </Stack>
              {paid && (
                <Alert color="teal" variant="light" role="status">
                  {t('pay.done')}
                </Alert>
              )}
              {waiting && (
                <Alert color="blue" variant="light" role="status" icon={<Loader size="xs" />}>
                  {t('pay.waiting')}
                </Alert>
              )}
              {back && !paid && !waiting && (
                <Alert color="yellow" variant="light" role="status">
                  {t('pay.notPaid')}
                </Alert>
              )}
              <ErrorAlert error={error} />
              {!paid && page.can_pay_online && page.can_pay_sadad && (
                <Radio.Group aria-label={t('pay.way')} value={way} onChange={(v) => (setError(undefined), setChosen(v as 'now' | 'sadad'))}>
                  <SimpleGrid cols={2} spacing="sm">
                    {(['now', 'sadad'] as const).map((w) => (
                      <Radio.Card key={w} value={w} radius="md" p="sm" aria-label={t(w === 'now' ? 'pay.way.now' : 'method.sadad')} style={way === w ? { border: `2px solid ${tokens.color.primary}`, background: tokens.color.surfaceMuted } : undefined}>
                        <Text fw={600}>{t(w === 'now' ? 'pay.way.now' : 'method.sadad')}</Text>
                        <Text fz="xs" c="dimmed">
                          {t(w === 'now' ? 'pay.way.nowHint' : 'pay.way.sadadHint')}
                        </Text>
                      </Radio.Card>
                    ))}
                  </SimpleGrid>
                </Radio.Group>
              )}
              {!paid && way === 'sadad' && (page.sadad ? (
                <>
                  <SadadNumber bill={page.sadad} />
                  <div>
                    <Title order={2} fz={tokens.font.size.h3}>
                      {t('sadad.how')}
                    </Title>
                    <ol style={{ margin: 0, paddingInlineStart: 20, lineHeight: 2, fontSize: 14 }}>
                      <li>{t('sadad.step1')}</li>
                      <li>{billerOf(page.sadad) ? t('sadad.step2', { biller: billerOf(page.sadad) }) : t('sadad.step2.any')}</li>
                      <li>{t('sadad.step3')}</li>
                    </ol>
                  </div>
                </>
              ) : (
                <>
                  <Text fz="sm" c="dimmed">
                    {t('sadad.intro')}
                  </Text>
                  <Button size="lg" loading={busy} onClick={sadad}>
                    {t('sadad.get')}
                  </Button>
                </>
              ))}
              {!paid && way === 'now' && (
                <>
                  <Button size="lg" loading={busy} variant={waiting ? 'default' : 'filled'} onClick={pay}>
                    {t('pay.now', { amount: money(page.outstanding) })}
                  </Button>
                  <Text fz="sm" c="dimmed" ta="center">
                    {t('pay.methods')} {t('pay.direct')}.
                  </Text>
                </>
              )}
              {!paid && page.trial && (
                <Button size="lg" loading={busy} variant={way ? 'default' : 'filled'} onClick={payTrial}>
                  {t('pay.trialPay')}
                </Button>
              )}
              {!paid && !way && !page.trial && <Text c="dimmed">{t('pay.offline')}</Text>}
            </Stack>
          )}
        </Paper>
      </Center>
    </Box>
  );
}
