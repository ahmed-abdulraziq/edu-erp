import { Select } from '@mantine/core';
import { useTranslation } from 'react-i18next';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { type CoreModel } from '../../../api/client';
import { useMe, wholeSchool } from '../StaffShell';
import { useRoleName, type Role } from './shared';

const whole = 'whole';

/** المدرسة كلها أو فرع منها. من صلاحيته على فرع يُسند في فرعه وحده. مدرسة بفرع واحد: لا اختيار. */
export function PlaceSelect({ campuses, value, onChange }: { campuses: CoreModel<'Campus'>[]; value: string | null; onChange: (campus: string | null) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const me = useMe();
  const all = wholeSchool(me, 'core.roles.assign');
  const options = campuses.filter((c) => all || me.campuses?.some((m) => m.id === c.id)).map((c) => ({ value: c.id, label: localized(c.name, locale) }));
  if (all && campuses.length < 2) return null;
  return (
    <Select
      label={t('staffPage.place')}
      data={all ? [{ value: whole, label: t('staffPage.whole') }, ...options] : options}
      value={value ?? (all ? whole : null)}
      onChange={(v) => onChange(v === whole ? null : v)}
      allowDeselect={false}
    />
  );
}

export function RoleSelect({ roles, value, onChange }: { roles: Role[]; value: string | null; onChange: (id: string) => void }) {
  const { t } = useTranslation();
  const nameOf = useRoleName();
  return <Select label={t('staffPage.role')} data={roles.filter((r) => r.assignable).map((r) => ({ value: r.id, label: nameOf(r) }))} value={value} onChange={(v) => v && onChange(v)} allowDeselect={false} searchable />;
}
