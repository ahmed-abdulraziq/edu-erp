import { ApiError, staffApi, unwrap } from '../../../api/client';
import { useTranslation } from 'react-i18next';
import { useLoad } from '../../../components/common';
import { useMe } from '../StaffShell';
import { Card, CardTitle, isolate } from '../ui';
import { FileRows } from './AdmissionPage';
import { canSeeAdmissions } from './shared';

/** ما رفعه ولي الأمر مع طلب القبول، في ملف الطالب. ومن لم يأت من طلب لا يظهر له شيء. */
export function StudentAdmissionCard({ studentId }: { studentId: string }) {
  const { t } = useTranslation();
  const allowed = canSeeAdmissions(useMe());
  const load = () => unwrap(staffApi.sis.GET('/students/{studentId}/admission', { params: { path: { studentId } } }));
  const loaded = useLoad(() => (allowed ? load().catch((e: unknown) => (e instanceof ApiError && e.status === 404 ? null : Promise.reject(e))) : Promise.resolve(null)), [studentId, allowed]);
  if (!loaded.data) return null;
  return (
    <Card>
      <CardTitle>{t('adm.fromApplication', { number: isolate(loaded.data.number) })}</CardTitle>
      <FileRows files={loaded.data.files} fresh={() => load().then((a) => a.files)} />
    </Card>
  );
}
