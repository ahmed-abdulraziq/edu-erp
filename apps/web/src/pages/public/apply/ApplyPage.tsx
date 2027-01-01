import { Badge, Button, Center, Group, List, Loader, Stack, Text, TextInput, Title } from '@mantine/core';
import { useEffect, useState, type FormEvent } from 'react';
import { useTranslation } from 'react-i18next';
import { useParams } from 'react-router';
import { publicSis, unwrap, type SisModel } from '../../../api/client';
import { CodeInput } from '../../../components/CodeInput';
import { ErrorAlert, useLoad } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { tokens } from '../../../theme/tokens';
import { normalizePhone } from '../../ops/provision';
import { formatDate, isolate } from '../../staff/ui';
import { MyApplications } from './MyApplications';
import { ApplyFrame, localPhone, Panel } from './parts';
import { keepApplicant, readApplicant, sendCode, type Applicant, type PageInfo } from './session';

/** صفحة عامة لكل مدرسة: الصفوف المفتوحة وما يُجهَّز، ثم التقديم ومتابعته بجوال موثّق برمز. */
export function ApplyPage() {
  const { slug = '' } = useParams();
  const { t } = useTranslation();
  const page = useLoad(() => unwrap(publicSis.GET('/apply/{slug}', { params: { path: { slug } } })), [slug]);
  const [applicant, setApplicant] = useState<Applicant | null>(() => readApplicant(slug));
  const [notice, setNotice] = useState<unknown>();

  if (!page.data) {
    return (
      <ApplyFrame section={t('apply.section')}>
        {page.error ? (
          <ErrorAlert error={page.error} />
        ) : (
          <Center p="xl">
            <Loader aria-label="loading" />
          </Center>
        )}
      </ApplyFrame>
    );
  }
  const enter = (next: Applicant | null, why?: unknown) => {
    keepApplicant(slug, next);
    setApplicant(next);
    setNotice(why);
  };
  return applicant ? (
    <MyApplications slug={slug} page={page.data} applicant={applicant} onLeave={(why) => (enter(null, why), page.reload())} />
  ) : (
    <Start slug={slug} page={page.data} notice={notice} onEnter={enter} />
  );
}

/** صفوف العام مرة واحدة لكل صف، بجنسيه وحالته. */
function gradesOf(round: SisModel<'OpenRound'>) {
  const byGrade = new Map<string, SisModel<'OpenGrade'>[]>();
  for (const g of round.grades) byGrade.set(g.grade_id, [...(byGrade.get(g.grade_id) ?? []), g]);
  return [...byGrade.values()];
}

function Start({ slug, page, notice, onEnter }: { slug: string; page: PageInfo; notice: unknown; onEnter: (a: Applicant) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const round = page.rounds[0];
  const intro = localized(page.intro, locale);
  const grades = new Map(page.rounds.flatMap((r) => r.grades).map((g) => [g.grade_order, localized(g.grade, locale)]));
  // المستند يُذكر إن كان لصف مفتوح، وبأسماء صفوفه إن لم يكن لها كلها
  const documents = page.documents.flatMap((d) => {
    const names = [...grades].filter(([order]) => order >= d.from_order && order <= d.to_order).map(([, name]) => name);
    if (names.length === 0) return [];
    const name = d.is_required ? localized(d.name, locale) : t('apply.docOptional', { name: localized(d.name, locale) });
    return [names.length === grades.size ? name : t('apply.docFor', { name, grades: names.join(t('list.separator')) })];
  });
  return (
    <ApplyFrame page={page} section={t('apply.section')}>
      <div>
        <Title order={1} fz={tokens.font.size.h2}>
          {round ? t('apply.title', { year: page.rounds.map((r) => isolate(r.academic_year)).join(t('list.separator')) }) : t('apply.titleClosed')}
        </Title>
        <Text mt={6} lh={1.8} style={{ whiteSpace: 'pre-line' }}>
          {round ? intro || t('apply.intro', { date: formatDate(round.closes_on, locale) }) : t('apply.closedText')}
        </Text>
        {round && intro && (
          <Text mt={6} c="dimmed">
            {t('adm.open', { date: formatDate(round.closes_on, locale) })}
          </Text>
        )}
      </div>
      {!!notice && <ErrorAlert error={notice} />}
      {page.rounds.map((r) => (
        <Panel key={r.academic_year_id} title={page.rounds.length > 1 ? t('apply.gradesYear', { year: isolate(r.academic_year) }) : t('apply.grades')}>
          <div data-testid="open-grades">
            {gradesOf(r).map((pools) => (
              <div key={pools[0]!.grade_id} style={{ borderTop: `1px solid ${tokens.color.divider}`, padding: '10px 0' }}>
                <Text fw={600}>{localized(pools[0]!.grade, locale)}</Text>
                {pools.map((p) => (
                  <Group key={`${p.gender}-${p.campus?.id ?? ''}`} justify="space-between" mt={4}>
                    <Text fz="sm" c="dimmed">
                      {t(`gender.${p.gender}`)}
                      {p.campus && ` · ${localized(p.campus.name, locale)}`}
                      {p.needs_meeting && ` · ${t('apply.withMeeting')}`}
                    </Text>
                    <Badge variant="light" radius="xl" tt="none" color={p.full ? 'yellow' : 'teal'} c={p.full ? 'yellow.9' : 'teal.9'}>
                      {t(p.full ? 'apply.full' : 'apply.available')}
                    </Badge>
                  </Group>
                ))}
              </div>
            ))}
          </div>
        </Panel>
      ))}
      {round && documents.length > 0 && (
        <Panel title={t('apply.prepare')}>
          <List mt="xs" spacing={6}>
            {documents.map((d) => (
              <List.Item key={d}>{d}</List.Item>
            ))}
          </List>
        </Panel>
      )}
      <SignIn slug={slug} days={page.retention_days} onEnter={onEnter} />
    </ApplyFrame>
  );
}

const resendAfter = 60;

function SignIn({ slug, days, onEnter }: { slug: string; days: number; onEnter: (a: Applicant) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [text, setText] = useState('');
  const [sentTo, setSentTo] = useState<string>();
  const [code, setCode] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const [again, setAgain] = useState(0);
  const phone = normalizePhone(text.replace(/[٠-٩]/g, (d) => String('٠١٢٣٤٥٦٧٨٩'.indexOf(d))));

  useEffect(() => {
    if (again <= 0) return;
    const timer = setTimeout(() => setAgain(again - 1), 1000);
    return () => clearTimeout(timer);
  }, [again]);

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
  const send = () =>
    void run(async () => {
      if (!phone) return;
      await sendCode(slug, phone, locale);
      setSentTo(phone);
      setCode('');
      setAgain(resendAfter);
    });
  const enter = (value: string) =>
    void run(async () => {
      try {
        const session = await unwrap(publicSis.POST('/apply/{slug}/session', { params: { path: { slug } }, body: { phone: sentTo!, code: value } }));
        onEnter({ token: session.token, phone: sentTo! });
      } catch (e) {
        setCode('');
        throw e;
      }
    });

  if (sentTo) {
    return (
      <Panel title={t('apply.codeTitle')} hint={t('apply.codeText', { phone: localPhone(sentTo) })}>
        <Stack mt="md">
          <CodeInput value={code} onChange={setCode} onComplete={enter} error={!!error} />
          <ErrorAlert error={error} />
          <Group justify="space-between">
            <Button variant="subtle" onClick={() => (setSentTo(undefined), setError(undefined))} disabled={busy}>
              {t('apply.changePhone')}
            </Button>
            <Button variant="subtle" onClick={send} loading={busy} disabled={again > 0}>
              {again > 0 ? t('otp.resendIn', { time: isolate(`${Math.floor(again / 60)}:${String(again % 60).padStart(2, '0')}`) }) : t('otp.resend')}
            </Button>
          </Group>
        </Stack>
      </Panel>
    );
  }
  return (
    <Panel title={t('apply.start')} hint={t('apply.startText')}>
      <Stack component="form" mt="md" onSubmit={(e: FormEvent) => (e.preventDefault(), send())}>
        <TextInput label={t('apply.phone')} value={text} onChange={(e) => setText(e.currentTarget.value)} dir="ltr" type="tel" inputMode="tel" autoComplete="tel" placeholder="05XXXXXXXX" size="md"
          error={text.trim().length >= 10 && !phone ? t('student.invalidPhone') : undefined} />
        <Button type="submit" size="lg" loading={busy} disabled={!phone}>
          {t('apply.send')}
        </Button>
        {busy && (
          <Text role="status" c="dimmed" fz="sm" ta="center">
            {t('apply.preparing')}
          </Text>
        )}
        <ErrorAlert error={error} />
        <Text fz="sm" c="dimmed" lh={1.8}>
          {t('apply.privacy', { days: String(days) })}
        </Text>
      </Stack>
    </Panel>
  );
}
