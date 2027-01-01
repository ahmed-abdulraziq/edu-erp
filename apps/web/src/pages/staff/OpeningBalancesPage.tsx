import { Alert, Button, FileButton, Group, SimpleGrid, Stack, Table, Text, TextInput } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';
import { ApiError, staffApi, unwrap, type SisModel } from '../../api/client';
import { ErrorAlert } from '../../components/common';
import { saveFile } from '../../components/download';
import { useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { tokens } from '../../theme/tokens';
import { ImportHeader, maxBytes, xlsx } from './ImportPage';
import { money } from './money';
import { Card, CardTitle, Ltr } from './ui';

type Balances = SisModel<'OpeningBalanceFile'>;

/** أرصدة النظام السابق: يُفحص الملف كله أولًا، ثم تصدر منه فاتورة افتتاحية لكل ولي أمر. الملف لا يُحفظ لدينا بين الخطوتين. */
export function OpeningBalancesPage() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [file, setFile] = useState<File | null>(null);
  const [checked, setChecked] = useState<Balances>();
  const [done, setDone] = useState<Balances>();
  const [dueOn, setDueOn] = useState('');
  const [error, setError] = useState<unknown>();
  const [busy, setBusy] = useState(false);

  const run = async <T,>(call: () => Promise<T>, then: (value: T) => void) => {
    setBusy(true);
    setError(undefined);
    try {
      then(await call());
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  const form = (f: File, due?: string) => {
    const data = new FormData();
    data.append('file', f);
    if (due) data.append('due_on', due);
    return data;
  };
  const check = (f: File | null) => {
    if (!f) return;
    setChecked(undefined);
    setDone(undefined);
    if (f.size > maxBytes) return setError(new ApiError(409, 'import_file_too_large'));
    setFile(f);
    void run(() => unwrap(staffApi.sis.POST('/fees/opening-balances/check', { body: { file: f.name }, bodySerializer: () => form(f) })), setChecked);
  };
  const issue = () =>
    file && run(() => unwrap(staffApi.sis.POST('/fees/opening-balances', { body: { file: file.name }, bodySerializer: () => form(file, dueOn) })), (r) => (setDone(r), setChecked(undefined)));
  const template = () => run(() => unwrap(staffApi.sis.GET('/fees/opening-balances/template', { params: { query: { locale } }, parseAs: 'blob' })), (blob) => saveFile(blob, `${t('balances.templateFile')}.xlsx`));

  return (
    <>
      <ImportHeader
        active="balances"
        subtitle={t('balances.subtitle')}
        actions={
          <Button variant="default" onClick={template}>
            {t('import.template')}
          </Button>
        }
      />
      <ErrorAlert error={error} />
      {done && (
        <Alert color="teal" variant="light" role="status">
          {t('balances.issued', { count: money(done.issued ?? 0), total: money(done.total) })}{' '}
          <Text component={Link} to="/invoices" c="brand" span>
            {t('invoices.title')}
          </Text>
        </Alert>
      )}
      <Card p="lg">
        <Stack align="flex-start">
          <Text>{t('balances.hint')}</Text>
          <Text fz="sm" c="dimmed">
            {t('balances.taxNote')}
          </Text>
          <FileButton onChange={check} accept={xlsx} inputProps={{ 'aria-label': t('import.choose') }}>
            {(props) => (
              <Button loading={busy && !checked} {...props}>
                {t('import.choose')}
              </Button>
            )}
          </FileButton>
        </Stack>
      </Card>
      {checked && (
        <>
          <SimpleGrid cols={{ base: 2, sm: 4 }}>
            {(
              [
                ['balances.students', money(checked.ready.length === 0 ? 0 : checked.rows - checked.skipped - checked.issues.length)],
                ['balances.guardians', money(checked.guardians)],
                ['money.total', t('money.sar', { amount: money(checked.total) })],
                ['import.count.errors', money(checked.issues.length)],
              ] as const
            ).map(([label, value]) => (
              <Card key={label} p="md">
                <div role="group" aria-label={t(label)}>
                  <Text fz="sm" c="dimmed">
                    {t(label)}
                  </Text>
                  <Text fz={tokens.font.size.h2} fw={700}>
                    {value}
                  </Text>
                </div>
              </Card>
            ))}
          </SimpleGrid>
          {checked.issues.length > 0 ? (
            <Card>
              <CardTitle>{t('balances.fix')}</CardTitle>
              <Table verticalSpacing="sm" horizontalSpacing="lg">
                <Table.Tbody>
                  {checked.issues.map((i) => (
                    <Table.Tr key={`${i.row}-${i.code}`}>
                      <Table.Td>{t('balances.row', { n: String(i.row) })}</Table.Td>
                      <Table.Td>{i.student ?? '—'}</Table.Td>
                      <Table.Td>{t(`balances.issue.${i.code}`)}</Table.Td>
                    </Table.Tr>
                  ))}
                </Table.Tbody>
              </Table>
            </Card>
          ) : (
            <Card>
              <CardTitle>{t('balances.review')}</CardTitle>
              <Table.ScrollContainer minWidth={560}>
                <Table verticalSpacing="sm" horizontalSpacing="lg">
                  <Table.Thead>
                    <Table.Tr>
                      <Table.Th>{t('staff.students.number')}</Table.Th>
                      <Table.Th>{t('staff.students.name')}</Table.Th>
                      <Table.Th>{t('invoices.guardian')}</Table.Th>
                      <Table.Th>{t('money.outstanding')}</Table.Th>
                    </Table.Tr>
                  </Table.Thead>
                  <Table.Tbody>
                    {checked.ready.map((r) => (
                      <Table.Tr key={r.row}>
                        <Table.Td>
                          <Ltr>{r.student_number}</Ltr>
                        </Table.Td>
                        <Table.Td>{localized(r.name, locale)}</Table.Td>
                        <Table.Td>{localized(r.guardian, locale)}</Table.Td>
                        <Table.Td>{money(r.amount)}</Table.Td>
                      </Table.Tr>
                    ))}
                  </Table.Tbody>
                </Table>
              </Table.ScrollContainer>
              <Group p="lg" align="flex-end" style={{ borderTop: `1px solid ${tokens.color.divider}` }}>
                <TextInput type="date" label={t('balances.dueOn')} description={t('balances.dueHint')} value={dueOn} onChange={(e) => setDueOn(e.currentTarget.value)} />
                <Button loading={busy} disabled={checked.guardians === 0} onClick={issue}>
                  {t('balances.issue', { count: money(checked.guardians) })}
                </Button>
              </Group>
            </Card>
          )}
        </>
      )}
    </>
  );
}
