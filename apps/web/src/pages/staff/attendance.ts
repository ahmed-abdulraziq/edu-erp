import { useTranslation } from 'react-i18next';
import { tokens } from '../../theme/tokens';
import { can } from './StaffShell';

export const statuses = ['present', 'absent', 'late', 'excused'] as const;
export type Status = (typeof statuses)[number];

export const statusColor: Record<Status, { bg: string; fg: string; badge: string }> = {
  present: { bg: tokens.color.successSoft, fg: tokens.color.success, badge: 'teal' },
  absent: { bg: tokens.color.dangerSoft, fg: tokens.color.danger, badge: 'red' },
  late: { bg: tokens.color.warningSoft, fg: tokens.color.warning, badge: 'yellow' },
  excused: { bg: tokens.color.infoSoft, fg: tokens.color.info, badge: 'blue' },
};

/** الحالة بصيغة الشعبة أو الطالب: «غائبة» لشعبة البنات والطالبة، و«غائب» لغيرهما. */
export function useStatusText() {
  const { t } = useTranslation();
  return (status: string, female: boolean, minutes?: number | null) => {
    const text = t(`attend.${status}.${female ? 'f' : 'm'}`);
    return status === 'late' && minutes ? t('attend.lateBy', { status: text, minutes: String(minutes) }) : text;
  };
}

/** معلم: يسجّل شعبه، ولا يرى حضور المدرسة. مساحته هي صفحته الرئيسية. */
export const isTeacher = (me: Parameters<typeof can>[0]) => can(me, 'sis.attendance', 'sis.attendance.write') && !me.permissions.includes('sis.attendance.read');

export const schoolToday = () => new Intl.DateTimeFormat('en-CA', { timeZone: 'Asia/Riyadh' }).format(new Date());
