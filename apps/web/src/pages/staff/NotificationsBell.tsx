import { ActionIcon, Button, Indicator, Popover, ScrollArea, Text, UnstyledButton } from '@mantine/core';
import { useEffect, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { useNavigate } from 'react-router';
import { staffApi, unwrap, type CoreModel } from '../../api/client';
import { ErrorAlert } from '../../components/common';
import { useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { tokens } from '../../theme/tokens';
import { timeOf } from './money';
import { formatDate, isolate } from './ui';

type Item = CoreModel<'InboxItem'>;
const EVERY = 60_000;

/** أين تقود الإشعارات: كشف الشعبة في تذكير الحضور. */
const linkOf = (item: Item) => (item.refs.section_id ? `/attendance/${item.refs.section_id}` : null);

/** جرس الإشعارات: عدد غير المقروء يُسأل عنه كل دقيقة وعند العودة إلى الصفحة، وفتحه يقرؤها. */
export function NotificationsBell() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const navigate = useNavigate();
  const [unread, setUnread] = useState(0);
  const [opened, setOpened] = useState(false);
  const [items, setItems] = useState<Item[] | null>(null);
  const [next, setNext] = useState<string | null>(null);
  const [error, setError] = useState<unknown>();

  useEffect(() => {
    let live = true;
    const ask = async () => {
      if (document.visibilityState === 'hidden') return;
      try {
        const { unread: count } = await unwrap(staffApi.core.GET('/me/notifications/unread'));
        if (live) setUnread(count);
      } catch {
        // انقطاع عابر: السؤال التالي بعد دقيقة
      }
    };
    void ask();
    const timer = setInterval(ask, EVERY);
    document.addEventListener('visibilitychange', ask);
    return () => {
      live = false;
      clearInterval(timer);
      document.removeEventListener('visibilitychange', ask);
    };
  }, []);

  const load = async (before?: string) => {
    setError(undefined);
    try {
      const page = await unwrap(staffApi.core.GET('/me/notifications', { params: { query: { before, limit: 20 } } }));
      setItems((old) => (before ? [...(old ?? []), ...page.items] : page.items));
      setNext(page.next);
      if (page.unread > 0) await unwrap(staffApi.core.POST('/me/notifications/read', { body: { ids: null } }));
      setUnread(0);
    } catch (e) {
      setError(e);
    }
  };

  const toggle = (open: boolean) => {
    setOpened(open);
    if (open) void load();
  };

  return (
    <Popover opened={opened} onChange={toggle} width={340} position="bottom-end" shadow="md" radius="lg" trapFocus>
      <Popover.Target>
        <Indicator label={unread > 99 ? '99+' : unread} size={18} disabled={unread === 0} color="red" offset={6}>
          <ActionIcon variant="subtle" color="gray" size={tokens.size.control} onClick={() => toggle(!opened)} aria-label={unread > 0 ? t('bell.unread', { count: String(unread) }) : t('bell.open')} aria-expanded={opened}>
            <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" aria-hidden>
              <path d="M18 8a6 6 0 1 0-12 0c0 7-3 8-3 8h18s-3-1-3-8M10.3 20a2 2 0 0 0 3.4 0" />
            </svg>
          </ActionIcon>
        </Indicator>
      </Popover.Target>
      <Popover.Dropdown p={0} aria-label={t('bell.open')}>
        <Text fw={700} px="md" py="sm" style={{ borderBottom: `1px solid ${tokens.color.divider}` }}>
          {t('bell.open')}
        </Text>
        <ErrorAlert error={error} />
        <ScrollArea.Autosize mah={420}>
          {items?.length === 0 && (
            <Text c="dimmed" fz="sm" p="md">
              {t('bell.empty')}
            </Text>
          )}
          {items?.map((item) => {
            const link = linkOf(item);
            return (
              <UnstyledButton key={item.id} component={link ? 'button' : 'div'} onClick={link ? () => (setOpened(false), navigate(link)) : undefined} px="md" py="sm" w="100%"
                style={{ borderBottom: `1px solid ${tokens.color.divider}`, background: item.read ? undefined : tokens.color.primarySoft, cursor: link ? 'pointer' : 'default' }}>
                <Text fz="sm" fw={item.read ? 500 : 700}>
                  {localized(item.title, locale)}
                </Text>
                <Text fz="sm">{localized(item.body, locale)}</Text>
                <Text fz="xs" c="dimmed" mt={2}>
                  {formatDate(item.sent_at, locale)} · {isolate(timeOf(item.sent_at))}
                </Text>
              </UnstyledButton>
            );
          })}
          {next !== null && (
            <Button variant="subtle" fullWidth onClick={() => load(next)}>
              {t('bell.more')}
            </Button>
          )}
        </ScrollArea.Autosize>
      </Popover.Dropdown>
    </Popover>
  );
}
