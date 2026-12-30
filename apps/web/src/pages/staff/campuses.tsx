import { Alert, Button, Group, Modal, Select, SimpleGrid, Stack, Table, Text, TextInput } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { staffApi, unwrap, type CoreModel } from '../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { Card, CardTitle, Ltr } from './ui';

/** فروع المدرسة كما يراها من يعمل في الطلاب. من قُصر على فرع يرى فرعه وحده. */
export const useCampuses = () => useLoad(() => unwrap(staffApi.sis.GET('/academic/campuses')).catch(() => []), []);

/** اختيار الفرع. مدرسة بفرع واحد لا ترى السؤال. */
export function CampusSelect({ value, onChange, size, error }: { value: string | null; onChange: (id: string | null) => void; size?: string; error?: string }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const campuses = useCampuses();
  if ((campuses.data?.length ?? 0) < 2) return null;
  return (
    <Select
      label={t('campus.label')}
      placeholder={t('campus.none')}
      data={campuses.data!.map((c) => ({ value: c.id, label: localized(c.name, locale) }))}
      value={value}
      onChange={onChange}
      clearable
      error={error}
      size={size}
      w={size ? 150 : undefined}
    />
  );
}

/** فروع المدرسة: إضافتها وتسميتها. */
export function CampusesCard() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const loaded = useLoad(() => unwrap(staffApi.core.GET('/campuses')), []);
  const [editing, setEditing] = useState<CoreModel<'Campus'> | 'new'>();
  return (
    <Card>
      <CardTitle
        actions={
          <Button size="sm" variant="default" onClick={() => setEditing('new')}>
            {t('campus.add')}
          </Button>
        }
      >
        {t('campus.title')}
      </CardTitle>
      <LoadState loaded={loaded}>
        {(rows) => (
          <>
            {rows.length > 1 && (
              <Text fz="sm" c="dimmed" px="lg" pt="sm">
                {t('campus.hint')}
              </Text>
            )}
            <Table verticalSpacing="sm" horizontalSpacing="lg">
              <Table.Tbody>
                {rows.map((c) => (
                  <Table.Tr key={c.id}>
                    <Table.Td fw={600}>{localized(c.name, locale)}</Table.Td>
                    <Table.Td>
                      <Ltr>{c.code}</Ltr>
                    </Table.Td>
                    <Table.Td ta="end">
                      <Button size="compact-sm" variant="subtle" onClick={() => setEditing(c)}>
                        {t('action.edit')}
                      </Button>
                    </Table.Td>
                  </Table.Tr>
                ))}
              </Table.Tbody>
            </Table>
          </>
        )}
      </LoadState>
      {editing && (
        <CampusModal
          campus={editing === 'new' ? undefined : editing}
          first={loaded.data?.length === 1}
          onClose={() => setEditing(undefined)}
          onSaved={() => {
            setEditing(undefined);
            loaded.reload();
          }}
        />
      )}
    </Card>
  );
}

function CampusModal({ campus, first, onClose, onSaved }: { campus?: CoreModel<'Campus'>; first: boolean; onClose: () => void; onSaved: () => void }) {
  const { t } = useTranslation();
  const [v, setV] = useState({ ar: campus?.name.ar ?? '', en: campus?.name.en ?? '', code: campus?.code ?? '' });
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const save = async () => {
    setBusy(true);
    setError(undefined);
    const body = { code: v.code.trim(), name: { ar: v.ar.trim(), en: v.en.trim() || null } };
    try {
      await unwrap(campus ? staffApi.core.PUT('/campuses/{campusId}', { params: { path: { campusId: campus.id } }, body }) : staffApi.core.POST('/campuses', { body }));
      onSaved();
    } catch (e) {
      setError(e);
      setBusy(false);
    }
  };
  return (
    <Modal opened onClose={onClose} title={t(campus ? 'campus.edit' : 'campus.add')}>
      <Stack>
        <SimpleGrid cols={{ base: 1, sm: 2 }}>
          <TextInput label={t('ops.create.nameAr')} required value={v.ar} onChange={(e) => setV({ ...v, ar: e.currentTarget.value })} />
          <TextInput label={t('ops.create.nameEn')} dir="ltr" value={v.en} onChange={(e) => setV({ ...v, en: e.currentTarget.value })} />
          <TextInput label={t('ops.create.campusCode')} dir="ltr" required value={v.code} onChange={(e) => setV({ ...v, code: e.currentTarget.value.toLowerCase() })} />
        </SimpleGrid>
        {!campus && first && (
          <Alert variant="light" color="yellow">
            {t('campus.second')}
          </Alert>
        )}
        <ErrorAlert error={error} />
        <Group>
          <Button loading={busy} disabled={!v.ar.trim() || !/^[a-z0-9][a-z0-9-]{0,29}$/.test(v.code.trim())} onClick={save}>
            {t('action.save')}
          </Button>
        </Group>
      </Stack>
    </Modal>
  );
}
