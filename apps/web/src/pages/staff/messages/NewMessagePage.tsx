import { Alert, Anchor, Button, Checkbox, Group, Radio, Stack, Text, Textarea, TextInput } from '@mantine/core';
import { useDebouncedValue } from '@mantine/hooks';
import { useMemo, useState, type ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { useNavigate, useSearchParams } from 'react-router';
import { ApiError, staffApi, unwrap, type SisModel } from '../../../api/client';
import { ErrorAlert, useLoad } from '../../../components/common';
import { tokens } from '../../../theme/tokens';
import { money } from '../money';
import { useMe } from '../StaffShell';
import { Card, CardTitle, isolate, PageHeader } from '../ui';
import { audienceReady, AudiencePicker, wholeSchool, type Audience } from './shared';
import './messages.css';

type Preview = SisModel<'MessagePreview'>;
type Option = SisModel<'SmsOption'>;

const maxParts = 4;

/** رسالة جديدة: لمن وماذا وكيف، والعدد والكلفة ظاهران قبل الإرسال. */
export function NewMessagePage() {
  const { t } = useTranslation();
  const navigate = useNavigate();
  const trial = useMe().subscription_state === 'trial';
  const [params] = useSearchParams();
  const student = params.get('student');
  const [audience, setAudience] = useState<Audience>(student ? { kind: 'students', ids: [student] } : wholeSchool);
  const [both, setBoth] = useState(false);
  const [title, setTitle] = useState('');
  const [text, setText] = useState('');
  const [english, setEnglish] = useState(false);
  const [titleEn, setTitleEn] = useState('');
  const [textEn, setTextEn] = useState('');
  const [sms, setSms] = useState('none');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  // المفتاح نفسه لكل محاولات هذه الشاشة: ضغطة ثانية بعد انقطاع لا ترسل مرتين
  const [requestId] = useState(() => crypto.randomUUID());

  const content = useMemo(
    () => ({ title, title_en: english ? titleEn : null, text, text_en: english ? textEn : null, audience: audience.kind, audience_ids: audience.ids, both_guardians: both }),
    [title, titleEn, text, textEn, english, audience, both],
  );
  const [asked] = useDebouncedValue(content, 400);
  const preview = useLoad<Preview | null>(() => (audienceReady({ kind: asked.audience, ids: asked.audience_ids }) ? unwrap(staffApi.sis.POST('/messages/preview', { body: asked })) : Promise.resolve(null)), [asked]);
  const p = preview.data ?? null;
  const settled = asked === content && !preview.loading;
  const option = p?.options.find((o) => o.sms === sms) ?? p?.options[0];
  const parts = p ? Math.max(p.parts_ar, p.parts_en) : 0;
  const tooLong = option?.sms !== 'none' && parts > maxParts;
  const ready = settled && !!p && p.guardians > 0 && !!title.trim() && !!text.trim() && (!english || (!!titleEn.trim() && !!textEn.trim())) && !tooLong;

  const send = async () => {
    setBusy(true);
    setError(undefined);
    try {
      const { id } = await unwrap(staffApi.sis.POST('/messages', { body: { request_id: requestId, content, sms: option!.sms, accepted_cost: option!.cost } }));
      navigate(`/messages/${id}`, { replace: true });
    } catch (e) {
      setError(e);
      if (e instanceof ApiError && e.code === 'cost_changed') preview.reload();
      setBusy(false);
    }
  };

  return (
    <>
      <PageHeader title={t('messages.new')} subtitle={t('messages.newHint')} />
      {trial && (
        <Alert variant="light" color="blue">
          {t('messages.trial')}
        </Alert>
      )}
      <div className="message-columns">
        <Stack gap="lg" miw={0}>
          <Card>
            <CardTitle>{t('messages.to')}</CardTitle>
            <Stack p="lg" gap="md">
              <AudiencePicker value={audience} onChange={setAudience} students />
              <Checkbox label={t('messages.both')} checked={both} onChange={(e) => setBoth(e.currentTarget.checked)} />
            </Stack>
          </Card>
          <Card>
            <CardTitle>{t('messages.text')}</CardTitle>
            <Stack p="lg" gap="md">
              <TextInput label={t('messages.subject')} value={title} maxLength={100} onChange={(e) => setTitle(e.currentTarget.value)} />
              <Textarea label={t('messages.body')} value={text} maxLength={1000} autosize minRows={5} maxRows={14} onChange={(e) => setText(e.currentTarget.value)} />
              {english ? (
                <>
                  <TextInput label={t('messages.subjectEn')} dir="ltr" value={titleEn} maxLength={100} onChange={(e) => setTitleEn(e.currentTarget.value)} />
                  <Textarea label={t('messages.bodyEn')} dir="ltr" value={textEn} maxLength={1000} autosize minRows={4} maxRows={14} onChange={(e) => setTextEn(e.currentTarget.value)} />
                  <Anchor component="button" type="button" fz="sm" onClick={() => setEnglish(false)}>
                    {t('messages.removeEnglish')}
                  </Anchor>
                </>
              ) : (
                <Anchor component="button" type="button" fz="sm" onClick={() => setEnglish(true)} style={{ alignSelf: 'flex-start' }}>
                  {t('messages.addEnglish')}
                </Anchor>
              )}
            </Stack>
          </Card>
          {p && (
            <Card>
              <CardTitle>{t('messages.how')}</CardTitle>
              <Radio.Group value={option?.sms ?? 'none'} onChange={setSms} p="lg" aria-label={t('messages.how')}>
                <Stack gap="sm">
                  {p.options.map((o) => (
                    <Radio.Card key={o.sms} value={o.sms} p="md" radius="md" className="message-option">
                      <Group wrap="nowrap" align="flex-start">
                        <Radio.Indicator />
                        <div>
                          <Text fw={600}>{t(`messages.sms.${o.sms}`)}</Text>
                          <Text fz="sm" c="dimmed">
                            {o.sms === 'none' ? t('messages.sms.noneNote', { joined: money(p.guardians - p.not_joined), total: money(p.guardians) }) : t('messages.sms.note', { count: money(o.recipients) })}
                          </Text>
                        </div>
                      </Group>
                    </Radio.Card>
                  ))}
                </Stack>
              </Radio.Group>
            </Card>
          )}
        </Stack>
        <Stack gap="lg" miw={0}>
          <Card>
            <CardTitle>{t('messages.before')}</CardTitle>
            <Stack p="lg" gap="sm">
              {p && option ? <Facts p={p} option={option} /> : <Text c="dimmed">{t(audienceReady(audience) ? 'messages.counting' : 'messages.chooseAudience')}</Text>}
              {tooLong && (
                <Text fz="sm" c={tokens.color.danger} role="alert">
                  {t('error.sms_too_long')}
                </Text>
              )}
              <ErrorAlert error={error ?? preview.error} />
              <Button onClick={() => void send()} loading={busy} disabled={!ready} fullWidth>
                {p && p.guardians > 0 ? t('messages.sendTo', { count: money(p.guardians) }) : t('messages.send')}
              </Button>
            </Stack>
          </Card>
          {p && option && option.sms !== 'none' && text.trim() && (
            <Card>
              <CardTitle>{t('messages.phone')}</CardTitle>
              <Stack p="lg" gap="xs">
                <Text className="message-bubble" dir="auto">
                  {p.sms_text}
                </Text>
                <Text fz="sm" c="dimmed">
                  {t('messages.length', { chars: String(p.sms_text.length), parts: String(p.parts_ar) })}
                </Text>
              </Stack>
            </Card>
          )}
        </Stack>
      </div>
    </>
  );
}

function Facts({ p, option }: { p: Preview; option: Option }) {
  const { t } = useTranslation();
  const notes = [
    p.muted > 0 && t('messages.note.muted', { count: money(p.muted) }),
    option.sms !== 'none' && p.sms_muted > 0 && t('messages.note.smsMuted', { count: money(p.sms_muted) }),
    p.no_phone > 0 && t('messages.note.noPhone', { count: money(p.no_phone) }),
    p.without_guardian > 0 && t('messages.note.noGuardian', { count: money(p.without_guardian) }),
    option.sms === 'none' && p.not_joined > 0 && t('messages.note.notJoined', { count: money(p.not_joined) }),
  ].filter(Boolean);
  const row = (label: string, value: ReactNode, testId?: string) => (
    <Group justify="space-between" wrap="nowrap" pb="xs" style={{ borderBottom: `1px solid ${tokens.color.divider}` }}>
      <Text c="dimmed">{label}</Text>
      <Text fw={600} data-testid={testId}>
        {value}
      </Text>
    </Group>
  );
  return (
    <>
      {row(t('messages.fact.students'), money(p.students))}
      {row(t('messages.fact.guardians'), money(p.guardians), 'message-guardians')}
      {option.sms !== 'none' && (
        <>
          {row(t('messages.fact.sms'), isolate(option.recipients * p.parts_ar === option.parts && p.parts_ar > 1 ? `${option.recipients.toLocaleString('en-US')} × ${p.parts_ar} = ${option.parts.toLocaleString('en-US')}` : option.parts.toLocaleString('en-US')), 'message-sms')}
          {p.remaining !== null && row(t('messages.fact.remaining'), money(Math.max(0, p.remaining)))}
          {row(t('messages.fact.cost'), option.cost > 0 ? t('money.sar', { amount: money(option.cost) }) : t('messages.fact.free'), 'message-cost')}
        </>
      )}
      {notes.length > 0 && (
        <Text fz="sm" c="dimmed">
          {notes.join(' ')}
        </Text>
      )}
    </>
  );
}
