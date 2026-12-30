import { Button, Modal, Stack, Text, TextInput } from '@mantine/core';
import { useState, type ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { ErrorAlert } from '../../../components/common';

export interface Field {
  name: string;
  label: string;
  type?: 'text' | 'date' | 'money';
  value?: string;
  hint?: string;
  optional?: boolean;
  dir?: 'ltr';
}

/** نافذة فعل واحد: حقول قليلة وزر. الفعل يرمي خطأه فتبقى النافذة وما كُتب فيها. */
export function ActionModal({ title, text, note, fields, action, danger, onSubmit, onClose }: { title: string; text?: string; note?: ReactNode; fields: Field[]; action: string; danger?: boolean; onSubmit: (values: Record<string, string>) => Promise<unknown>; onClose: () => void }) {
  const { t } = useTranslation();
  const [values, setValues] = useState<Record<string, string>>(() => Object.fromEntries(fields.map((f) => [f.name, f.value ?? ''])));
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const missing = fields.some((f) => !f.optional && !values[f.name]?.trim());
  const submit = async () => {
    setBusy(true);
    setError(undefined);
    try {
      await onSubmit(values);
      onClose();
    } catch (e) {
      setError(e);
      setBusy(false);
    }
  };
  return (
    <Modal opened onClose={onClose} title={title} centered>
      <Stack component="form" onSubmit={(e) => { e.preventDefault(); void submit(); }}>
        {text && (
          <Text fz="sm" lh={1.7}>
            {text}
          </Text>
        )}
        {note}
        {fields.map((f) => (
          <TextInput
            key={f.name}
            label={f.optional ? `${f.label} (${t('common.optional')})` : f.label}
            description={f.hint}
            type={f.type === 'date' ? 'date' : 'text'}
            inputMode={f.type === 'money' ? 'decimal' : undefined}
            dir={f.dir ?? (f.type && f.type !== 'text' ? 'ltr' : undefined)}
            value={values[f.name] ?? ''}
            onChange={(e) => {
              const { value } = e.currentTarget;
              setValues((v) => ({ ...v, [f.name]: value }));
            }}
          />
        ))}
        <ErrorAlert error={error} />
        <Button type="submit" loading={busy} disabled={missing} color={danger ? 'red' : undefined}>
          {action}
        </Button>
      </Stack>
    </Modal>
  );
}
