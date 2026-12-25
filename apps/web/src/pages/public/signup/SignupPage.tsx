import { Alert, Anchor, Box, Button, Center, Checkbox, Group, Loader, NumberInput, PasswordInput, SimpleGrid, Stack, Text, TextInput, Title } from '@mantine/core';
import { useEffect, useState, type FormEvent } from 'react';
import { Trans, useTranslation } from 'react-i18next';
import { Link, useNavigate } from 'react-router';
import { ApiError, publicCore, unwrap, type CoreModel } from '../../../api/client';
import { completeMfa, totpSetup } from '../../../auth/login';
import { CodeInput } from '../../../components/CodeInput';
import { errorText, ErrorAlert, LoadState, Logo, useLoad } from '../../../components/common';
import { LanguageSwitch, useLocale } from '../../../components/locale';
import { totpImage, TotpSecret } from '../../../components/TotpSecret';
import { tokens } from '../../../theme/tokens';
import { normalizePhone } from '../../ops/provision';
import { Card, isolate } from '../../staff/ui';
import { localPhone } from '../apply/parts';
import { legalLinks } from '../legal';
import { solve } from '../proof';

type State = CoreModel<'SignupState'>;
interface Running {
  token: string;
  state: State;
}
interface Secret {
  login: string;
  mfaToken: string;
  secret: string;
  qr: string;
}

// التسجيل في هذا التبويب وحده: من أعاد تحميل الصفحة يكمل من خطوته، ولا يبقى شيء بعد إغلاقه
const key = 'edu.signup';
const steps = ['details', 'email', 'phone', 'password'] as const;
const latinDigits = (text: string) => text.replace(/[٠-٩]/g, (d) => String('٠١٢٣٤٥٦٧٨٩'.indexOf(d)));

export function SignupPage() {
  const { t } = useTranslation();
  const loaded = useLoad(async () => {
    const page = await unwrap(publicCore.GET('/signup')).catch((e: unknown) => {
      if (e instanceof ApiError && e.status === 404) return null;
      throw e;
    });
    const token = sessionStorage.getItem(key);
    if (!page || !token) return { page, running: undefined };
    const state = await unwrap(publicCore.POST('/signup/state', { body: { token } })).catch(() => null);
    if (state && state.step !== 'done') return { page, running: { token, state } };
    sessionStorage.removeItem(key);
    return { page, running: undefined };
  }, []);
  return (
    <Box mih="100vh">
      <Box component="header" bg={tokens.color.surface} style={{ borderBottom: `1px solid ${tokens.color.border}` }}>
        <Group maw={1080} mx="auto" px="lg" py={12} justify="space-between">
          <Group gap={10}>
            <Logo size={36} />
            <Text fw={700}>{t('signup.brand')}</Text>
          </Group>
          <Group gap="md">
            <Text fz="sm">
              <Text span fz="sm" visibleFrom="xs">
                {t('signup.have')}{' '}
              </Text>
              <Anchor component={Link} to="/login" fz="sm">
                {t('signup.signIn')}
              </Anchor>
            </Text>
            <LanguageSwitch />
          </Group>
        </Group>
      </Box>
      <Box component="main" maw={1080} mx="auto" px="lg" py="xl">
        <LoadState loaded={loaded}>{({ page, running }) => (page ? <Signup page={page} first={running} /> : <Closed />)}</LoadState>
      </Box>
    </Box>
  );
}

function Closed() {
  const { t } = useTranslation();
  return (
    <Card p="xl" maw={520} mx="auto">
      <Title order={1} fz={tokens.font.size.h2}>
        {t('signup.closed')}
      </Title>
      <Text c="dimmed" mt="xs">
        {t('signup.closedText')}
      </Text>
    </Card>
  );
}

function Signup({ page, first }: { page: CoreModel<'SignupPage'>; first?: Running }) {
  const { t } = useTranslation();
  const [running, setRunning] = useState(first);
  const [secret, setSecret] = useState<Secret>();
  const at = secret ? steps.length : running ? steps.indexOf(running.state.step as (typeof steps)[number]) : 0;
  const enter = (next?: Running) => {
    if (next) sessionStorage.setItem(key, next.token);
    else sessionStorage.removeItem(key);
    setRunning(next);
  };
  const point = (title: string, text?: string) => (
    <Text component="li" lh={1.8}>
      <Text span fw={700}>
        {title}
      </Text>{' '}
      {text}
    </Text>
  );
  return (
    <Box style={{ display: 'flex', flexWrap: 'wrap', gap: 32, alignItems: 'flex-start' }}>
      <Stack gap="md" style={{ flex: '1 1 280px' }}>
        <Title order={1} fz={tokens.font.size.h1}>
          {t('signup.title')}
        </Title>
        <Text c="dimmed" fz="md" lh={1.8}>
          {t('signup.subtitle', { days: String(page.trial_days), students: String(page.trial_students) })}
        </Text>
        <ul style={{ margin: 0, paddingInlineStart: 20 }}>
          {point(t('signup.point.guardians'), t('signup.point.guardiansText'))}
          {point(t('signup.point.data'), t('signup.point.dataText'))}
          {point(t('signup.point.home'))}
        </ul>
      </Stack>
      <Card p="lg" style={{ flex: '2 1 420px', minWidth: 0, borderColor: tokens.color.border }}>
        <Stack gap="lg">
          <Progress at={at} />
          {secret ? (
            <Protect secret={secret} />
          ) : !running ? (
            <Details onStarted={enter} />
          ) : running.state.step === 'password' ? (
            <Password running={running} onCreated={(s) => (enter(undefined), setSecret(s))} onRestart={() => enter(undefined)} />
          ) : (
            <Confirm key={running.state.step} running={running} onChange={(state) => enter({ ...running, state })} onRestart={() => enter(undefined)} />
          )}
        </Stack>
      </Card>
    </Box>
  );
}

function Progress({ at }: { at: number }) {
  const { t } = useTranslation();
  const names = [...steps.map((s) => t(`signup.step.${s}`)), ...(at === steps.length ? [t('signup.step.mfa')] : [])];
  return (
    <div>
      <Group gap={6} wrap="nowrap" aria-hidden>
        {names.map((name, i) => (
          <div key={name} style={{ flex: 1, height: 5, borderRadius: 3, background: i <= at ? tokens.color.primary : tokens.color.border }} />
        ))}
      </Group>
      <Title order={2} fz={tokens.font.size.h3} mt="sm">
        {names[at]}
      </Title>
      <Text fz="sm" c="dimmed">
        {t('signup.step', { n: String(at + 1), total: String(names.length) })}
      </Text>
    </div>
  );
}

/** عمل واحد في كل مرة، وخطؤه بجانبه. */
function useWork() {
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
  return { busy, error, run, clear: () => setError(undefined) };
}

function Details({ onStarted }: { onStarted: (r: Running) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const { busy, error, run } = useWork();
  const [form, setForm] = useState({ ar: '', en: '', registration: '', students: '' as number | string, name: '', email: '', phone: '' });
  const [agreed, setAgreed] = useState(false);
  const fields = error instanceof ApiError ? error.fields : {};
  const phone = normalizePhone(latinDigits(form.phone));
  const registration = latinDigits(form.registration).replace(/\s/g, '');
  const set = (name: keyof typeof form) => (e: { currentTarget: { value: string } }) => setForm({ ...form, [name]: e.currentTarget.value });
  const fix = (name: string) => (fields[name] ? t(`signup.fix.${name}`) : undefined);
  const ready = agreed && !!phone && /^\d{10}$/.test(registration) && form.ar.trim().length >= 3 && form.name.trim().length >= 3 && /\S@\S+\.\S/.test(form.email) && Number(form.students) >= 1;
  const submit = (e: FormEvent) => {
    e.preventDefault();
    void run(async () => {
      try {
        // تحدٍّ جديد لكل إرسال: من ملأ النموذج على مهل لا تنتهي مهلته
        const page = await unwrap(publicCore.GET('/signup'));
        const started = await unwrap(
          publicCore.POST('/signup', {
            body: {
              school_name: { ar: form.ar.trim(), en: form.en.trim() || null },
              commercial_registration: registration,
              students: Number(form.students),
              admin_name: form.name.trim(),
              email: form.email.trim(),
              phone,
              locale,
              terms_version: page.terms_version,
              proof: await solve(page.challenge),
            },
          }),
        );
        onStarted(started);
      } catch (e) {
        if (e instanceof ApiError && e.code === 'terms_changed') setAgreed(false);
        throw e;
      }
    });
  };
  return (
    <form onSubmit={submit} noValidate>
      <Stack gap="md">
        <SimpleGrid cols={{ base: 1, xs: 2 }}>
          <TextInput label={t('signup.schoolAr')} value={form.ar} onChange={set('ar')} error={fix('school_name')} autoComplete="organization" maxLength={100} required />
          <TextInput label={t('signup.schoolEn')} value={form.en} onChange={set('en')} dir="ltr" maxLength={100} />
          <TextInput label={t('signup.cr')} description={t('signup.crHint')} value={form.registration} onChange={set('registration')} error={fix('commercial_registration')} dir="ltr" inputMode="numeric" maxLength={14} required />
          <NumberInput label={t('signup.students')} description={t('signup.studentsHint')} value={form.students} onChange={(students) => setForm({ ...form, students })} error={fix('students')} min={1} max={20000} allowDecimal={false} thousandSeparator="," required />
          <TextInput label={t('signup.name')} value={form.name} onChange={set('name')} error={fix('admin_name')} autoComplete="name" maxLength={100} required />
          <TextInput label={t('signup.email')} description={t('signup.emailHint')} value={form.email} onChange={set('email')} error={fix('email')} type="email" dir="ltr" autoComplete="email" required />
          <TextInput label={t('signup.phone')} description={t('signup.phoneHint')} value={form.phone} onChange={set('phone')} error={fields['phone'] || (form.phone.trim().length >= 10 && !phone) ? t('student.invalidPhone') : undefined} type="tel" dir="ltr" autoComplete="tel" placeholder="05XXXXXXXX" required />
        </SimpleGrid>
        <Checkbox
          checked={agreed}
          onChange={(e) => setAgreed(e.currentTarget.checked)}
          label={<Trans t={t} i18nKey="signup.agree" components={legalLinks()} />}
        />
        {Object.keys(fields).length === 0 && <ErrorAlert error={error} />}
        <Button type="submit" size="lg" loading={busy} disabled={!ready}>
          {t('signup.next')}
        </Button>
        {busy && (
          <Text role="status" fz="sm" c="dimmed" ta="center">
            {t('signup.preparing')}
          </Text>
        )}
      </Stack>
    </form>
  );
}

const resendAfter = 60;

/** رمز البريد، ثم رمز الجوال. رقم الجوال وحده يمكن تغييره هنا؛ من أخطأ بريده يبدأ من جديد. */
function Confirm({ running, onChange, onRestart }: { running: Running; onChange: (s: State) => void; onRestart: () => void }) {
  const { t } = useTranslation();
  const { token, state } = running;
  const { busy, error, run, clear } = useWork();
  const [code, setCode] = useState('');
  const [again, setAgain] = useState(state.code_sent ? resendAfter : 0);
  const [changing, setChanging] = useState(false);
  const [number, setNumber] = useState('');
  const email = state.step === 'email';
  const phone = normalizePhone(latinDigits(number));
  useEffect(() => {
    if (again <= 0) return;
    const timer = setTimeout(() => setAgain(again - 1), 1000);
    return () => clearTimeout(timer);
  }, [again]);

  const verify = (value: string) =>
    run(async () => {
      try {
        const body = { token, code: value };
        onChange(await unwrap(email ? publicCore.POST('/signup/email', { body }) : publicCore.POST('/signup/phone', { body })));
      } catch (e) {
        setCode('');
        throw e;
      }
    });
  const send = (to: string | null = null) =>
    run(async () => {
      const next = await unwrap(email ? publicCore.POST('/signup/email/code', { body: { token } }) : publicCore.POST('/signup/phone/code', { body: { token, phone: to } }));
      setChanging(false);
      setCode('');
      setAgain(next.code_sent ? resendAfter : 0);
      onChange(next);
    });
  const lost = error instanceof ApiError && error.code === 'signup_expired';

  if (changing) {
    return (
      <Stack component="form" onSubmit={(e: FormEvent) => (e.preventDefault(), phone && void send(phone))}>
        <TextInput label={t('signup.phone')} value={number} onChange={(e) => setNumber(e.currentTarget.value)} type="tel" dir="ltr" autoComplete="tel" placeholder="05XXXXXXXX" autoFocus error={number.trim().length >= 10 && !phone ? t('student.invalidPhone') : undefined} />
        <ErrorAlert error={error} />
        <Group>
          <Button type="submit" loading={busy} disabled={!phone}>
            {t('signup.sendTo')}
          </Button>
          <Button variant="subtle" onClick={() => (setChanging(false), clear())}>
            {t('action.back')}
          </Button>
        </Group>
      </Stack>
    );
  }
  return (
    <Stack>
      <Text>{email ? t('signup.emailText', { email: isolate(state.email ?? '') }) : t('signup.phoneText', { phone: localPhone(state.phone ?? '') })}</Text>
      {!state.code_sent && again === 0 && !error && (
        <Alert color="yellow" variant="light">
          {t('signup.notSent')}
        </Alert>
      )}
      <CodeInput value={code} onChange={setCode} onComplete={(value) => void verify(value)} error={!!error} />
      {busy && (
        <Center>
          <Loader size="sm" />
        </Center>
      )}
      <ErrorAlert error={error} />
      <Group justify="space-between">
        <Button variant="subtle" disabled={busy} onClick={() => (email || lost ? onRestart() : (clear(), setChanging(true)))}>
          {t(email || lost ? 'signup.restart' : 'signup.changePhone')}
        </Button>
        {!lost && (
          <Button variant="subtle" disabled={busy || again > 0} onClick={() => void send()}>
            {again > 0 ? t('otp.resendIn', { time: isolate(`${Math.floor(again / 60)}:${String(again % 60).padStart(2, '0')}`) }) : t('otp.resend')}
          </Button>
        )}
      </Group>
    </Stack>
  );
}

function Password({ running, onCreated, onRestart }: { running: Running; onCreated: (s: Secret) => void; onRestart: () => void }) {
  const { t } = useTranslation();
  const navigate = useNavigate();
  const { busy, error, run } = useWork();
  const [password, setPassword] = useState('');
  const [confirm, setConfirm] = useState('');
  const [registration, setRegistration] = useState<string>();
  const code = error instanceof ApiError ? error.code : undefined;
  const weak = error instanceof ApiError && 'password' in error.fields;
  const mismatch = confirm.length > 0 && confirm !== password;
  const login = running.state.email ?? '';
  const submit = (e: FormEvent) => {
    e.preventDefault();
    void run(async () => {
      let created: CoreModel<'SignupCompleted'>;
      try {
        created = await unwrap(publicCore.POST('/signup/complete', { body: { token: running.token, password, commercial_registration: registration ? latinDigits(registration).trim() : null } }));
      } catch (e) {
        if (e instanceof ApiError && e.code === 'registration_used') setRegistration((r) => r ?? '');
        throw e;
      }
      sessionStorage.removeItem(key);
      try {
        const setup = await totpSetup(created.login.mfa_token);
        onCreated({ login, mfaToken: setup.mfaToken, secret: setup.secret, qr: await totpImage(setup.otpauthUri) });
      } catch {
        navigate('/login'); // المدرسة أُنشئت: يدخل بكلمة مروره ويكمل من هناك
      }
    });
  };
  return (
    <form onSubmit={submit} noValidate>
      <Stack gap="md">
        <Text>{t('signup.passwordText', { email: isolate(login) })}</Text>
        <input type="email" autoComplete="username" value={login} readOnly hidden />
        <PasswordInput label={t('auth.password.new')} description={t('auth.password.rules')} value={password} onChange={(e) => setPassword(e.currentTarget.value)} autoComplete="new-password" error={weak ? t('auth.password.weak') : undefined} required />
        <PasswordInput label={t('auth.password.confirm')} value={confirm} onChange={(e) => setConfirm(e.currentTarget.value)} autoComplete="new-password" error={mismatch ? t('auth.password.mismatch') : undefined} required />
        {registration !== undefined && (
          <TextInput label={t('signup.cr')} description={t('signup.crHint')} value={registration} onChange={(e) => setRegistration(e.currentTarget.value)} dir="ltr" inputMode="numeric" maxLength={10} />
        )}
        {!!error && !weak && (
          <Alert color="red" variant="light" role="alert">
            {errorText(error)}{' '}
            {(code === 'email_in_use' || code === 'already_completed') && (
              <Anchor component={Link} to="/login" fz="sm" fw={600}>
                {t('signup.signIn')}
              </Anchor>
            )}
          </Alert>
        )}
        <Button type="submit" size="lg" loading={busy} disabled={!password || confirm !== password}>
          {t('signup.create')}
        </Button>
        {busy && (
          <Text role="status" fz="sm" c="dimmed" ta="center">
            {t('signup.creating')}
          </Text>
        )}
        {(code === 'email_in_use' || code === 'signup_expired') && (
          <Button variant="subtle" onClick={onRestart}>
            {t('signup.restart')}
          </Button>
        )}
      </Stack>
    </form>
  );
}

/** المدرسة جاهزة: يبقى حماية الدخول، ثم إلى صفحتها مباشرة. */
function Protect({ secret }: { secret: Secret }) {
  const { t } = useTranslation();
  const navigate = useNavigate();
  const { busy, error, run } = useWork();
  const [code, setCode] = useState('');
  const finish = (value: string) =>
    run(async () => {
      try {
        await completeMfa('staff', secret.login, secret.mfaToken, value);
        navigate('/', { replace: true });
      } catch (e) {
        setCode('');
        throw e;
      }
    });
  return (
    <Stack component="form" onSubmit={(e: FormEvent) => (e.preventDefault(), void finish(code))}>
      <Text lh={1.8}>{t('signup.mfaText')}</Text>
      <TotpSecret qr={secret.qr} secret={secret.secret} />
      <CodeInput value={code} onChange={setCode} onComplete={(value) => void finish(value)} error={!!error} />
      <ErrorAlert error={error} />
      <Button type="submit" size="lg" loading={busy} disabled={code.length !== 6}>
        {t('signup.enter')}
      </Button>
    </Stack>
  );
}
