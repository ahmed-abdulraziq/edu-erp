import { Alert, Anchor, Button, Group, Paper, Progress, Skeleton, Table, Text, Title } from '@mantine/core';
import type { ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, Navigate } from 'react-router';
import { ApiError, staffApi, unwrap, type SisModel } from '../../api/client';
import { useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { tokens } from '../../theme/tokens';
import { isTeacher } from './attendance';
import { loadDay, rateOf, TeacherSections } from './AttendancePage';
import { datesOf } from './dates';
import { EInvoiceCard } from './EInvoiceCard';
import './home.css';
import { AbsenceLimitCard, loadLimits } from './AbsenceLimits';
import { GroupHome } from './group/GroupHome';
import { LateSectionsCard } from './LateSections';
import { useMethodText } from './methods';
import { daysFromNow, money, timeOf } from './money';
import { can, isGroup, useMe, wholeSchool } from './StaffShell';
import { TrialHome } from './TrialHome';
import { Card, CardTitle, formatDate, isolate, Ltr } from './ui';

function Stat({ label, value, note, testId }: { label: string; value: ReactNode; note?: ReactNode; testId: string }) {
  return (
    <Paper withBorder radius="lg" p="lg" style={{ borderColor: tokens.color.border }} data-testid={testId}>
      <Text fz="sm" c="dimmed">
        {label}
      </Text>
      <Text component="div" fz={tokens.font.size.stat} fw={700} mt={6}>
        {value}
      </Text>
      {note && (
        <Text component="div" fz="sm" c="dimmed" mt={4}>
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
  const me = useMe();
  if (isGroup(me)) return <GroupHome />;
  return me.viewed ? <Navigate to="/students" replace /> : <SchoolHome />;
}

function SchoolHome() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const me = useMe();
  const seesFees = can(me, 'sis.fees', 'sis.fees.read');
  const students = useLoad(() => (can(me, 'sis.students', 'sis.student.read') ? optional(unwrap(staffApi.sis.GET('/students/summary'))) : Promise.resolve(null)), [me]);
  const fees = useLoad(() => (seesFees ? optional(unwrap(staffApi.sis.GET('/fees/settings'))) : Promise.resolve(null)), [me]);
  const configured = !!fees.data?.configured;
  const totals = useLoad(() => (configured ? optional(unwrap(staffApi.sis.GET('/fees/summary'))) : Promise.resolve(null)), [configured]);
  const payments = useLoad(() => (configured ? optional(unwrap(staffApi.sis.GET('/fees/payments', { params: { query: { page_size: 5 } } }))) : Promise.resolve(null)), [configured]);
  const checks = useLoad(() => (configured ? optional(unwrap(staffApi.sis.GET('/fees/reconciliation'))) : Promise.resolve(null)), [configured]);

  const einvoice = useLoad(() => (configured ? optional(unwrap(staffApi.sis.GET('/einvoice/status'))) : Promise.resolve(null)), [configured]);

  const seesAttendance = can(me, 'sis.attendance', 'sis.attendance.read');
  const attendance = useLoad(() => (seesAttendance ? optional(loadDay()) : Promise.resolve(null)), [me]);
  const today = attendance.data;
  const limits = useLoad(() => (seesAttendance ? optional(loadLimits()) : Promise.resolve(null)), [me]);

  const now = new Date();
  const { gregorian, hijri } = datesOf(now, locale);
  const name = localized(me.display_name, locale);
  const greeting = now.getHours() < 12 ? t('greeting.morning', { name }) : t('greeting.evening', { name });
  const summary = totals.data;
  const current = summary?.installment;
  const percent = current && current.billed > 0 ? Math.round((current.collected / current.billed) * 100) : null;
  const upcoming = current && daysFromNow(current.due_on, locale).days >= 0 ? current : null;
  const differences = checks.data?.last?.difference_count ?? 0;

  return (
    <>
      <Group justify="space-between" align="flex-end">
        <header>
          <Title order={1} fz={tokens.font.size.h1}>
            {greeting}
          </Title>
          <Text c="dimmed" fz="md" mt={4} data-testid="today">
            {t('staff.date', { gregorian, hijri })}
          </Text>
        </header>
        <Group gap="sm">
          {can(me, 'sis.fees', 'sis.fees.collect') && (
            <Button component={Link} to="/collect">
              {t('collect.tab.pay')}
            </Button>
          )}
          {can(me, 'sis.students', 'sis.student.write') && (
            <Button component={Link} to="/students/new" variant="default">
              {t('student.new.title')}
            </Button>
          )}
          {can(me, 'sis.students', 'sis.student.write') && wholeSchool(me, 'sis.student.write') && (
            <Button component={Link} to="/students/import" variant="default">
              {t('import.title')}
            </Button>
          )}
        </Group>
      </Group>

      <TrialHome />
      {isTeacher(me) && <TeacherSections />}
      {differences > 0 && (
        <Alert color="red" variant="light" role="alert">
          {t('recon.alert', { count: String(differences) })}{' '}
          <Anchor component={Link} to="/collect?tab=tills" fz="sm" fw={600}>
            {t('recon.alertLink')}
          </Anchor>
        </Alert>
      )}
      {upcoming && (
        <Alert color="yellow" variant="light">
          <Text span fw={700}>
            {t('home.due', { n: String(upcoming.seq), date: formatDate(upcoming.due_on, locale) })}
          </Text>{' '}
          {summary!.reminders_today > 0 && t('home.reminded', { count: String(summary!.reminders_today) })}
        </Alert>
      )}

      <div className="home-stats">
        {students.data !== null && (
          <Stat
            testId="stat-students"
            label={t('staff.home.students')}
            value={students.loading ? <Skeleton h={34} w={60} /> : (students.data ? money(students.data.enrolled) : '—')}
            note={
              students.data &&
              (students.data.enrolled === 0 ? t('staff.home.studentsNone') : t('home.studentsNote', { joined: String(students.data.joined_this_week), left: String(students.data.left_this_week) }))
            }
          />
        )}
        {today && today.in_year && today.totals.sections > 0 && (
          <Stat
            testId="stat-attendance"
            label={t('home.attendance')}
            value={rateOf(today.totals)}
            note={
              !today.is_school_day && today.totals.recorded_sections === 0 ? (
                (today.holiday ? t('attend.holiday', { name: localized(today.holiday, locale) }) : t('home.attendanceOff'))
              ) : (
                <>
                  {today.totals.recorded_sections === 0
                    ? t('home.attendanceNone')
                    : t('home.attendanceNote', { absent: String(today.totals.absent), late: String(today.totals.late), n: String(today.totals.recorded_sections), total: String(today.totals.sections) })}
                  {today.is_school_day && today.totals.recorded_sections < today.totals.sections && (
                    <Anchor component={Link} to="/attendance?show=missing" fz="sm" display="block" mt={4}>
                      {t('home.attendanceMissing')}
                    </Anchor>
                  )}
                </>
              )
            }
          />
        )}
        {fees.data !== null && !configured && <Stat testId="stat-fees" label={t('staff.home.fees')} value={fees.loading ? <Skeleton h={34} w={60} /> : '—'} note={fees.loading ? undefined : t('staff.home.feesPending')} />}
        {summary && current && (
          <Stat
            testId="stat-collection"
            label={t('home.collection', { n: String(current.seq) })}
            value={percent === null ? '—' : isolate(`${percent}%`)}
            note={
              <>
                <Progress value={percent ?? 0} my={6} aria-label={t('home.collection', { n: String(current.seq) })} />
                {t('home.collectionOf', { paid: money(current.collected), billed: money(current.billed) })}
              </>
            }
          />
        )}
        {summary && <Stat testId="stat-overdue" label={t('home.overdue')} value={money(summary.overdue)} note={t('home.overdueNote', { count: String(summary.overdue_guardians) })} />}
        {summary && summary.arrears > 0 && <Stat testId="stat-arrears" label={t('home.arrears')} value={money(summary.arrears)} note={t('home.arrearsNote', { count: String(summary.arrears_guardians) })} />}
        {!summary && !totals.loading && !isTeacher(me) && (
          <Stat testId="stat-features" label={t('staff.home.subscription')} value={me.features.length} note={t('staff.home.subscriptionCount', { count: String(me.features.length) })} />
        )}
      </div>

      <div className="home-columns">
        <div className="home-main">
          {payments.data && payments.data.items.length > 0 && (
            <Card>
              <CardTitle
                actions={
                  <Anchor component={Link} to="/collect?tab=payments" fz="sm">
                    {t('payments.see')}
                  </Anchor>
                }
              >
                {t('payments.latest')}
              </CardTitle>
              <LatestPayments payments={payments.data.items} />
            </Card>
          )}
        </div>
        <div className="home-side">
          {today && today.in_year && today.sections.length > 0 && <LateSectionsCard day={today} onReminded={attendance.reload} />}
          {limits.data && <AbsenceLimitCard data={limits.data} />}
          {einvoice.data?.seller && <EInvoiceCard status={einvoice.data} />}
        </div>
      </div>
    </>
  );
}

function LatestPayments({ payments }: { payments: SisModel<'PaymentItem'>[] }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const methodText = useMethodText();
  return (
    <Table.ScrollContainer minWidth={620}>
      <Table verticalSpacing="sm" horizontalSpacing="lg">
        <Table.Thead>
          <Table.Tr>
            <Table.Th>{t('payments.receipt')}</Table.Th>
            <Table.Th>{t('invoices.guardian')}</Table.Th>
            <Table.Th>{t('collect.method')}</Table.Th>
            <Table.Th ta="end">{t('collect.amount')}</Table.Th>
            <Table.Th>{t('payments.time')}</Table.Th>
          </Table.Tr>
        </Table.Thead>
        <Table.Tbody>
          {payments.map((p) => (
            <Table.Tr key={p.id}>
              <Table.Td>
                <Ltr>{p.receipt_number}</Ltr>
              </Table.Td>
              <Table.Td>{localized(p.guardian, locale)}</Table.Td>
              <Table.Td>{methodText(p)}</Table.Td>
              <Table.Td ta="end" fw={600}>
                {money(p.amount)}
              </Table.Td>
              <Table.Td>
                {formatDate(p.received_at, locale)} {isolate(timeOf(p.received_at))}
              </Table.Td>
            </Table.Tr>
          ))}
        </Table.Tbody>
      </Table>
    </Table.ScrollContainer>
  );
}
