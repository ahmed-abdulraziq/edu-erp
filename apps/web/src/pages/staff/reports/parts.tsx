import { Button, NativeSelect, Paper, SimpleGrid, Table, Text } from '@mantine/core';
import { useState, type ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { ErrorAlert } from '../../../components/common';
import { saveFile } from '../../../components/download';
import { useLocale } from '../../../components/locale';
import { tokens } from '../../../theme/tokens';
import { datesOf } from '../dates';
import { isolate } from '../ui';

/** نسبة بلا كسور؛ وما بين الصفر والواحد أو قرب المئة بخانة واحدة، فلا يُقرأ «100%» وفيه متبقٍ. */
export function percent(part: number, whole: number, digits = 0): string {
  if (whole === 0) return '—';
  const value = (part / whole) * 100;
  const text = value.toFixed(digits);
  const rounded = (text === '100' && part < whole) || (text === '0' && part > 0) ? value.toFixed(1) : text;
  return isolate(`${rounded === '100.0' && part < whole ? '99.9' : rounded}%`);
}

export function Figures({ children }: { children: ReactNode }) {
  return (
    <SimpleGrid cols={{ base: 1, xs: 2, lg: 4 }} spacing="sm">
      {children}
    </SimpleGrid>
  );
}

export function Figure({ label, value, note, testId }: { label: string; value: ReactNode; note?: ReactNode; testId?: string }) {
  return (
    <Paper withBorder radius="lg" p="md" style={{ borderColor: tokens.color.border }} data-testid={testId}>
      <Text fz="sm" c="dimmed">
        {label}
      </Text>
      <Text fz={tokens.font.size.h1} fw={700} mt={2}>
        {value}
      </Text>
      {note && (
        <Text fz="xs" c="dimmed" mt={2}>
          {note}
        </Text>
      )}
    </Paper>
  );
}

/** شريط نسبة برقمها بجانبه: الرقم هو المعلومة، والشريط للمقارنة بالعين بين الصفوف. */
export function Meter({ part, whole }: { part: number; whole: number }) {
  return (
    <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
      <div aria-hidden style={{ flex: 1, minWidth: 60, height: 8, borderRadius: 4, background: tokens.color.primarySoft, overflow: 'hidden' }}>
        <div style={{ width: `${whole === 0 ? 0 : Math.min(100, (part / whole) * 100)}%`, height: '100%', borderRadius: 4, background: tokens.color.primary }} />
      </div>
      <Text span fz="sm" fw={600} miw={44} ta="end">
        {percent(part, whole)}
      </Text>
    </div>
  );
}

export function Filters({ children }: { children: ReactNode }) {
  return <div style={{ display: 'flex', flexWrap: 'wrap', gap: 12, alignItems: 'flex-end' }}>{children}</div>;
}

export function Choice({ label, value, options, onChange }: { label: string; value: string; options: { value: string; label: string }[]; onChange: (value: string) => void }) {
  return <NativeSelect label={label} value={value} data={options} onChange={(e) => onChange(e.currentTarget.value)} miw={170} />;
}

/** الملف من الخادم بالقراءة نفسها التي على الشاشة، واسمه من هنا لأن المتصفح لا يقرأه من الرد. */
export function ExcelButton({ load, name }: { load: () => Promise<Blob>; name: string }) {
  const { t } = useTranslation();
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const save = async () => {
    setBusy(true);
    setError(undefined);
    try {
      saveFile(await load(), `${name}.xlsx`);
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  return (
    <div>
      <Button variant="default" loading={busy} onClick={save}>
        {t('reports.excel')}
      </Button>
      <ErrorAlert error={error} />
    </div>
  );
}

export function AsOf({ date }: { date: string }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  return (
    <Text fz="sm" c="dimmed">
      {t('reports.asOf', datesOf(new Date(`${date}T00:00:00`), locale))}
    </Text>
  );
}

export interface Column<Row> {
  title: string;
  /** عمود أرقام: يمينًا في اللغتين، فالآحاد تحت الآحاد وتُقارن الخانات. */
  number?: boolean;
  width?: number;
  cell: (row: Row) => ReactNode;
  total?: ReactNode;
}

/** جدول التقرير: أول عمود عنوان الصف، وصف الإجمالي في ذيله إن وُجد. */
export function ReportTable<Row>({ columns, rows, keyOf, empty, minWidth = 760 }: { columns: Column<Row>[]; rows: Row[]; keyOf: (row: Row, index: number) => string; empty: string; minWidth?: number }) {
  if (rows.length === 0) {
    return (
      <Text c="dimmed" ta="center" p="xl">
        {empty}
      </Text>
    );
  }
  const align = (c: Column<Row>) => (c.number ? 'right' : 'start');
  return (
    <Table.ScrollContainer minWidth={minWidth}>
      <Table verticalSpacing="sm" horizontalSpacing="lg" style={{ fontVariantNumeric: 'tabular-nums' }}>
        <Table.Thead>
          <Table.Tr>
            {columns.map((c) => (
              <Table.Th key={c.title} ta={align(c)} w={c.width}>
                {c.title}
              </Table.Th>
            ))}
          </Table.Tr>
        </Table.Thead>
        <Table.Tbody>
          {rows.map((row, index) => (
            <Table.Tr key={keyOf(row, index)}>
              {columns.map((c, i) =>
                i === 0 ? (
                  <Table.Th key={c.title} scope="row" fw={600}>
                    {c.cell(row)}
                  </Table.Th>
                ) : (
                  <Table.Td key={c.title} ta={align(c)}>
                    {c.cell(row)}
                  </Table.Td>
                ),
              )}
            </Table.Tr>
          ))}
        </Table.Tbody>
        {columns.some((c) => c.total !== undefined) && (
          <Table.Tfoot style={{ background: tokens.color.surfaceMuted }}>
            <Table.Tr>
              {columns.map((c) => (
                <Table.Th key={c.title} ta={align(c)}>
                  {c.total}
                </Table.Th>
              ))}
            </Table.Tr>
          </Table.Tfoot>
        )}
      </Table>
    </Table.ScrollContainer>
  );
}
