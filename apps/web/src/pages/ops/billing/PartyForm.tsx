import { Button, PasswordInput, SimpleGrid, Stack, TextInput } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { ApiError, type CoreModel } from '../../../api/client';
import { ErrorAlert } from '../../../components/common';

type Party = CoreModel<'PartyDetails'>;
const names = ['name', 'vat_number', 'commercial_registration', 'street', 'building_number', 'district', 'city', 'postal_zone'] as const;
const numeric = new Set<string>(['vat_number', 'commercial_registration', 'building_number', 'postal_zone']);

/** بيانات طرف في فاتورة ضريبية: نحن بائعًا، أو المدرسة مشتريًا. */
export function PartyForm({ party, otp, action, onSubmit }: { party: Party | null; otp?: boolean; action: string; onSubmit: (party: Party, otp: string) => Promise<unknown> }) {
  const { t } = useTranslation();
  const [values, setValues] = useState<Record<string, string>>(() => Object.fromEntries(names.map((n) => [n, party?.[n] ?? ''])));
  const [code, setCode] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const fields = error instanceof ApiError ? Object.keys(error.fields) : [];
  const bad = (name: string) => (fields.some((f) => f === name || f.endsWith(`.${name}`)) ? t('ops.party.check') : undefined);
  const submit = async () => {
    setBusy(true);
    setError(undefined);
    try {
      await onSubmit({ ...(values as unknown as Party), vat_number: values.vat_number?.trim() || null }, code.trim());
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  return (
    <Stack component="form" onSubmit={(e) => { e.preventDefault(); void submit(); }}>
      <SimpleGrid cols={{ base: 1, xs: 2 }}>
        {names.map((n) => (
          <TextInput
            key={n}
            label={t(`ops.party.${n}`)}
            dir={numeric.has(n) ? 'ltr' : undefined}
            inputMode={numeric.has(n) ? 'numeric' : undefined}
            value={values[n]}
            error={bad(n)}
            onChange={(e) => {
              const { value } = e.currentTarget;
              setValues((v) => ({ ...v, [n]: value }));
            }}
          />
        ))}
      </SimpleGrid>
      {otp && <PasswordInput label={t('ops.seller.otp')} description={t('ops.seller.otpHint')} dir="ltr" autoComplete="off" value={code} onChange={(e) => setCode(e.currentTarget.value)} maw={320} error={bad('otp')} />}
      <ErrorAlert error={error} />
      <Button type="submit" loading={busy} style={{ alignSelf: 'flex-start' }}>
        {action}
      </Button>
    </Stack>
  );
}
