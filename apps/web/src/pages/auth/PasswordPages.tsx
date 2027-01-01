import { Anchor, Alert, Button, PasswordInput, Stack, TextInput } from '@mantine/core';
import { useState, type FormEvent } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useLocation, useSearchParams } from 'react-router';
import { ApiError, publicCore, unwrap } from '../../api/client';
import { AuthLayout, ErrorAlert } from '../../components/common';

export function ForgotPasswordPage() {
  const { t } = useTranslation();
  const [login, setLogin] = useState('');
  const [sent, setSent] = useState(false);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();

  const submit = async (e: FormEvent) => {
    e.preventDefault();
    setBusy(true);
    setError(undefined);
    try {
      await unwrap(publicCore.POST('/auth/password/forgot', { body: { login: login.trim() } }));
      setSent(true);
    } catch (err) {
      setError(err);
    } finally {
      setBusy(false);
    }
  };

  return (
    <AuthLayout title={t('auth.forgot.title')} subtitle={t('auth.forgot.hint')}>
      {sent ? (
        <Alert color="brand" variant="light" role="status">
          {t('auth.forgot.sent')}
        </Alert>
      ) : (
        <form onSubmit={submit}>
          <Stack gap="md">
            <ErrorAlert error={error} />
            <TextInput label={t('auth.login')} value={login} onChange={(e) => setLogin(e.currentTarget.value)} required dir="auto" />
            <Button type="submit" loading={busy} disabled={!login} fullWidth>
              {t('auth.forgot.send')}
            </Button>
          </Stack>
        </form>
      )}
      <Anchor component={Link} to="/login" fz="sm">
        {t('auth.toLogin')}
      </Anchor>
    </AuthLayout>
  );
}

/** تعيين كلمة مرور برمز من رابط: لقبول الدعوة، ولاستعادة كلمة المرور. */
function SetPasswordPage({ kind }: { kind: 'invitation' | 'reset' }) {
  const { t } = useTranslation();
  const { hash } = useLocation();
  const [params] = useSearchParams();
  // بعد # فلا يصل سجل أي خادم. وما أُرسل قبل ذلك كان بعد ?
  const token = new URLSearchParams(hash.slice(1)).get('token') ?? params.get('token') ?? '';
  const [password, setPassword] = useState('');
  const [confirm, setConfirm] = useState('');
  const [done, setDone] = useState(false);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const mismatch = confirm.length > 0 && confirm !== password;
  const weak = error instanceof ApiError && error.code === 'validation' && 'password' in error.fields;

  const submit = async (e: FormEvent) => {
    e.preventDefault();
    if (mismatch) return;
    setBusy(true);
    setError(undefined);
    try {
      const body = { token, password };
      await unwrap(
        kind === 'invitation'
          ? publicCore.POST('/auth/invitations/accept', { body })
          : publicCore.POST('/auth/password/reset', { body }),
      );
      setDone(true);
    } catch (err) {
      setError(err);
    } finally {
      setBusy(false);
    }
  };

  const title = kind === 'invitation' ? t('auth.invite.title') : t('auth.reset.title');
  return (
    <AuthLayout title={title} subtitle={done ? undefined : kind === 'invitation' ? t('auth.invite.hint') : undefined}>
      {done ? (
        <Stack gap="md">
          <Alert color="brand" variant="light" role="status">
            {kind === 'invitation' ? t('auth.invite.done') : t('auth.reset.done')}
          </Alert>
          <Button component={Link} to="/login" fullWidth>
            {t('auth.toLogin')}
          </Button>
        </Stack>
      ) : (
        <form onSubmit={submit} noValidate>
          <Stack gap="md">
            {!weak && <ErrorAlert error={error} />}
            <PasswordInput
              label={t('auth.password.new')}
              description={t('auth.password.rules')}
              value={password}
              onChange={(e) => setPassword(e.currentTarget.value)}
              autoComplete="new-password"
              error={weak ? t('auth.password.weak') : undefined}
              required
            />
            <PasswordInput
              label={t('auth.password.confirm')}
              value={confirm}
              onChange={(e) => setConfirm(e.currentTarget.value)}
              autoComplete="new-password"
              error={mismatch ? t('auth.password.mismatch') : undefined}
              required
            />
            <Button type="submit" loading={busy} disabled={!token || !password || mismatch} fullWidth>
              {kind === 'invitation' ? t('auth.invite.accept') : t('action.save')}
            </Button>
          </Stack>
        </form>
      )}
    </AuthLayout>
  );
}

export const AcceptInvitationPage = () => <SetPasswordPage kind="invitation" />;
export const ResetPasswordPage = () => <SetPasswordPage kind="reset" />;
