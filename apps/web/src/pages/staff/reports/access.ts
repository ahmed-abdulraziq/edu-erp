import type { CoreModel } from '../../../api/client';

const reports = [
  { id: 'collection', feature: 'sis.fees', permission: 'sis.fees.read' },
  { id: 'students', feature: 'sis.students', permission: 'sis.student.read' },
  { id: 'attendance', feature: 'sis.attendance', permission: 'sis.attendance.read' },
  { id: 'statement', feature: 'sis.fees', permission: 'sis.fees.read' },
  { id: 'cash', feature: 'sis.fees', permission: 'sis.fees.read' },
];

/** التقارير التي في صلاحياته؛ ومن لا تقرير له لا يرى البند في القائمة. */
export const reportsOf = (me: CoreModel<'MeResponse'>) => reports.filter((r) => me.features.includes(r.feature) && me.permissions.includes(r.permission));
