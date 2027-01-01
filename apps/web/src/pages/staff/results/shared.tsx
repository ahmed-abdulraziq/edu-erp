import { Badge } from '@mantine/core';
import { useTranslation } from 'react-i18next';
import { type SisModel } from '../../../api/client';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { can } from '../StaffShell';
import { isolate } from '../ui';

export type Me = Parameters<typeof can>[0];
export type Kind = 'mid' | 'end' | 'second' | 'carry';
export type Term = SisModel<'TermRef'>;

const feature = 'sis.results';
export const canEnter = (me: Me) => can(me, feature, 'sis.results.write');
export const canSeeAll = (me: Me) => can(me, feature, 'sis.results.read');
export const canApprove = (me: Me) => can(me, feature, 'sis.results.approve');
export const canPublish = (me: Me) => can(me, feature, 'sis.results.publish');
export const canManage = (me: Me) => can(me, feature, 'sis.results.manage');

/** «الفصل 1» من رمز الفصل T1. ورمز آخر سمّته المدرسة يظهر كما هو. */
export function useTermName() {
  const { t } = useTranslation();
  return (code: string) => (/^T\d$/.test(code) ? t('academic.term', { n: code.slice(1) }) : isolate(code));
}

export function useLetter() {
  const { t } = useTranslation();
  return (letter: string | null | undefined) => (letter ? t(`letter.${letter.replace('+', 'p')}`) : '');
}

export function useSectionName() {
  const { locale } = useLocale();
  return (grade: SisModel<'LocalizedText'>, code: string) => `${localized(grade, locale)} / ${isolate(code)}`;
}

const sheetColor: Record<string, string> = { none: 'gray', open: 'gray', returned: 'yellow', submitted: 'blue', approved: 'teal' };

export function SheetBadge({ status }: { status: string }) {
  const { t } = useTranslation();
  return (
    <Badge variant="light" radius="sm" color={sheetColor[status]} tt="none" style={{ cursor: 'inherit', flexShrink: 0 }} styles={{ label: { overflow: 'visible' } }}>
      {t(`results.status.${status}`)}
    </Badge>
  );
}

const outcomeColor: Record<string, string> = { passed: 'teal', promoted: 'yellow', repeat: 'red', retake: 'yellow', carry: 'yellow', in_progress: 'gray' };

export function OutcomeBadge({ outcome }: { outcome: string }) {
  const { t } = useTranslation();
  return (
    <Badge variant="light" radius="sm" color={outcomeColor[outcome] ?? 'gray'}>
      {t(`result.outcome.${outcome}`)}
    </Badge>
  );
}

/** ما يكتبه المعلم في خانة: درجة بأرقام لاتينية أو عربية، أو غ وع (أو A وE). undefined: ليست قيمة صحيحة. */
export interface Value {
  score: number | null;
  absence: 'absent' | 'excused' | null;
}

export function parseMark(text: string, max: number): Value | null | undefined {
  const s = text.trim();
  if (!s) return null;
  if (/^(غ|a)$/i.test(s)) return { score: null, absence: 'absent' };
  if (/^(ع|e)$/i.test(s)) return { score: null, absence: 'excused' };
  const latin = s.replace(/[٠-٩]/g, (d) => String('٠١٢٣٤٥٦٧٨٩'.indexOf(d))).replace(/[٫,،]/g, '.');
  if (!/^\d{1,3}(\.\d{1,2})?$/.test(latin)) return undefined;
  const score = Number(latin);
  return score <= max ? { score, absence: null } : undefined;
}

export const markText = (cell: { score?: number | null; absence?: string | null } | undefined, locale: 'ar' | 'en') =>
  !cell ? '' : cell.absence === 'absent' ? (locale === 'ar' ? 'غ' : 'A') : cell.absence === 'excused' ? (locale === 'ar' ? 'ع' : 'E') : String(cell.score ?? '');

export const levels = ['distinguished', 'advanced', 'proficient', 'not_met'] as const;
