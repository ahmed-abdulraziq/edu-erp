import { Alert, Box, Button, Center, FileButton, Group, Loader, Paper, Stack, Text, TextInput, Title } from '@mantine/core';
import { useState, type FormEvent } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useNavigate, useParams } from 'react-router';
import { ApiError, publicSis, unwrap, type SisModel } from '../../api/client';
import { ErrorAlert, Logo, useLoad } from '../../components/common';
import { LanguageSwitch, useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { tokens } from '../../theme/tokens';
import { formatDate, isolate } from '../staff/ui';

type Verified = SisModel<'VerifiedDocument'>;
type Answer = SisModel<'CheckResult'>;

/** أرقام المستخدم بأي لوحة مفاتيح إلى أرقام لاتينية. */
const latin = (text: string) => text.trim().replace(/[٠-٩]/g, (d) => String('٠١٢٣٤٥٦٧٨٩'.indexOf(d))).replace(/[٫,،]/g, '.');

async function sha256(file: File) {
  const hash = await crypto.subtle.digest('SHA-256', await file.arrayBuffer());
  return [...new Uint8Array(hash)].map((b) => b.toString(16).padStart(2, '0')).join('');
}

/** صفحة عامة يفتحها رمز QR: هل الوثيقة من هنا وما زالت سارية، بأقل بيانات. وبلا رمز يُكتب باليد. */
export function VerifyPage() {
  const { code } = useParams();
  const { t } = useTranslation();
  return (
    <Box mih="100vh" p="md">
      <Box style={{ display: 'flex', justifyContent: 'flex-end' }}>
        <LanguageSwitch variant="subtle" />
      </Box>
      <Center>
        <Stack component="main" w="100%" maw={460}>
          <Group wrap="nowrap">
            <Logo size={36} />
            <Title order={1} fz={tokens.font.size.h2}>
              {t('verify.title')}
            </Title>
          </Group>
          {code ? <Verify key={code} code={code} /> : <CodeForm />}
        </Stack>
      </Center>
    </Box>
  );
}

const card = { withBorder: true, radius: 'lg', p: 'lg', style: { borderColor: tokens.color.border } } as const;

function CodeForm() {
  const { t } = useTranslation();
  const navigate = useNavigate();
  const [code, setCode] = useState('');
  const clean = code.replace(/[^0-9a-z]/gi, '');
  return (
    <Paper {...card} component="form" onSubmit={(e: FormEvent) => (e.preventDefault(), void navigate(`/verify/${encodeURIComponent(clean)}`))}>
      <Stack>
        <TextInput label={t('verify.code')} description={t('verify.codeHint')} value={code} onChange={(e) => setCode(e.currentTarget.value)} dir="ltr" autoComplete="off" autoCapitalize="characters" maxLength={40} />
        <Button type="submit" size="lg" disabled={clean.length < 20}>
          {t('verify.go')}
        </Button>
      </Stack>
    </Paper>
  );
}

const tones: Record<string, { back: string; text: string }> = {
  valid: { back: 'var(--mantine-color-teal-light)', text: 'var(--mantine-color-teal-9)' },
  revoked: { back: 'var(--mantine-color-red-light)', text: 'var(--mantine-color-red-9)' },
  trial: { back: 'var(--mantine-color-yellow-light)', text: '#7A4B00' },
  superseded: { back: 'var(--mantine-color-yellow-light)', text: '#7A4B00' },
};

function Verify({ code }: { code: string }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const loaded = useLoad(() => unwrap(publicSis.GET('/verify/{code}', { params: { path: { code } } })), [code]);
  const another = (
    <Text component={Link} to="/verify" ta="center" c="brand">
      {t('verify.another')}
    </Text>
  );
  if (loaded.error instanceof ApiError && loaded.error.code === 'document_unknown') {
    return (
      <>
        <Alert color="red" variant="light" role="alert" title={t('verify.unknown')}>
          {t('verify.unknownText')}
        </Alert>
        {another}
      </>
    );
  }
  if (loaded.error) return <ErrorAlert error={loaded.error} />;
  if (!loaded.data) {
    return (
      <Center p="xl">
        <Loader aria-label="loading" />
      </Center>
    );
  }
  const d = loaded.data;
  const tone = tones[d.status] ?? tones.revoked!;
  const rows: [string, string | null | undefined][] = [
    [t('verify.kind'), [t(`doc.kind.${d.kind}`), d.result_kind && t(`result.kind.${d.result_kind}`)].filter(Boolean).join(' · ')],
    [t('verify.number'), isolate(d.number)],
    [t('verify.student'), localized(d.student, locale)],
    [t('verify.grade'), d.grade && localized(d.grade, locale)],
    [t('verify.year'), d.academic_year && isolate(d.academic_year)],
    [t('verify.issued'), formatDate(d.issued_at, locale)],
  ];
  return (
    <>
      <Paper radius="lg" p="lg" role="status" style={{ background: tone.back, color: tone.text }}>
        <Text fw={700} fz={tokens.font.size.h2}>
          {t(`verify.${d.status}`)}
        </Text>
        <Text>{t(`verify.${d.status}Text`, { school: localized(d.school, locale) })}</Text>
      </Paper>
      <Paper {...card}>
        <Title order={2} fz={tokens.font.size.h3} mb="xs">
          {t('verify.compare')}
        </Title>
        <dl style={{ margin: 0 }}>
          {rows.filter(([, v]) => v).map(([label, value]) => (
            <Group key={label} justify="space-between" wrap="nowrap" py={10} style={{ borderTop: `1px solid ${tokens.color.divider}` }}>
              <Text component="dt" c="dimmed">
                {label}
              </Text>
              <Text component="dd" m={0} fw={600} ta="end">
                {value}
              </Text>
            </Group>
          ))}
        </dl>
      </Paper>
      <Check code={code} document={d} />
      {another}
    </>
  );
}

/** لا تعرض الصفحة الصحيح أبدًا: يكتب ما على الورقة فنقول طابق أو لم يطابق. */
function Check({ code, document: d }: { code: string; document: Verified }) {
  const { t } = useTranslation();
  const [values, setValues] = useState({ total: '', average: '', last4: '' });
  const [answer, setAnswer] = useState<Answer>();
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const ask = async (body: Partial<SisModel<'CheckRequest'>>) => {
    setBusy(true);
    setError(undefined);
    setAnswer(undefined);
    try {
      setAnswer(await unwrap(publicSis.POST('/verify/{code}/check', { params: { path: { code } }, body: { total: null, average: null, id_last4: null, sha256: null, ...body } })));
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  const number = (text: string) => (/^\d{1,5}(\.\d{1,2})?$/.test(latin(text)) ? Number(latin(text)) : undefined);
  const [total, average] = [number(values.total), number(values.average)];
  const last4 = /^\d{4}$/.test(latin(values.last4)) ? latin(values.last4) : undefined;
  const wrong = (text: string, ok: unknown) => text.trim() !== '' && ok === undefined;
  const invalid = d.has_marks ? wrong(values.total, total) || wrong(values.average, average) || (total !== undefined && !Number.isInteger(total)) : wrong(values.last4, last4);
  const empty = d.has_marks ? total === undefined && average === undefined : last4 === undefined;
  const field = (key: keyof typeof values, label: string) => (
    <TextInput label={label} value={values[key]} onChange={(e) => setValues({ ...values, [key]: e.currentTarget.value })} inputMode="decimal" autoComplete="off" maxLength={8} style={{ flex: 1 }} />
  );
  const said = (label: string, asked: boolean, ok: boolean | null | undefined) =>
    asked && (
      <Text fw={600} c={ok ? 'teal.8' : ok === false ? 'red.8' : 'dimmed'}>
        {label}: {ok == null ? t('verify.notThere') : t(ok ? 'verify.match' : 'verify.noMatch')}
      </Text>
    );
  return (
    <Paper {...card}>
      <Stack component="form" onSubmit={(e: FormEvent) => (e.preventDefault(), void ask(d.has_marks ? { total, average } : { id_last4: last4 }))}>
        <div>
          <Title order={2} fz={tokens.font.size.h3}>
            {t(d.has_marks ? 'verify.marksTitle' : 'verify.last4Title')}
          </Title>
          {d.has_marks && <Text c="dimmed">{t('verify.marksText')}</Text>}
        </div>
        <Group align="flex-end" wrap="nowrap">
          {d.has_marks ? (
            <>
              {d.kind === 'result_notice' && field('total', t('verify.total'))}
              {field('average', t('verify.average'))}
            </>
          ) : (
            field('last4', t('verify.last4'))
          )}
        </Group>
        <Button type="submit" size="lg" loading={busy} disabled={empty || invalid}>
          {t('verify.check')}
        </Button>
        <Text c="dimmed">{t('verify.fileText')}</Text>
        <FileButton accept="application/pdf" onChange={(f) => f && void sha256(f).then((hash) => ask({ sha256: hash }), setError)} inputProps={{ 'aria-label': t('verify.file') }}>
          {(props) => (
            <Button {...props} type="button" variant="default" size="lg" disabled={busy}>
              {t('verify.file')}
            </Button>
          )}
        </FileButton>
        <div role="status">
          {answer && (
            <>
              {said(t('verify.total'), answer.total != null || (d.has_marks && total !== undefined && answer.file == null), answer.total)}
              {said(t('verify.average'), answer.average != null || (d.has_marks && average !== undefined && answer.file == null), answer.average)}
              {said(t('verify.last4'), answer.id_last4 != null, answer.id_last4)}
              {answer.file != null && (
                <Text fw={600} c={answer.file ? 'teal.8' : 'red.8'}>
                  {t(answer.file ? 'verify.fileMatch' : 'verify.fileNoMatch')}
                </Text>
              )}
            </>
          )}
        </div>
        <ErrorAlert error={error} />
      </Stack>
    </Paper>
  );
}
