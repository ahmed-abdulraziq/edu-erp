import { Button, Checkbox, Group, Stack, Text, Textarea, TextInput } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { staffApi, unwrap, type SisModel } from '../../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { tokens } from '../../../theme/tokens';
import { schoolToday } from '../attendance';
import { useMe } from '../StaffShell';
import { Card, CardTitle, formatDate } from '../ui';
import { AnnouncementBadge, audienceReady, AudiencePicker, canSendMessages, useAudienceText, wholeSchool, type Audience, type AudienceKind } from './shared';

type Row = SisModel<'AnnouncementRow'>;

/** إعلانات المدرسة: تظهر لمن وُجّهت إليه بين تاريخيها، ثم تختفي وحدها. */
export function Announcements({ adding, onAdding }: { adding: boolean; onAdding: (open: boolean) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const audience = useAudienceText();
  const me = useMe();
  const editor = canSendMessages(me);
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/announcements')), []);
  const [editing, setEditing] = useState<string>();
  const saved = () => {
    setEditing(undefined);
    onAdding(false);
    loaded.reload();
  };
  const seenBy = (a: Row) => t(a.for_guardians && a.for_students ? 'announce.for.both' : a.for_students ? 'announce.for.students' : 'announce.for.guardians');
  return (
    <>
      {adding && <AnnouncementForm onSaved={saved} onClose={() => onAdding(false)} />}
      <LoadState loaded={loaded}>
        {(list) => (
          <Card>
            <CardTitle>{t('announce.title')}</CardTitle>
            <Text fz="sm" c="dimmed" px="lg" pt="md">
              {t('announce.hint')}
            </Text>
            <Stack gap={0} px="lg" pb="md">
              {list.length === 0 && (
                <Text c="dimmed" py="md">
                  {t('announce.none')}
                </Text>
              )}
              {list.map((a, i) =>
                editing === a.id ? (
                  <div key={a.id} style={{ padding: '16px 0' }}>
                    <AnnouncementForm row={a} onSaved={saved} onClose={() => setEditing(undefined)} />
                  </div>
                ) : (
                  <Group key={a.id} justify="space-between" py="md" wrap="nowrap" style={{ borderTop: i ? `1px solid ${tokens.color.divider}` : undefined }}>
                    <div style={{ minWidth: 0 }}>
                      <Text fw={600}>
                        <bdi>{a.title}</bdi>
                      </Text>
                      <Text fz="sm" c="dimmed">
                        {[audience(a.audience), seenBy(a), t('announce.dates', { from: formatDate(a.starts_on, locale), to: formatDate(a.ends_on, locale) })].join(' · ')}
                      </Text>
                    </div>
                    <Group gap="sm" wrap="nowrap">
                      <AnnouncementBadge state={a.state} />
                      {editor && (
                        <Button variant="default" size="xs" onClick={() => setEditing(a.id)} aria-label={t('announce.edit', { title: a.title })}>
                          {t('action.edit')}
                        </Button>
                      )}
                    </Group>
                  </Group>
                ),
              )}
            </Stack>
          </Card>
        )}
      </LoadState>
    </>
  );
}

function AnnouncementForm({ row, onSaved, onClose }: { row?: Row; onSaved: () => void; onClose: () => void }) {
  const { t } = useTranslation();
  const portal = useMe().features.includes('sis.student_portal');
  const [title, setTitle] = useState(row?.title ?? '');
  const [text, setText] = useState(row?.text ?? '');
  const [english, setEnglish] = useState(!!row?.title_en);
  const [titleEn, setTitleEn] = useState(row?.title_en ?? '');
  const [textEn, setTextEn] = useState(row?.text_en ?? '');
  const [audience, setAudience] = useState<Audience>(row ? { kind: row.audience.kind as AudienceKind, ids: row.audience_ids } : wholeSchool);
  const [guardians, setGuardians] = useState(row?.for_guardians ?? true);
  const [students, setStudents] = useState(row?.for_students ?? portal);
  const [from, setFrom] = useState(row?.starts_on ?? schoolToday());
  const [to, setTo] = useState(row?.ends_on ?? '');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const ready = !!title.trim() && !!text.trim() && (!english || (!!titleEn.trim() && !!textEn.trim())) && audienceReady(audience) && (guardians || students) && !!from && !!to && to >= from;

  const run = async (action: () => Promise<unknown>) => {
    setBusy(true);
    setError(undefined);
    try {
      await action();
      onSaved();
    } catch (e) {
      setError(e);
      setBusy(false);
    }
  };
  const save = () => {
    const body = { title, title_en: english ? titleEn : null, text, text_en: english ? textEn : null, audience: audience.kind, audience_ids: audience.ids, for_guardians: guardians, for_students: students, starts_on: from, ends_on: to };
    return run(() => unwrap(row ? staffApi.sis.PUT('/announcements/{announcementId}', { params: { path: { announcementId: row.id } }, body }) : staffApi.sis.POST('/announcements', { body })));
  };
  const remove = () => run(() => unwrap(staffApi.sis.DELETE('/announcements/{announcementId}', { params: { path: { announcementId: row!.id } } })));

  return (
    <Card role="region" aria-label={t(row ? 'announce.editTitle' : 'announce.new')}>
      <CardTitle>{t(row ? 'announce.editTitle' : 'announce.new')}</CardTitle>
      <Stack p="lg" gap="md" maw={760}>
        <TextInput label={t('messages.subject')} value={title} maxLength={100} onChange={(e) => setTitle(e.currentTarget.value)} />
        <Textarea label={t('announce.body')} value={text} maxLength={1000} autosize minRows={3} maxRows={12} onChange={(e) => setText(e.currentTarget.value)} />
        <Checkbox label={t('announce.english')} checked={english} onChange={(e) => setEnglish(e.currentTarget.checked)} />
        {english && (
          <>
            <TextInput label={t('messages.subjectEn')} dir="ltr" value={titleEn} maxLength={100} onChange={(e) => setTitleEn(e.currentTarget.value)} />
            <Textarea label={t('messages.bodyEn')} dir="ltr" value={textEn} maxLength={1000} autosize minRows={3} maxRows={12} onChange={(e) => setTextEn(e.currentTarget.value)} />
          </>
        )}
        <AudiencePicker value={audience} onChange={setAudience} />
        {/* بلا بوابة طالب في الخطة: يراه أولياء الأمور وحدهم، ولا خيار يُعرض */}
        {(portal || students) && (
          <Checkbox.Group label={t('announce.seenBy')} value={[...(guardians ? ['guardians'] : []), ...(students ? ['students'] : [])]}
            onChange={(v) => {
              setGuardians(v.includes('guardians'));
              setStudents(v.includes('students'));
            }}>
            <Group mt="xs">
              <Checkbox value="guardians" label={t('announce.for.guardians')} />
              <Checkbox value="students" label={t('announce.for.students')} />
            </Group>
          </Checkbox.Group>
        )}
        <Group grow>
          <TextInput type="date" dir="ltr" label={t('announce.from')} value={from} onChange={(e) => setFrom(e.currentTarget.value)} />
          <TextInput type="date" dir="ltr" label={t('announce.to')} value={to} min={from} onChange={(e) => setTo(e.currentTarget.value)} />
        </Group>
        <ErrorAlert error={error} />
        <Group>
          <Button onClick={() => void save()} loading={busy} disabled={!ready}>
            {t(row ? 'action.save' : 'announce.publish')}
          </Button>
          <Button variant="default" onClick={onClose} disabled={busy}>
            {t('action.cancel')}
          </Button>
          {row && (
            <Button variant="subtle" color="red" onClick={() => void remove()} disabled={busy}>
              {t('announce.remove')}
            </Button>
          )}
        </Group>
      </Stack>
    </Card>
  );
}
