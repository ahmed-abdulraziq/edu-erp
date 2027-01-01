import { Badge, Modal, Text } from '@mantine/core';
import type { ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { staffApi, unwrap, type CoreModel, type SisModel } from '../../../api/client';
import { useLocale } from '../../../components/locale';
import type { Locale } from '../../../i18n';
import { can } from '../StaffShell';

type Me = CoreModel<'MeResponse'>;
export type Detail = SisModel<'ApplicationDetail'>;
export type Row = SisModel<'ApplicationRow'>;

const feature = 'sis.admissions';
export const canSeeAdmissions = (me: Me) => can(me, feature, 'sis.admissions.read');
export const canProcess = (me: Me) => can(me, feature, 'sis.admissions.process');
export const canDecide = (me: Me) => can(me, feature, 'sis.admissions.decide');
export const canSetUp = (me: Me) => can(me, feature, 'sis.admissions.manage');

const zone = 'Asia/Riyadh';
const tag = (locale: Locale) => `${locale === 'ar' ? 'ar-SA' : 'en-GB'}-u-ca-gregory-nu-latn`;

export const schoolDay = (date: Date | string) => new Intl.DateTimeFormat('en-CA', { timeZone: zone }).format(new Date(date));

/** الوقت بتوقيت المدرسة: الساعة وحدها إن كان اليوم، والتاريخ معها فيما عداه. */
export function when(iso: string, locale: Locale): string {
  const date = new Date(iso);
  const time = new Intl.DateTimeFormat('en-GB', { hour: '2-digit', minute: '2-digit', timeZone: zone }).format(date);
  const today = schoolDay(new Date());
  if (schoolDay(date) === today) return `${locale === 'ar' ? 'اليوم' : 'Today'} ${time}`;
  const year = schoolDay(date).slice(0, 4) !== today.slice(0, 4) ? ({ year: 'numeric' } as const) : {};
  return `${new Intl.DateTimeFormat(tag(locale), { weekday: 'short', day: 'numeric', month: 'long', timeZone: zone, ...year }).format(date)}${locale === 'ar' ? '،' : ','} ${time}`;
}

const colors: Record<string, string> = { submitted: 'blue', returned: 'yellow', meeting: 'blue', waitlisted: 'yellow', accepted: 'teal', registered: 'teal', declined: 'gray', withdrawn: 'gray' };

/** حالة الطلب بما يفيد: موعده، ودوره في الانتظار، وهل أكّد. */
export function ApplicationBadge({ status, meeting, position, confirmed }: { status: string; meeting?: { kind: string; at: string; status: string } | null; position?: number | null; confirmed?: boolean }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const text =
    status === 'meeting' && meeting?.status === 'scheduled' ? t('adm.st.scheduled', { kind: t(`apply.kind.${meeting.kind}`), when: when(meeting.at, locale) })
    : status === 'meeting' && meeting?.status === 'absent' ? t('adm.st.absent')
    : status === 'waitlisted' && position ? t('adm.st.waitingAt', { n: String(position) })
    : status === 'accepted' && confirmed ? t('adm.st.confirmed')
    : t(`adm.st.${status}`);
  return (
    <Badge variant="light" radius="xl" size="lg" tt="none" color={colors[status] ?? 'gray'} c={colors[status] === 'yellow' ? 'yellow.9' : undefined} data-testid="application-status">
      {text}
    </Badge>
  );
}

export const fetchAdmission = (id: string) => unwrap(staffApi.sis.GET('/admissions/{id}', { params: { path: { id } } }));

export function Field({ label, children }: { label: string; children: ReactNode }) {
  return (
    <div>
      <Text component="dt" fz="sm" c="dimmed">
        {label}
      </Text>
      <Text component="dd" m={0} fw={500} style={{ overflowWrap: 'anywhere' }}>
        {children || '—'}
      </Text>
    </div>
  );
}

export function Ask({ title, opened, onClose, children }: { title: string; opened: boolean; onClose: () => void; children: ReactNode }) {
  return (
    <Modal opened={opened} onClose={onClose} title={title} size="md">
      {opened && children}
    </Modal>
  );
}

export function ageAt(birth: string, on: string) {
  const [by, bm, bd] = birth.split('-').map(Number) as [number, number, number];
  const [y, m, d] = on.split('-').map(Number) as [number, number, number];
  const months = (y - by) * 12 + (m - bm) - (d < bd ? 1 : 0);
  return { years: Math.floor(months / 12), months: ((months % 12) + 12) % 12 };
}
