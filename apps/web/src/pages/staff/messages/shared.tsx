import { Badge, Group, MultiSelect, SegmentedControl, Stack } from '@mantine/core';
import { useDebouncedValue } from '@mantine/hooks';
import { useEffect, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { staffApi, unwrap, type SisModel } from '../../../api/client';
import { ErrorAlert, useLoad } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { can } from '../StaffShell';
import { isolate } from '../ui';

const feature = 'sis.messaging';
type Me = Parameters<typeof can>[0];
export const canSeeMessages = (me: Me) => can(me, feature, 'sis.messages.read');
export const canSendMessages = (me: Me) => can(me, feature, 'sis.messages.send');

export type AudienceKind = 'all' | 'grades' | 'sections' | 'students';

export interface Audience {
  kind: AudienceKind;
  ids: string[];
}

export const wholeSchool: Audience = { kind: 'all', ids: [] };
export const audienceReady = (a: Audience) => a.kind === 'all' || a.ids.length > 0;

/** «المدرسة كلها»، أو أسماء الصفوف والشعب، أو الطالب إن كان واحدًا. */
export function useAudienceText() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  return (a: SisModel<'AudienceLabel'>) => {
    if (a.kind === 'all') return t('messages.audience.all');
    const names = a.names.slice(0, 3).map((n) => localized(n, locale)).join(t('messages.comma'));
    return a.names.length > 3 ? t('messages.audience.more', { names, count: String(a.names.length - 3) }) : names;
  };
}

/** لمن: المدرسة كلها أو صفوف أو شعب، وللرسائل أولياء أمور طلاب بأسمائهم. */
export function AudiencePicker({ value, onChange, students = false }: { value: Audience; onChange: (a: Audience) => void; students?: boolean }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const structure = useLoad(() => unwrap(staffApi.sis.GET('/academic/structure', {})), []);
  const grades = (structure.data?.stages ?? []).flatMap((s) => s.grades);
  const kinds: AudienceKind[] = students ? ['all', 'grades', 'sections', 'students'] : ['all', 'grades', 'sections'];
  return (
    <Stack gap="md">
      <Group>
        <SegmentedControl
          aria-label={t('messages.to')}
          value={value.kind}
          onChange={(kind) => onChange({ kind: kind as AudienceKind, ids: [] })}
          data={kinds.map((k) => ({ value: k, label: t(`messages.audience.${k}`) }))}
        />
      </Group>
      {value.kind === 'grades' && (
        <MultiSelect
          label={t('messages.audience.grades')}
          data={grades.map((g) => ({ value: g.id, label: localized(g.name, locale) }))}
          value={value.ids}
          onChange={(ids) => onChange({ kind: 'grades', ids })}
          searchable
        />
      )}
      {value.kind === 'sections' && (
        <MultiSelect
          label={t('messages.audience.sections')}
          data={grades.filter((g) => g.sections.length > 0).map((g) => ({ group: localized(g.name, locale), items: g.sections.map((s) => ({ value: s.id, label: `${localized(g.name, locale)} / ${isolate(s.code)}` })) }))}
          value={value.ids}
          onChange={(ids) => onChange({ kind: 'sections', ids })}
          searchable
        />
      )}
      {value.kind === 'students' && <StudentSearch value={value.ids} onChange={(ids) => onChange({ kind: 'students', ids })} />}
      <ErrorAlert error={structure.error} />
    </Stack>
  );
}

function StudentSearch({ value, onChange }: { value: string[]; onChange: (ids: string[]) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [text, setText] = useState('');
  const [q] = useDebouncedValue(text.trim(), 300);
  const [picked, setPicked] = useState<{ value: string; label: string }[]>([]);
  // جاء من ملف طالب: اسمه بدل معرّفه
  const missing = value.find((id) => !picked.some((p) => p.value === id));
  useEffect(() => {
    if (!missing) return;
    void unwrap(staffApi.sis.GET('/students/{studentId}', { params: { path: { studentId: missing } } })).then(
      (s) => setPicked((now) => (now.some((p) => p.value === missing) ? now : [...now, { value: missing, label: `${localized(s.legal_name, locale)} · ${isolate(s.student_number)}` }])),
      () => undefined,
    );
  }, [missing, locale]);
  const found = useLoad(() => (q.length < 2 ? Promise.resolve(null) : unwrap(staffApi.sis.GET('/students', { params: { query: { q, filter: undefined, page: 1, page_size: 20 } } }))), [q]);
  const options = (found.data?.items ?? []).map((s) => ({ value: s.id, label: `${localized(s.legal_name, locale)} · ${isolate(s.student_number)}` }));
  const all = [...picked, ...options.filter((o) => !picked.some((p) => p.value === o.value))];
  return (
    <MultiSelect
      label={t('messages.audience.students')}
      placeholder={t('messages.studentSearch')}
      data={all}
      value={value}
      onChange={(ids) => {
        setPicked(all.filter((o) => ids.includes(o.value)));
        onChange(ids);
      }}
      searchable
      searchValue={text}
      onSearchChange={setText}
      filter={({ options: list }) => list}
      nothingFoundMessage={q.length < 2 ? t('messages.studentSearchHint') : t('messages.studentNone')}
      maxValues={50}
    />
  );
}

const announcementColor: Record<string, string> = { shown: 'teal', upcoming: 'yellow', ended: 'gray' };

export function AnnouncementBadge({ state }: { state: string }) {
  const { t } = useTranslation();
  return (
    <Badge variant="light" radius="sm" color={announcementColor[state]}>
      {t(`announce.state.${state}`)}
    </Badge>
  );
}
