import { Anchor, Button, Center, Group, Loader, PasswordInput, Stack, Text, TextInput } from '@mantine/core';
import { useEffect, useState, type FormEvent } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useLocation, useNavigate } from 'react-router';
import { ApiError } from '../../api/client';
import { completeMfa, passwordStep, resendSms, totpSetup } from '../../auth/login';
import type { App } from '../../auth/session';
import { CodeInput } from '../../components/CodeInput';
import { AuthLayout, ErrorAlert } from '../../components/common';
import { totpImage, TotpSecret } from '../../components/TotpSecret';
import { tokens } from '../../theme/tokens';

type Step =
  | { step: 'password' }
  | { step: 'verify'; mfaToken: string }
  | { step: 'enroll'; mfaToken: string; secret: string; qr: string }
  | { step: 'sms'; mfaToken: string; phoneHint: string }
  | { step: 'device'; mfaToken: string };

const resendSeconds = 60;

export function LoginPage({ app }: { app: App }) {
  const { t } = useTranslation();
  const navigate = useNavigate();
  const location = useLocation();
  const home = app === 'ops' ? '/ops' : '/';
  const target = (location.state as { from?: string } | null)?.from ?? home;

  const [login, setLogin] = useState('');
  const [password, setPassword] = useState('');
  const [code, setCode] = useState('');
  const [state, setState] = useState<Step>({ step: 'password' });
  const [error, setError] = useState<unknown>();
  const [busy, setBusy] = useState(false);
  const [resendIn, setResendIn] = useState(0);

  useEffect(() => {
    if (resendIn <= 0) return undefined;
    const timer = setTimeout(() => setResendIn((s) => s - 1), 1000);
    return () => clearTimeout(timer);
  }, [resendIn]);

  async function run(action: () => Promise<void>) {
    setBusy(true);
    setError(undefined);
    try {
      await action();
    } catch (e) {
      setError(e);
      if (e instanceof ApiError && e.code === 'invalid_mfa_token') setState({ step: 'password' });
      setCode('');
    } finally {
      setBusy(false);
    }
  }

  const finish = (mfaToken: string, value?: string) =>
    run(async () => {
      await completeMfa(app, login, mfaToken, value);
      navigate(target, { replace: true });
    });

  const submitPassword = (e: FormEvent) => {
    e.preventDefault();
    void run(async () => {
      const step = await passwordStep(login.trim(), password);
      setPassword('');
      if (step.mode === 'enroll') {
        const setup = await totpSetup(step.mfaToken);
        setState({ step: 'enroll', mfaToken: setup.mfaToken, secret: setup.secret, qr: await totpImage(setup.otpauthUri) });
      } else if (step.mode === 'sms') {
        setState({ step: 'sms', mfaToken: step.mfaToken, phoneHint: step.phoneHint ?? '' });
        setResendIn(resendSeconds);
      } else if (step.mode === 'device') {
        setState({ step: 'device', mfaToken: step.mfaToken });
        await completeMfa(app, login.trim(), step.mfaToken);
        navigate(target, { replace: true });
      } else {
        setState({ step: 'verify', mfaToken: step.mfaToken });
      }
    });
  };

  const title = app === 'ops' ? t('auth.ops.title') : t('auth.staff.title');
  const subtitle = app === 'ops' ? t('auth.ops.subtitle') : undefined;

  if (state.step === 'password') {
    return (
      <AuthLayout title={title} subtitle={subtitle}>
        <form onSubmit={submitPassword} noValidate>
          <Stack gap="md">
            <ErrorAlert error={error} />
            <TextInput label={t('auth.login')} value={login} onChange={(e) => setLogin(e.currentTarget.value)} autoComplete="username" required dir="auto" />
            <PasswordInput label={t('auth.password')} value={password} onChange={(e) => setPassword(e.currentTarget.value)} autoComplete="current-password" required />
            <Button type="submit" loading={busy} disabled={!login || !password} fullWidth>
              {t('auth.signIn')}
            </Button>
            <Anchor component={Link} to="/forgot-password" fz="sm">
              {t('auth.forgot')}
            </Anchor>
            {app === 'staff' && (
              <Text fz="sm" pt="md" style={{ borderTop: `1px solid ${tokens.color.divider}` }}>
                {t('auth.newSchool')}{' '}
                <Anchor component={Link} to="/signup" fz="sm">
                  {t('auth.startTrial')}
                </Anchor>
                <br />
                <Anchor component={Link} to="/plans" fz="sm">
                  {t('login.plans')}
                </Anchor>
              </Text>
            )}
          </Stack>
        </form>
      </AuthLayout>
    );
  }

  if (state.step === 'device') {
    return (
      <AuthLayout title={title}>
        <ErrorAlert error={error} />
        <Group gap="sm">
          <Loader size="sm" />
          <Text>{t('auth.mfa.device')}</Text>
        </Group>
      </AuthLayout>
    );
  }

  const heading = state.step === 'enroll' ? t('auth.mfa.enrollTitle') : state.step === 'sms' ? t('auth.mfa.smsTitle') : t('auth.mfa.verifyTitle');
  const hint =
    state.step === 'enroll' ? t('auth.mfa.enrollHint')
    : state.step === 'sms' ? t('auth.mfa.smsHint', { phone: `\u2066${state.phoneHint}\u2069` })
    : t('auth.mfa.verifyHint');

  return (
    <AuthLayout title={heading} subtitle={hint}>
      <form
        onSubmit={(e) => {
          e.preventDefault();
          void finish(state.mfaToken, code);
        }}
      >
        <Stack gap="md">
          <ErrorAlert error={error} />
          {state.step === 'enroll' && (
            <TotpSecret qr={state.qr} secret={state.secret} />
          )}
          <CodeInput value={code} onChange={setCode} onComplete={(value) => void finish(state.mfaToken, value)} error={Boolean(error)} />
          {state.step === 'sms' && (
            <Center>
              {resendIn > 0 ? (
                <Text fz="sm" c="dimmed">
                  {t('otp.resendIn', { time: `0:${String(resendIn).padStart(2, '0')}` })}
                </Text>
              ) : (
                <Anchor
                  component="button"
                  type="button"
                  fz="sm"
                  onClick={() =>
                    void run(async () => {
                      const next = await resendSms(state.mfaToken);
                      setState({ step: 'sms', mfaToken: next.mfaToken, phoneHint: next.phoneHint ?? state.phoneHint });
                      setResendIn(resendSeconds);
                    })
                  }
                >
                  {t('otp.resend')}
                </Anchor>
              )}
            </Center>
          )}
          <Button type="submit" loading={busy} disabled={code.length !== 6} fullWidth>
            {t('auth.mfa.confirm')}
          </Button>
          <Anchor component="button" type="button" fz="sm" onClick={() => setState({ step: 'password' })}>
            {t('action.back')}
          </Anchor>
        </Stack>
      </form>
    </AuthLayout>
  );
}
