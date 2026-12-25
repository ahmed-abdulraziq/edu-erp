import { Badge, Button, Checkbox, Group, Modal, Stack, Text } from '@mantine/core';
import { useClipboard } from '@mantine/hooks';
import { useState, type ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { staffApi, unwrap, type CoreModel } from '../../../api/client';
import { ErrorAlert } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { tokens } from '../../../theme/tokens';
import { money } from '../money';
import { formatDate, isolate, Ltr } from '../ui';

export type Subscription = CoreModel<'SubscriptionView'>;
export type Bill = CoreModel<'BillItem'>;

const stageColor: Record<string, string> = { trial: 'blue', active: 'teal', grace: 'yellow', read_only: 'orange', suspended: 'red', cancelled: 'gray', terminated: 'gray' };

export function StageBadge({ state }: { state: string }) {
  const { t } = useTranslation();
  return (
    <Badge size="lg" radius="sm" variant="light" color={stageColor[state] ?? 'gray'} data-testid="stage">
      {t(`ops.state.${state}`, { defaultValue: state })}
    </Badge>
  );
}

/** الشاشة تعرض آخر يوم في الفترة، والخادم يعطي أول يوم بعدها. */
export function dayBefore(iso: string): string {
  const day = new Date(`${iso}T00:00:00Z`);
  day.setUTCDate(day.getUTCDate() - 1);
  return day.toISOString().slice(0, 10);
}

const today = () => new Intl.DateTimeFormat('en-CA', { timeZone: 'Asia/Riyadh' }).format(new Date());

export const isLate = (bill: Bill) => bill.outstanding > 0 && bill.due_on < today();

/** الأقدم استحقاقًا أولًا: هي ما يُدفع ليعود الاشتراك. */
export const unpaid = (invoices: Bill[]) => invoices.filter((b) => b.outstanding > 0).sort((a, b) => a.due_on.localeCompare(b.due_on));

export function BillStatus({ bill }: { bill: Bill }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [color, text] =
    bill.outstanding > 0
      ? isLate(bill)
        ? ['red', t('sub.bill.late')]
        : ['blue', t('sub.bill.due', { date: formatDate(bill.due_on, locale) })]
      : bill.credited >= bill.total
        ? ['gray', t('sub.bill.cancelled')]
        : ['teal', t('sub.bill.paid')];
  return (
    <Badge variant="light" color={color} radius="sm" tt="none" miw="max-content">
      {text}
    </Badge>
  );
}

/** ما الفاتورة عنه، وفترتها. */
export function BillReason({ bill }: { bill: Bill }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  return (
    <>
      <Text fz="sm">{t(`sub.reason.${bill.reason}`)}</Text>
      <Text fz="xs" c="dimmed">
        {t('sub.period', { from: formatDate(bill.period_start, locale), to: formatDate(dayBefore(bill.period_end), locale) })}
      </Text>
    </>
  );
}

export function Row({ label, value, strong }: { label: ReactNode; value: ReactNode; strong?: boolean }) {
  return (
    <Group justify="space-between" wrap="nowrap" align="baseline" py={8} style={{ borderTop: `1px solid ${tokens.color.divider}` }}>
      <Text fz="sm" c="dimmed">
        {label}
      </Text>
      <Text fz="sm" fw={strong ? 700 : 500} ta="end" component="div" style={{ overflowWrap: 'anywhere' }}>
        {value}
      </Text>
    </Group>
  );
}

export function SadadCopy({ number }: { number: string }) {
  const { t } = useTranslation();
  const clipboard = useClipboard({ timeout: 2500 });
  return (
    <Button variant="default" onClick={() => clipboard.copy(number)}>
      {t(clipboard.copied ? 'sadad.copied' : 'sub.pay.copySadad')}
    </Button>
  );
}

export const sadadText = (number: string) => <Ltr>{number.replace(/(\d{4})(?=\d)/g, '$1 ')}</Ltr>;

/** الدفع بالبطاقة في صفحة البوابة ثم العودة إلى هنا، أو برقم سداد من تطبيق البنك. */
export function PayModal({ bill, card, onClose }: { bill: Bill; card: boolean; onClose: () => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [save, setSave] = useState(true);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const pay = async () => {
    setBusy(true);
    setError(undefined);
    try {
      const page = await unwrap(staffApi.core.POST('/subscription/invoices/{id}/card', { params: { path: { id: bill.id } }, body: { save_card: save } }));
      window.location.assign(page.url);
    } catch (e) {
      setError(e);
      setBusy(false);
    }
  };
  return (
    <Modal opened onClose={onClose} title={t('sub.pay.title', { number: isolate(bill.number) })} centered>
      <Stack>
        <div>
          <Row label={t('sub.pay.amount')} value={t('money.sar', { amount: money(bill.outstanding) })} strong />
          {bill.sadad && (
            <>
              <Row label={t('sadad.number')} value={sadadText(bill.sadad.number)} />
              {bill.sadad.biller_name && <Row label={t('sadad.biller')} value={[bill.sadad.biller_name, bill.sadad.biller_code].filter(Boolean).join(' · ')} />}
              <Row label={t('sadad.validUntil')} value={formatDate(bill.sadad.expires_on, locale)} />
            </>
          )}
        </div>
        <ErrorAlert error={error} />
        {card && (
          <>
            <Checkbox checked={save} onChange={(e) => setSave(e.currentTarget.checked)} label={t('sub.pay.save')} description={t('sub.pay.saveHint')} />
            <Button loading={busy} onClick={pay}>
              {t('sub.pay.card')}
            </Button>
          </>
        )}
        {bill.sadad && <SadadCopy number={bill.sadad.number} />}
        {!card && !bill.sadad && <Text fz="sm">{t('sub.pay.transfer')}</Text>}
      </Stack>
    </Modal>
  );
}
