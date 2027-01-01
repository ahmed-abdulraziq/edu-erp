import { Checkbox, SimpleGrid, Stack, Text } from '@mantine/core';
import { useTranslation } from 'react-i18next';
import { staffApi, unwrap, type CoreModel } from '../../../api/client';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';

export type Role = CoreModel<'RoleItem'>;
export type Permission = CoreModel<'TemplatePermission'> & { grantable?: boolean };

const sections = ['students', 'attendance', 'results', 'fees', 'admissions', 'documents', 'messages', 'school'];

/** أدوارنا الثابتة بترجمتها، وأدوار المدرسة باسمها. */
export function useRoleName() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  return (role: { code: string; name: CoreModel<'LocalizedText'> }) => t(`role.${role.code}`, { defaultValue: localized(role.name, locale) });
}

/** نوع حساب من يُدعى إلى هذا الدور: المعلم معلم، وغيره موظف. */
export const kindOf = (role: Role) => role.kinds.find((k) => k !== 'customer_admin' && k !== 'teacher') ?? 'teacher';

export const loadCampuses = () => unwrap(staffApi.core.GET('/campuses'));

/** إضافة إذن تضيف ما يحتاجه، وسحبه يسحب ما يحتاج إليه. */
export function toggle(all: Permission[], chosen: string[], code: string): string[] {
  if (chosen.includes(code)) return chosen.filter((c) => c !== code && !all.find((p) => p.code === c)?.requires.includes(code));
  return [...new Set([...chosen, code, ...(all.find((p) => p.code === code)?.requires ?? [])])];
}

/** الأذونات بأبوابها. ما ليس عند من يحرر الدور يظهر ولا يُختار. */
export function Permissions({ all, chosen, onChange, disabled }: { all: Permission[]; chosen: string[]; onChange?: (next: string[]) => void; disabled?: boolean }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  return (
    <SimpleGrid cols={{ base: 1, sm: 2 }} spacing="xl" verticalSpacing="lg">
      {sections
        .map((section) => ({ section, items: all.filter((p) => p.section === section) }))
        .filter(({ items }) => items.length > 0)
        .map(({ section, items }) => (
          <Stack key={section} gap="sm" role="group" aria-label={t(`roles.section.${section}`)}>
            <Text fz="sm" fw={700} c="dimmed">
              {t(`roles.section.${section}`)}
            </Text>
            {items.map((p) => (
              <Checkbox
                key={p.code}
                label={localized(p.name, locale)}
                description={p.campus_scoped ? undefined : t('roles.wholeSchool')}
                checked={chosen.includes(p.code)}
                disabled={disabled || p.grantable === false}
                onChange={() => onChange?.(toggle(all, chosen, p.code))}
              />
            ))}
          </Stack>
        ))}
    </SimpleGrid>
  );
}
