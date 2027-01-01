import { Button, Group, SimpleGrid, Stack, Text, TextInput } from '@mantine/core';
import { useState, type ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { type CoreModel } from '../../../api/client';
import { ErrorAlert } from '../../../components/common';
import { tokens } from '../../../theme/tokens';
import { Card } from '../ui';
import { Permissions, type Permission } from './shared';

export interface RoleDraft {
  name: CoreModel<'LocalizedText'>;
  permissions: string[];
}

/** محرر الدور أو القالب: اسمه وأذوناته. fixed: دور أساسي يُقرأ ويُنسخ. */
export function RoleEditor({
  start,
  all,
  fixed,
  note,
  saved,
  onSave,
  onCopy,
  onDelete,
}: {
  start: RoleDraft;
  all: Permission[];
  fixed?: boolean;
  note?: ReactNode;
  saved?: boolean;
  onSave?: (draft: RoleDraft) => Promise<void>;
  onCopy?: () => void;
  onDelete?: () => Promise<void>;
}) {
  const { t } = useTranslation();
  const [ar, setAr] = useState(start.name.ar ?? '');
  const [en, setEn] = useState(start.name.en ?? '');
  const [permissions, setPermissions] = useState(start.permissions);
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
  // ما يحمله الدور من خارج القائمة (إدارة المدرسة في قالب مثلًا) لا يظهر، ولا يضيع بصمت
  const hidden = start.permissions.filter((p) => !all.some((x) => x.code === p));
  return (
    <Card p="lg">
      <Stack gap="lg">
        <SimpleGrid cols={{ base: 1, sm: 2 }}>
          <TextInput label={t('roles.name')} required={!fixed} readOnly={fixed} maxLength={60} value={ar} onChange={(e) => setAr(e.currentTarget.value)} />
          <TextInput label={t('roles.nameEn')} dir="ltr" readOnly={fixed} maxLength={60} value={en} onChange={(e) => setEn(e.currentTarget.value)} />
        </SimpleGrid>
        <Permissions all={all} chosen={permissions} onChange={setPermissions} disabled={fixed} />
        <ErrorAlert error={error} />
        <Group justify="space-between" pt="md" style={{ borderTop: `1px solid ${tokens.color.divider}` }}>
          <Text fz="sm" c="dimmed" flex={1} miw={220}>
            {saved && <b>{t('action.saved')}. </b>}
            {note}
          </Text>
          <Group gap="xs">
            {onDelete && (
              <Button variant="subtle" color="red" loading={busy} onClick={() => run(onDelete)}>
                {t('action.remove')}
              </Button>
            )}
            {onCopy && (
              <Button variant="default" onClick={onCopy}>
                {t('roles.copy')}
              </Button>
            )}
            {onSave && (
              <Button
                loading={busy}
                disabled={!ar.trim() || permissions.length === 0}
                onClick={() => run(() => onSave({ name: { ar: ar.trim(), en: en.trim() || null }, permissions: [...permissions.filter((p) => !hidden.includes(p)), ...hidden] }))}
              >
                {t('action.save')}
              </Button>
            )}
          </Group>
        </Group>
      </Stack>
    </Card>
  );
}
