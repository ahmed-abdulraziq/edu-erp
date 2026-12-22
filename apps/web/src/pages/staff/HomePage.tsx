import { Paper, SimpleGrid, Skeleton, Text, Title } from '@mantine/core';
import type { ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { ApiError, staffApi, unwrap } from '../../api/client';
import { useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { localized, type Locale } from '../../i18n';
import { tokens } from '../../theme/tokens';
import { can, useMe } from './StaffShell';

/** التاريخ بالتقويمين كما في لوحة الشاشات: الميلادي ثم الهجري (أم القرى)، بأرقام لاتينية. */
export function datesOf(date: Date, locale: Locale) {
  const tag = locale === 'ar' ? 'ar-SA' : 'en-GB';
  const gregorian = new Intl.DateTimeFormat(`${tag}-u-ca-gregory-nu-latn`, { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' }).format(date);
  const hijri = new Intl.DateTimeFormat(`${tag}-u-ca-islamic-umalqura-nu-latn`, { day: 'numeric', month: 'long', year: 'numeric' }).format(date);
  return { gregorian, hijri };
}

function Stat({ label, value, note, testId }: { label: string; value: ReactNode; note?: ReactNode; testId: string }) {
  return (
    <Paper withBorder radius="lg" p="lg" style={{ borderColor: tokens.color.border }} data-testid={testId}>
      <Text fz="sm" c="dimmed">
        {label}
      </Text>
      <Text fz={tokens.font.size.stat} fw={700} mt={6}>
        {value}
      </Text>
      {note && (
        <Text fz="sm" c="dimmed" mt={4}>
          {note}
        </Text>
      )}
    </Paper>
  );
}

const optional = async <T,>(call: Promise<T>): Promise<T | null> => {
  try {
    return await call;
  } catch (e) {
    if (e instanceof ApiError && e.status === 403) return null; // ليست في صلاحياته: لا تُعرض البطاقة
    throw e;
  }
};

export function HomePage() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const me = useMe();
  const students = useLoad(() => (can(me, 'sis.students', 'sis.student.read') ? optional(unwrap(staffApi.sis.GET('/students', { params: { query: { page_size: 1 } } }))) : Promise.resolve(null)), [me]);
  const fees = useLoad(() => (can(me, 'sis.fees', 'sis.fees.read') ? optional(unwrap(staffApi.sis.GET('/fees/settings'))) : Promise.resolve(null)), [me]);

  const now = new Date();
  const { gregorian, hijri } = datesOf(now, locale);
  const name = localized(me.display_name, locale);
  const greeting = now.getHours() < 12 ? t('greeting.morning', { name }) : t('greeting.evening', { name });

  return (
    <>
      <header>
        <Title order={1} fz={tokens.font.size.h1}>
          {greeting}
        </Title>
        <Text c="dimmed" fz="md" mt={4} data-testid="today">
          {t('staff.date', { gregorian, hijri })}
        </Text>
      </header>

      <SimpleGrid cols={{ base: 1, sm: 3 }} spacing="md">
        {students.data !== null && (
          <Stat
            testId="stat-students"
            label={t('staff.home.students')}
            value={students.loading ? <Skeleton h={34} w={60} /> : (students.data?.counts.enrolled ?? '—')}
            note={students.data?.counts.enrolled === 0 ? t('staff.home.studentsNone') : undefined}
          />
        )}
        {fees.data !== null && (
          <Stat
            testId="stat-fees"
            label={t('staff.home.fees')}
            value={fees.loading ? <Skeleton h={34} w={60} /> : fees.data?.configured ? fees.data.currency : '—'}
            note={
              fees.data?.configured
                ? t('staff.home.feesReady', { currency: fees.data.currency ?? '', cap: String(fees.data.discount_cap_percent ?? '') })
                : t('staff.home.feesPending')
            }
          />
        )}
        <Stat
          testId="stat-features"
          label={t('staff.home.subscription')}
          value={me.features.length}
          note={t('staff.home.subscriptionCount', { count: String(me.features.length) })}
        />
      </SimpleGrid>

      <Paper withBorder radius="lg" p="lg" style={{ borderColor: tokens.color.border }}>
        <Title order={2} fz={tokens.font.size.h3} mb="xs">
          {t('staff.home.next')}
        </Title>
        <Text c="dimmed">{t('staff.home.nextBody')}</Text>
      </Paper>
    </>
  );
}
