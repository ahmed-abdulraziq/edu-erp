import { Badge, Group, Paper, Text, Title, type PaperProps } from '@mantine/core';
import type { HTMLAttributes, ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { tokens } from '../../theme/tokens';

/** عنوان الصفحة وسطرها الثانوي وأزرارها، كما في لوحة الشاشات. */
export function PageHeader({ title, subtitle, actions }: { title: string; subtitle?: ReactNode; actions?: ReactNode }) {
  return (
    <Group justify="space-between" align="flex-end" wrap="wrap" gap="md">
      <div>
        <Title order={1} fz={tokens.font.size.h1}>
          {title}
        </Title>
        {subtitle && (
          <Text c="dimmed" mt={4}>
            {subtitle}
          </Text>
        )}
      </div>
      {actions && (
        <Group gap="sm" align="flex-end">
          {actions}
        </Group>
      )}
    </Group>
  );
}

export function Card({ children, ...props }: PaperProps & Pick<HTMLAttributes<HTMLDivElement>, 'role' | 'aria-label'> & { children: ReactNode }) {
  return (
    <Paper withBorder radius="lg" style={{ borderColor: tokens.color.border, overflow: 'hidden' }} {...props}>
      {children}
    </Paper>
  );
}

export function CardTitle({ children, actions }: { children: ReactNode; actions?: ReactNode }) {
  return (
    <Group justify="space-between" px="lg" py="md" style={{ borderBottom: `1px solid ${tokens.color.divider}` }}>
      <Title order={2} fz={tokens.font.size.h3}>
        {children}
      </Title>
      {actions}
    </Group>
  );
}

const statusColor: Record<string, string> = { enrolled: 'teal', active: 'teal', invited: 'yellow', graduated: 'blue', withdrawn: 'gray', transferred_out: 'gray', suspended: 'red' };

/** حالة بلون ثابت ونصها من الترجمة (status.* أو profileStatus.*). */
export function StatusBadge({ status, prefix = 'status' }: { status: string; prefix?: string }) {
  const { t } = useTranslation();
  return (
    <Badge variant="light" color={statusColor[status] ?? 'gray'} radius="sm">
      {t(`${prefix}.${status}`, { defaultValue: status })}
    </Badge>
  );
}

/** تاريخ ISO بالميلادي، بأرقام لاتينية. اليوم كما هو، واللحظة بيومها في السعودية: بعد منتصف ليلها يوم جديد وإن بقي UTC على أمسه. */
export function formatDate(iso: string | null | undefined, locale: 'ar' | 'en'): string {
  if (!iso) return '—';
  const day = iso.length > 10 ? new Intl.DateTimeFormat('en-CA', { timeZone: 'Asia/Riyadh' }).format(new Date(iso)) : iso;
  const date = new Date(`${day}T00:00:00`);
  return new Intl.DateTimeFormat(`${locale === 'ar' ? 'ar-SA' : 'en-GB'}-u-ca-gregory-nu-latn`, { day: 'numeric', month: 'long', year: 'numeric' }).format(date);
}

/** رمز لاتيني (مثل 2026-2027) داخل جملة مترجمة: يُعزل اتجاهه فلا ينقلب في العربية. */
export const isolate = (text: string) => `\u2066${text}\u2069`;

/** أرقام وأكواد لاتينية تبقى من اليسار داخل النص العربي. */
export function Ltr({ children }: { children: ReactNode }) {
  return (
    <span dir="ltr" style={{ unicodeBidi: 'isolate' }}>
      {children}
    </span>
  );
}
