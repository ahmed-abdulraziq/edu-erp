import { Anchor, Box, Button, Group, NumberInput, SimpleGrid, Stack, Table, Text, Title } from '@mantine/core';
import { useDebouncedValue } from '@mantine/hooks';
import { useEffect, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';
import { ApiError, publicCore, unwrap, type CoreModel } from '../../api/client';
import { ErrorAlert, useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { tokens } from '../../theme/tokens';
import { money } from '../staff/money';
import { Card } from '../staff/ui';
import { PublicHeader } from './PublicHeader';

const topics = ['fees', 'attendance', 'results', 'admissions', 'messages', 'groups'] as const;
const round2 = (n: number) => Math.round(n * 100) / 100;

/** ما يفعله النظام وسعره، لمن لم يسجّل بعد. الأسعار والمزايا من الخطط المنشورة نفسها، فلا يختلف المعلن عن العقد. */
export function PlansPage() {
  const { t } = useTranslation();
  const signup = useLoad(
    () =>
      unwrap(publicCore.GET('/signup')).catch((e: unknown) => {
        if (e instanceof ApiError && e.status === 404) return null; // التسجيل الذاتي لم يُفتح
        throw e;
      }),
    [],
  );
  return (
    <Box mih="100vh">
      <PublicHeader />
      <Stack component="main" maw={1080} mx="auto" px="lg" py={48} gap={56}>
        <Stack gap="md" maw={680}>
          <Title order={1} fz={36} lh={1.35}>
            {t('plans.title')}
          </Title>
          <Text fz="lg" c="dimmed" lh={1.8}>
            {t('plans.subtitle')}
          </Text>
          {signup.data && (
            <Group gap="md">
              <Button component={Link} to="/signup" size="md">
                {t('plans.try')}
              </Button>
              <Text fz="sm" c="dimmed">
                {t('plans.tryHint', { days: String(signup.data.trial_days), students: String(signup.data.trial_students) })}
              </Text>
            </Group>
          )}
          {signup.data === null && <Text>{t('signup.closedText')}</Text>}
        </Stack>
        <SimpleGrid cols={{ base: 1, xs: 2, md: 3 }} spacing={32} verticalSpacing={32}>
          {topics.map((topic) => (
            <div key={topic}>
              <Title order={2} fz="md">
                {t(`plans.topic.${topic}`)}
              </Title>
              <Text fz="sm" lh={1.8} mt={4}>
                {t(`plans.topic.${topic}.text`)}
              </Text>
            </div>
          ))}
        </SimpleGrid>
        <Prices />
        <Group component="footer" gap="lg" pt="md" style={{ borderTop: `1px solid ${tokens.color.border}` }}>
          {(['terms', 'privacy'] as const).map((kind) => (
            <Anchor key={kind} component={Link} to={`/${kind}`} fz="sm">
              {t(`legal.${kind}`)}
            </Anchor>
          ))}
        </Group>
      </Stack>
    </Box>
  );
}

function Prices() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [students, setStudents] = useState<number | string>(400);
  const [asked] = useDebouncedValue(Math.round(Number(students)), 300);
  const [plans, setPlans] = useState<{ students: number; list: CoreModel<'PublicPlan'>[] }>();
  const [error, setError] = useState<unknown>();
  const valid = asked >= 1 && asked <= 20_000;
  useEffect(() => {
    if (!valid) return;
    let live = true;
    unwrap(publicCore.GET('/plans', { params: { query: { students: asked } } })).then(
      (list) => live && (setPlans({ students: asked, list: [...list].reverse() }), setError(undefined)),
      (e: unknown) => live && setError(e),
    );
    return () => {
      live = false;
    };
  }, [asked, valid]);
  const has = (plan: CoreModel<'PublicPlan'>, code: string) => plan.features.some((f) => f.code === code);
  const missing = (code: string) => (plans?.list ?? []).filter((p) => !has(p, code)).length;
  // ما في الخطتين أولًا، ثم ما تزيد به المتكاملة
  const features = [...new Map((plans?.list ?? []).flatMap((p) => p.features).map((f) => [f.code, f])).values()].sort((a, b) => missing(a.code) - missing(b.code));
  return (
    <Stack gap="lg" component="section">
      <Group justify="space-between" align="flex-end" gap="lg">
        <div>
          <Title order={2}>{t('plans.price')}</Title>
          <Text c="dimmed" mt={4}>
            {t('plans.priceText')}
          </Text>
        </div>
        <NumberInput label={t('plans.students')} value={students} onChange={setStudents} min={1} max={20_000} allowDecimal={false} thousandSeparator="," w={180} />
      </Group>
      <ErrorAlert error={error} />
      {plans && (
        <Card>
          <Box style={{ overflowX: 'auto' }}>
            <Table verticalSpacing="sm" horizontalSpacing="sm">
              <Table.Thead>
                <Table.Tr>
                  <Table.Th scope="col">
                    <Text fz="sm" c="dimmed">
                      {t('plans.forStudents', { students: money(plans.students) })}
                    </Text>
                  </Table.Th>
                  {plans.list.map((p) => (
                    <Table.Th key={p.plan} scope="col" data-testid={`plan-${p.plan}`}>
                      <Text fw={700}>{localized(p.name, locale)}</Text>
                      <Text fz={tokens.font.size.h1} fw={700} lh={1.4}>
                        {money(p.net)}
                      </Text>
                      <Text fz="sm" c="dimmed" fw={400}>
                        {t('subscribe.perYear')}
                      </Text>
                      <Text fz="sm" c="dimmed" fw={400}>
                        {p.net === p.minimum ? t('plans.minimum') : t('subscribe.perStudent', { price: money(round2(p.net / plans.students)) })}
                      </Text>
                    </Table.Th>
                  ))}
                </Table.Tr>
              </Table.Thead>
              <Table.Tbody>
                {features.map((f) => (
                  <Table.Tr key={f.code}>
                    <Table.Th scope="row" fw={400}>
                      {localized(f.name, locale)}
                    </Table.Th>
                    {plans.list.map((p) => (
                      <Table.Td key={p.plan} c={has(p, f.code) ? tokens.color.success : 'dimmed'}>
                        {t(has(p, f.code) ? 'plans.yes' : 'plans.no')}
                      </Table.Td>
                    ))}
                  </Table.Tr>
                ))}
              </Table.Tbody>
            </Table>
          </Box>
        </Card>
      )}
      <Stack gap={4}>
        {['vat', 'term', 'sms', 'group'].map((note) => (
          <Text key={note} fz="sm" c="dimmed" lh={1.8}>
            {t(`plans.note.${note}`)}
          </Text>
        ))}
      </Stack>
    </Stack>
  );
}
