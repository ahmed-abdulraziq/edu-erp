import { Alert, Box, Center, Loader, Paper, Stack, Text, Title } from '@mantine/core';
import { useCallback, useEffect, useState, useSyncExternalStore, type ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { Navigate, useLocation } from 'react-router';
import { ApiError } from '../api/client';
import { sessions, type App } from '../auth/session';
import i18n from '../i18n';
import { tokens } from '../theme/tokens';
import { LanguageSwitch } from './locale';

/** رسالة الخطأ برمزه الثابت من الخادم، وإلا رسالة عامة. */
export function errorText(error: unknown): string {
  const code = error instanceof ApiError ? error.code : 'generic';
  const key = `error.${code}`;
  return i18n.exists(key) ? i18n.t(key) : i18n.t('error.generic');
}

export function ErrorAlert({ error }: { error: unknown }) {
  if (!error) return null;
  return (
    <Alert color="red" variant="light" role="alert">
      {errorText(error)}
    </Alert>
  );
}

export function Logo({ size = 56 }: { size?: number }) {
  return (
    <Center
      aria-hidden
      w={size}
      h={size}
      style={{ borderRadius: size / 4, background: tokens.color.primary, color: '#fff', fontWeight: 700, fontSize: size / 2.2 }}
    >
      م
    </Center>
  );
}

/** صفحات الدخول وما حولها: بطاقة في الوسط، ومبدّل اللغة في أعلاها. */
export function AuthLayout({ title, subtitle, children }: { title: string; subtitle?: string; children: ReactNode }) {
  return (
    <Box mih="100vh" p="md" style={{ display: 'flex', flexDirection: 'column' }}>
      <Box style={{ display: 'flex', justifyContent: 'flex-end' }}>
        <LanguageSwitch variant="subtle" />
      </Box>
      <Center style={{ flex: 1 }}>
        <Paper withBorder radius="lg" p="xl" w="100%" maw={440} style={{ borderColor: tokens.color.border }}>
          <Stack gap="lg">
            <Logo />
            <div>
              <Title order={1} fz={tokens.font.size.h1}>
                {title}
              </Title>
              {subtitle && (
                <Text c="dimmed" mt={6} fz={tokens.font.size.body} lh={1.7}>
                  {subtitle}
                </Text>
              )}
            </div>
            {children}
          </Stack>
        </Paper>
      </Center>
    </Box>
  );
}

export function useSession(app: App) {
  return useSyncExternalStore(sessions.subscribe, () => sessions.get(app)?.accessToken ?? null);
}

/** صفحات تحتاج جلسة: بدونها إلى صفحة الدخول، ثم العودة إلى الصفحة نفسها. */
export function RequireSession({ app, children }: { app: App; children: ReactNode }) {
  const token = useSession(app);
  const location = useLocation();
  if (!token) return <Navigate to={app === 'staff' ? '/login' : `/${app}/login`} replace state={{ from: location.pathname }} />;
  return children;
}

export interface Loaded<T> {
  data?: T;
  error?: unknown;
  loading: boolean;
  reload: () => void;
}

export function useLoad<T>(load: () => Promise<T>, deps: unknown[]): Loaded<T> {
  const [state, setState] = useState<{ data?: T; error?: unknown; loading: boolean }>({ loading: true });
  const [version, setVersion] = useState(0);
  useEffect(() => {
    let alive = true;
    setState((s) => ({ ...s, loading: true }));
    load().then(
      (data) => alive && setState({ data, loading: false }),
      (error: unknown) => alive && setState({ error, loading: false }),
    );
    return () => {
      alive = false;
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [...deps, version]);
  const reload = useCallback(() => setVersion((v) => v + 1), []);
  return { ...state, reload };
}

export function LoadState<T>({ loaded, children }: { loaded: Loaded<T>; children: (data: T) => ReactNode }) {
  const { t } = useTranslation();
  if (loaded.loading && loaded.data === undefined) {
    return (
      <Center py="xl">
        <Loader size="sm" aria-label="loading" />
      </Center>
    );
  }
  if (loaded.error) {
    return (
      <Alert color="red" variant="light" role="alert" title={errorText(loaded.error)}>
        <Text component="button" type="button" onClick={loaded.reload} c="brand" style={{ background: 'none', border: 0, cursor: 'pointer' }}>
          {t('action.retry')}
        </Text>
      </Alert>
    );
  }
  return children(loaded.data as T);
}
