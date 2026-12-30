import { Badge } from '@mantine/core';
import { useTranslation } from 'react-i18next';
import { staffApi, unwrap, type SisModel } from '../../../api/client';
import { useLoad } from '../../../components/common';
import { can, useMe, wholeSchool } from '../StaffShell';

export type Incoming = SisModel<'IncomingMove'>;
export type Outgoing = SisModel<'OutgoingMove'>;

/** طلبات النقل بين مدارس المجموعة، لمن يسجّل الطلاب في المدرسة كلها. فارغ لغيره. */
export function useMoves() {
  const me = useMe();
  const mine = !me.viewed && can(me, 'sis.students', 'sis.student.write') && wholeSchool(me, 'sis.student.write');
  return useLoad(() => (mine ? unwrap(staffApi.sis.GET('/student-moves')).catch(() => null) : Promise.resolve(null)), [mine]);
}

const color: Record<string, string> = { waiting: 'yellow', accepted: 'teal', declined: 'red', canceled: 'gray' };

export function MoveStatus({ status }: { status: string }) {
  const { t } = useTranslation();
  return (
    <Badge variant="light" radius="sm" tt="none" color={color[status] ?? 'gray'}>
      {t(`moves.status.${status}`)}
    </Badge>
  );
}
