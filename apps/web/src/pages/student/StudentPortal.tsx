import { Alert, Anchor, Badge, Box, Button, Group, SimpleGrid, Stack, Text, Title } from '@mantine/core';
import { createContext, useContext, type ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, Outlet, useNavigate } from 'react-router';
import { ApiError, signOut, studentApi, unwrap, type SisModel } from '../../api/client';
import { LoadState, Logo, useLoad } from '../../components/common';
import { LanguageSwitch, useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { tokens } from '../../theme/tokens';
import { statuses, statusColor, useStatusText, type Status } from '../staff/attendance';
import { ResultCard } from '../staff/results/ResultCard';
import { useLetter, useTermName } from '../staff/results/shared';
import { Card, CardTitle, formatDate, isolate } from '../staff/ui';

type Self = SisModel<'StudentSelf'>;
const SelfContext = createContext<Self | undefined>(undefined);
const useSelf = () => useContext(SelfContext)!;

/** بوابة الطالب، للجوال أولًا: نتائجه وحضوره وإعلانات مدرسته، ولا شيء عن الرسوم ولا عن غيره. */
export function StudentShell() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const navigate = useNavigate();
  // حساب أُوقف أو صف لم تعد البوابة تشمله: يُقال له ذلك بدل خطأ عام
  const me = useLoad<Self | null>(async () => {
    try {
      return await unwrap(studentApi.sis.GET('/student/me'));
    } catch (e) {
      if (e instanceof ApiError && e.status === 403 && e.code !== 'service_paused') return null;
      throw e;
    }
  }, []);
  const leave = () => {
    signOut('student');
    navigate('/student/login', { replace: true });
  };
  return (
    <Box mih="100vh">
      <Box component="header" bg="white" style={{ borderBottom: `1px solid ${tokens.color.border}` }}>
        <Group maw={720} mx="auto" p="md" justify="space-between" wrap="nowrap">
          <Group gap="sm" wrap="nowrap" miw={0}>
            <Logo size={40} />
            <div style={{ minWidth: 0 }}>
              <Text fw={700} truncate>
                {me.data ? localized(me.data.school, locale) : t('student.portal')}
              </Text>
              {me.data && (
                <Text fz="xs" c="dimmed">
                  {t('student.portal')}
                </Text>
              )}
            </div>
          </Group>
          <Group gap="xs" wrap="nowrap">
            <LanguageSwitch variant="subtle" />
            <Anchor component={Link} to="/student/data" fz="sm" style={{ whiteSpace: 'nowrap' }}>
              {t('mydata.title')}
            </Anchor>
            <Anchor component={Link} to="/student/devices" fz="sm" style={{ whiteSpace: 'nowrap' }}>
              {t('devices.link')}
            </Anchor>
            <Button variant="default" size="sm" onClick={leave}>
              {t('action.signOut')}
            </Button>
          </Group>
        </Group>
      </Box>
      <Stack component="main" maw={720} mx="auto" p="md" gap="lg">
        <LoadState loaded={me}>
          {(self) =>
            self ? (
              <SelfContext.Provider value={self}>
                <Outlet />
              </SelfContext.Provider>
            ) : (
              <Alert color="yellow" variant="light" title={t('student.portalOff')}>
                {t('student.portalOffNote')}
              </Alert>
            )
          }
        </LoadState>
      </Stack>
    </Box>
  );
}

export function Head({ title, note, back }: { title: string; note?: ReactNode; back?: boolean }) {
  const { t } = useTranslation();
  return (
    <div>
      {back && (
        <Anchor component={Link} to="/student" fz="sm">
          {t('student.portal')}
        </Anchor>
      )}
      <Title order={1} fz={tokens.font.size.h1}>
        {title}
      </Title>
      {note && <Text c="dimmed">{note}</Text>}
    </div>
  );
}

const loadAttendance = () => unwrap(studentApi.sis.GET('/student/attendance'));
const loadResults = () => unwrap(studentApi.sis.GET('/student/results'));

export function StudentHomePage() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const me = useSelf();
  const announcements = useLoad(() => unwrap(studentApi.sis.GET('/student/announcements')), []);
  const attendance = useLoad(loadAttendance, []);
  const results = useLoad(loadResults, []);
  return (
    <>
      <Head title={t('student.hello', { name: localized(me.name, locale).split(' ')[0] })} note={<>{localized(me.grade, locale)}{me.section && ` / ${isolate(me.section)}`}</>} />
      <LoadState loaded={announcements}>
        {(list) =>
          list.length > 0 && (
            <Card role="region" aria-label={t('announce.title')}>
              <CardTitle>{t('announce.title')}</CardTitle>
              <Stack p="lg" gap="md">
                {list.map((a) => (
                  <div key={a.id}>
                    <Text fw={600} dir="auto">
                      {localized(a.title, locale)}
                    </Text>
                    <Text dir="auto" style={{ whiteSpace: 'pre-wrap', overflowWrap: 'anywhere' }} lh={1.8}>
                      {localized(a.text, locale)}
                    </Text>
                  </div>
                ))}
              </Stack>
            </Card>
          )
        }
      </LoadState>
      <LoadState loaded={attendance}>
        {(a) => (
          <Card role="region" aria-label={t('student.myAttendance')}>
            <CardTitle>{t('student.myAttendance')}</CardTitle>
            <Stack p="lg" gap="md">
              <Counts data={a} />
              {a.days.length > 0 && (
                <Anchor component={Link} to="/student/attendance" fw={600} fz="sm">
                  {t('student.allDays')}
                </Anchor>
              )}
            </Stack>
          </Card>
        )}
      </LoadState>
      <LoadState loaded={results}>
        {(r) => (
          <Card role="region" aria-label={t('student.myResult')}>
            <CardTitle>{t('student.myResult')}</CardTitle>
            {r.results[0] ? <Latest result={r.results[0]} /> : (
              <Text p="lg" c="dimmed">
                {t('student.noResult')}
              </Text>
            )}
          </Card>
        )}
      </LoadState>
    </>
  );
}

function Counts({ data }: { data: SisModel<'StudentAttendance'> }) {
  const { t } = useTranslation();
  const text = useStatusText();
  if (data.counts.days === 0) return <Text c="dimmed">{t('student.attend.none')}</Text>;
  return (
    <SimpleGrid cols={4} spacing="xs" ta="center" data-testid="my-attendance">
      {statuses.map((s) => (
        <Box key={s} py="sm" style={{ border: `1px solid ${tokens.color.border}`, borderRadius: tokens.radius.md }}>
          <Text fz={tokens.font.size.h2} fw={700} c={data.counts[s] === 0 ? undefined : statusColor[s].fg}>
            {data.counts[s]}
          </Text>
          <Text fz="xs" c="dimmed">
            {text(s, data.gender === 'female')}
          </Text>
        </Box>
      ))}
    </SimpleGrid>
  );
}

const useResultTitle = () => {
  const { t } = useTranslation();
  const term = useTermName();
  return (r: SisModel<'PublishedResult'>) => `${t(`result.kind.${r.result.kind}`)} · ${term(r.term.code)}`;
};

function Latest({ result }: { result: SisModel<'PublishedResult'> }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const title = useResultTitle();
  const letter = useLetter();
  return (
    <Stack p="lg" gap="sm">
      <Text fz="sm" c="dimmed">
        {title(result)} · {t('student.resultPublished', { date: formatDate(result.published_at, locale) })}
      </Text>
      {result.result.subjects.map((s) => (
        <Group key={s.subject_id} justify="space-between" wrap="nowrap" pb="sm" style={{ borderBottom: `1px solid ${tokens.color.divider}` }}>
          <Text>{localized(s.subject, locale)}</Text>
          <Group gap="sm" wrap="nowrap">
            {s.level ? (
              <Text fw={600}>{t(`level.${s.level}`)}</Text>
            ) : (
              <>
                {s.grade && (
                  <Text fz="sm" c="dimmed">
                    {letter(s.grade)}
                  </Text>
                )}
                <Text fw={700}>{s.mark ?? (s.absence ? t(`result.absent.${s.absence}`) : '—')}</Text>
              </>
            )}
          </Group>
        </Group>
      ))}
      <Anchor component={Link} to="/student/results" fw={600} fz="sm">
        {t('student.allResults')}
      </Anchor>
    </Stack>
  );
}

export function StudentAttendancePage() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const text = useStatusText();
  const loaded = useLoad(loadAttendance, []);
  return (
    <>
      <Head title={t('student.myAttendance')} back />
      <LoadState loaded={loaded}>
        {(a) => (
          <>
            <Counts data={a} />
            {a.days.length > 0 && (
              <Card>
                {a.days.map((d, i) => (
                  <Group key={d.date} justify="space-between" px="lg" py="sm" style={{ borderTop: i ? `1px solid ${tokens.color.divider}` : undefined }}>
                    <div>
                      <Text>{formatDate(d.date, locale)}</Text>
                      <Text fz="xs" c="dimmed">
                        {localized(d.hijri, locale)}
                      </Text>
                    </div>
                    <Badge variant="light" radius="sm" color={statusColor[d.status as Status].badge}>
                      {text(d.status, a.gender === 'female', d.minutes_late)}
                    </Badge>
                  </Group>
                ))}
              </Card>
            )}
          </>
        )}
      </LoadState>
    </>
  );
}

export function StudentResultsPage() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const title = useResultTitle();
  const loaded = useLoad(loadResults, []);
  return (
    <>
      <Head title={t('student.myResults')} back />
      <LoadState loaded={loaded}>
        {(r) =>
          r.results.length === 0 ? (
            <Text c="dimmed">{t('student.noResult')}</Text>
          ) : (
            <>
              {r.results.map((x) => (
                <Card key={x.release_id}>
                  <CardTitle>
                    {title(x)} · {isolate(x.academic_year)}
                  </CardTitle>
                  <Stack p="lg" gap="md">
                    <Text fz="sm" c="dimmed">
                      {t('student.resultPublished', { date: formatDate(x.published_at, locale) })}
                    </Text>
                    <ResultCard result={x.result} />
                  </Stack>
                </Card>
              ))}
            </>
          )
        }
      </LoadState>
    </>
  );
}
