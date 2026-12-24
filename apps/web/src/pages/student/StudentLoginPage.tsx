import { Anchor, Button, PasswordInput, Stack, Text, TextInput } from '@mantine/core';
import { useState, type FormEvent } from 'react';
import { useTranslation } from 'react-i18next';
import { useNavigate } from 'react-router';
import { requestToken } from '../../api/client';
import { clientIdOf, sessions } from '../../auth/session';
import { AuthLayout, ErrorAlert } from '../../components/common';

const minPassword = 8;

/** دخول الطالب: اسمه وكلمة مروره، أو رمز أول مرة من ولي أمره مع كلمة مرور يختارها. */
export function StudentLoginPage() {
  const { t } = useTranslation();
  const navigate = useNavigate();
  const [first, setFirst] = useState(false);
  const [username, setUsername] = useState('');
  const [password, setPassword] = useState('');
  const [code, setCode] = useState('');
  const [again, setAgain] = useState('');
  const [error, setError] = useState<unknown>();
  const [busy, setBusy] = useState(false);
  const mismatch = first && again.length > 0 && again !== password;
  const ready = !!username.trim() && (first ? !!code.trim() && password.length >= minPassword && again === password : !!password);

  const submit = async (e: FormEvent) => {
    e.preventDefault();
    if (!ready) return;
    setBusy(true);
    setError(undefined);
    try {
      const tokens = await requestToken({
        grant_type: 'urn:edu-erp:grant-type:student',
        client_id: clientIdOf('student'),
        username: username.trim(),
        ...(first ? { code: code.trim(), new_password: password } : { password }),
      });
      sessions.set('student', { accessToken: tokens.accessToken, refreshToken: tokens.refreshToken, expiresAt: tokens.expiresAt });
      navigate('/student', { replace: true });
    } catch (x) {
      setError(x);
      setBusy(false);
    }
  };
  const swap = () => {
    setFirst(!first);
    setPassword('');
    setAgain('');
    setError(undefined);
  };

  return (
    <AuthLayout title={t('student.portal')} subtitle={t(first ? 'student.login.firstHint' : 'student.login.hint')}>
      <form onSubmit={(e) => void submit(e)} noValidate>
        <Stack gap="md">
          <ErrorAlert error={error} />
          <TextInput label={t('student.login.username')} dir="ltr" value={username} onChange={(e) => setUsername(e.currentTarget.value)} autoComplete="username" autoCapitalize="none" spellCheck={false} />
          {first && <TextInput label={t('student.login.code')} dir="ltr" placeholder="7K4M-29QX" value={code} onChange={(e) => setCode(e.currentTarget.value)} autoComplete="one-time-code" autoCapitalize="characters" spellCheck={false} />}
          <PasswordInput
            key={String(first)}
            label={t(first ? 'student.login.newPassword' : 'auth.password')}
            description={first ? t('student.login.passwordRule') : undefined}
            value={password}
            onChange={(e) => setPassword(e.currentTarget.value)}
            autoComplete={first ? 'new-password' : 'current-password'}
          />
          {first && <PasswordInput label={t('student.login.again')} value={again} error={mismatch ? t('student.login.mismatch') : undefined} onChange={(e) => setAgain(e.currentTarget.value)} autoComplete="new-password" />}
          <Button type="submit" loading={busy} disabled={!ready} fullWidth>
            {t('auth.signIn')}
          </Button>
          <Anchor component="button" type="button" fz="sm" onClick={swap}>
            {t(first ? 'student.login.haveAccount' : 'student.login.first')}
          </Anchor>
          {!first && (
            <Text fz="sm" c="dimmed">
              {t('student.login.forgot')}
            </Text>
          )}
        </Stack>
      </form>
    </AuthLayout>
  );
}
