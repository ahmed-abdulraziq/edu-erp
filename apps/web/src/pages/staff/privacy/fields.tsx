import { NativeSelect, TextInput } from '@mantine/core';
import { useTranslation } from 'react-i18next';

export const studentFields = ['legal_name', 'birth_date', 'gender', 'nationality', 'id_number', 'other'];
export const ownFields = ['legal_name', 'contact', 'other'];

/** القيمة كما يريدها صاحب الطلب، بحقل يناسب البيان. و«غير ذلك» تكفيه الملاحظة. */
export function ProposedValue({ field, value, onChange }: { field: string; value: { ar: string; en: string }; onChange: (value: { ar: string; en: string }) => void }) {
  const { t } = useTranslation();
  const set = (ar: string) => onChange({ ...value, ar });
  switch (field) {
    case 'legal_name':
      return (
        <>
          <TextInput label={t('student.field.nameAr')} value={value.ar} onChange={(e) => set(e.currentTarget.value)} maxLength={200} required />
          <TextInput label={t('student.field.nameEn')} dir="ltr" value={value.en} onChange={(e) => onChange({ ...value, en: e.currentTarget.value })} maxLength={200} />
        </>
      );
    case 'birth_date':
      return <TextInput type="date" dir="ltr" label={t('data.proposed')} value={value.ar} onChange={(e) => set(e.currentTarget.value)} required />;
    case 'gender':
      return (
        <NativeSelect
          label={t('data.proposed')}
          value={value.ar}
          onChange={(e) => set(e.currentTarget.value)}
          data={[{ value: '', label: '—' }, ...['male', 'female'].map((g) => ({ value: g, label: t(`gender.${g}`) }))]}
          required
        />
      );
    case 'other':
      return <TextInput label={t('data.proposedOther')} value={value.ar} onChange={(e) => set(e.currentTarget.value)} maxLength={200} required />;
    default:
      return <TextInput label={t('data.proposed')} dir="ltr" value={value.ar} onChange={(e) => set(field === 'nationality' ? e.currentTarget.value.toUpperCase() : e.currentTarget.value)} maxLength={200} required />;
  }
}
