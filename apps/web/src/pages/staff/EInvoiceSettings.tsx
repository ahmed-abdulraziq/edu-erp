import { Alert, Badge, Button, Group, SimpleGrid, Stack, Text, TextInput } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { ApiError, staffApi, unwrap, type SisModel } from '../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { can, useMe } from './StaffShell';
import { Card, CardTitle, formatDate, PageHeader } from './ui';

type Status = SisModel<'EInvoiceStatus'>;
type Seller = SisModel<'SellerDetails'>;

const blank: Seller = { registration_name: '', vat_number: '', commercial_registration: '', street: '', building_number: '', district: '', city: '', postal_zone: '' };
const latin = new Set<keyof Seller>(['vat_number', 'commercial_registration', 'building_number', 'postal_zone']);
const patterns: Partial<Record<keyof Seller, RegExp>> = { vat_number: /^3\d{13}3$/, commercial_registration: /^\d{10}$/, building_number: /^\d{4}$/, postal_zone: /^\d{5}$/ };

/** بيانات البائع على الفاتورة، والتسجيل لدى منصة فاتورة برمز المرة الواحدة، وحال الإبلاغ. */
export function EInvoiceSettings() {
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/einvoice/status')), []);
  const [current, setCurrent] = useState<Status>();
  return <LoadState loaded={loaded}>{(first) => <Settings status={current ?? first} onChange={setCurrent} />}</LoadState>;
}

function Settings({ status, onChange }: { status: Status; onChange: (s: Status) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const editable = can(useMe(), 'sis.fees', 'sis.fees.manage');
  const [seller, setSeller] = useState<Seller>(status.seller ?? blank);
  const [otp, setOtp] = useState('');
  const [error, setError] = useState<unknown>();
  const [saved, setSaved] = useState(false);
  const [busy, setBusy] = useState(false);
  const run = async (call: () => Promise<Status>) => {
    setBusy(true);
    setSaved(false);
    setError(undefined);
    try {
      onChange(await call());
      setSaved(true);
      setOtp('');
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  const fields = error instanceof ApiError ? error.fields : {};
  const wrong = (key: keyof Seller) => (seller[key] !== '' && patterns[key] && !patterns[key].test(seller[key])) || !!fields[key];
  const complete = (Object.keys(blank) as (keyof Seller)[]).every((k) => seller[k].trim() !== '' && !wrong(k));
  const stub = status.environment === 'stub';

  return (
    <Stack gap="lg">
      <PageHeader
        title={t('einvoice.title')}
        subtitle={t('einvoice.subtitle')}
        actions={
          <Badge size="lg" radius="sm" variant="light" color={status.problem ? 'yellow' : 'teal'}>
            {status.problem ? t(`einvoice.problem.${status.problem}`) : t('einvoice.ready')}
          </Badge>
        }
      />
      {stub && (
        <Alert variant="light" color="yellow">
          {t(status.trial ? 'einvoice.trial' : 'einvoice.stub')}
        </Alert>
      )}
      <ErrorAlert error={error} />
      {saved && (
        <Alert variant="light" color="teal" role="status">
          {t('action.saved')}
        </Alert>
      )}
      <Card>
        <CardTitle>{t('einvoice.seller')}</CardTitle>
        <Stack p="lg">
          <SimpleGrid cols={{ base: 1, sm: 2 }}>
            {(Object.keys(blank) as (keyof Seller)[]).map((key) => (
              <TextInput
                key={key}
                label={t(`einvoice.seller.${key}`)}
                dir={latin.has(key) ? 'ltr' : undefined}
                inputMode={latin.has(key) ? 'numeric' : undefined}
                value={seller[key]}
                disabled={!editable}
                error={wrong(key) ? t(`einvoice.seller.${key}.error`, { defaultValue: t('error.validation') }) : undefined}
                onChange={(e) => setSeller({ ...seller, [key]: e.currentTarget.value })}
              />
            ))}
          </SimpleGrid>
          {editable && (
            <Group>
              <Button loading={busy} disabled={!complete} onClick={() => run(() => unwrap(staffApi.sis.PUT('/einvoice/seller', { body: seller })))}>
                {t('action.save')}
              </Button>
              <Text fz="sm" c="dimmed">
                {t('einvoice.sellerNote')}
              </Text>
            </Group>
          )}
        </Stack>
      </Card>
      <Card>
        <CardTitle>{t('einvoice.registration')}</CardTitle>
        <Stack p="lg">
          {status.certificate_expires_at ? (
            <Text>{t('einvoice.certificateUntil', { date: formatDate(status.certificate_expires_at, locale) })}</Text>
          ) : (
            <Text c="dimmed">{t('einvoice.notRegistered')}</Text>
          )}
          {editable && !stub && status.seller && (
            <>
              <Text fz="sm" c="dimmed">
                {t('einvoice.otpNote')}
              </Text>
              <Group align="flex-end">
                <TextInput label={t('einvoice.otp')} dir="ltr" inputMode="numeric" maxLength={6} value={otp} onChange={(e) => setOtp(e.currentTarget.value.replace(/\D/g, ''))} />
                <Button loading={busy} disabled={otp.length !== 6} onClick={() => run(() => unwrap(staffApi.sis.POST('/einvoice/registration', { body: { otp } })))}>
                  {t(status.certificate_expires_at ? 'einvoice.renew' : 'einvoice.register')}
                </Button>
              </Group>
            </>
          )}
          <Text>
            {t('einvoice.counts', { reported: String(status.reported_count), pending: String(status.pending_count), rejected: String(status.rejected_count) })}
          </Text>
          {status.overdue_count > 0 && (
            <Alert color="red" variant="light">
              {t('einvoice.overdue', { count: String(status.overdue_count) })}
            </Alert>
          )}
        </Stack>
      </Card>
    </Stack>
  );
}
