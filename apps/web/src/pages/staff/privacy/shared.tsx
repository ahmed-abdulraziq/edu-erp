import { Badge } from '@mantine/core';
import type { TFunction } from 'i18next';
import { useTranslation } from 'react-i18next';
import type { SisModel } from '../../../api/client';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { schoolToday } from '../attendance';
import { can } from '../StaffShell';

export type DataRequest = SisModel<'DataRequestRow'>;

export const canManageData = (me: Parameters<typeof can>[0]) => can(me, 'sis.students', 'sis.privacy.manage');

export const daysLeft = (due: string) => Math.round((Date.parse(due) - Date.parse(schoolToday())) / 86_400_000);

/** «غدًا»، «بعد 11 يومًا»، «قبل يومين» بأرقام لاتينية. */
export const inDays = (days: number, locale: 'ar' | 'en') => new Intl.RelativeTimeFormat(locale === 'ar' ? 'ar-SA-u-nu-latn' : 'en', { numeric: 'auto' }).format(days, 'day');

/** المفتوح بما بقي على موعده، والمغلق بنتيجته. */
export function RequestBadge({ request }: { request: DataRequest }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  if (request.status !== 'open') {
    return (
      <Badge variant="light" radius="sm" color={request.status === 'done' ? 'teal' : request.status === 'erasing' ? 'yellow' : 'gray'}>
        {t(`data.status.${request.status}`)}
      </Badge>
    );
  }
  const left = daysLeft(request.due_on);
  return (
    <Badge variant="light" radius="sm" color={left < 0 ? 'red' : left <= 5 ? 'yellow' : 'gray'}>
      {left < 0 ? t('data.overdue', { when: inDays(left, locale) }) : inDays(left, locale)}
    </Badge>
  );
}

/** «تصحيح: تاريخ الميلاد»، وما عداه باسم نوعه. */
export const kindText = (t: TFunction, r: Pick<DataRequest, 'kind' | 'field'>) => (r.field ? t('data.kind.correctionOf', { field: t(`data.field.${r.field}`) }) : t(`data.kind.${r.kind}`));

export const aboutText = (t: TFunction, r: DataRequest, locale: 'ar' | 'en') =>
  r.student_id && r.requester_kind !== 'student' ? (r.student_name ? localized(r.student_name, locale) : t('data.gone')) : t('data.self');
