import { Button, Modal, Radio, Select, Stack, Text, Textarea, TextInput } from '@mantine/core';
import { useDisclosure } from '@mantine/hooks';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { staffApi, unwrap, type SisModel } from '../../api/client';
import { ErrorAlert } from '../../components/common';
import { useLocale } from '../../components/locale';
import { localized } from '../../i18n';

type Profile = SisModel<'StudentProfile'>;

const reasons = ['relocation', 'other_school', 'financial', 'academic', 'health', 'other'] as const;
const policies = ['cancel_unissued', 'prorate_credit'] as const;

const today = () => new Intl.DateTimeFormat('en-CA', { timeZone: 'Asia/Riyadh' }).format(new Date());

/** خروج طالب منتظم: انسحاب بسببه وسياسة رسومه، أو نقل لمدرسة أخرى. لا خيار مسبق للرسوم: قرار مالي يختاره المسجّل. */
export function LeaveStudent({ kind, profile, onDone }: { kind: 'withdraw' | 'transfer'; profile: Profile; onDone: (p: Profile) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [opened, { open, close }] = useDisclosure();
  const [date, setDate] = useState(today);
  const [reason, setReason] = useState<string | null>(null);
  const [policy, setPolicy] = useState<string>('');
  const [note, setNote] = useState('');
  const [error, setError] = useState<unknown>();
  const [busy, setBusy] = useState(false);
  const withdraw = kind === 'withdraw';
  const name = localized(profile.legal_name, locale);

  const save = async () => {
    setBusy(true);
    setError(undefined);
    const path = { studentId: profile.id };
    try {
      onDone(
        await unwrap(
          withdraw
            ? staffApi.sis.POST('/students/{studentId}/withdrawal', { params: { path }, body: { effective_date: date, reason_code: reason, fee_policy: policy, note: note.trim() || null } })
            : staffApi.sis.POST('/students/{studentId}/transfer', { params: { path }, body: { effective_date: date, destination_name: note.trim() || null } }),
        ),
      );
      close();
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };

  return (
    <>
      <Button variant="default" c={withdraw ? 'red' : undefined} onClick={open}>
        {t(`student.leave.${kind}`)}
      </Button>
      <Modal opened={opened} onClose={close} title={t(`student.leave.${kind}`)}>
        <Stack>
          <Text c="dimmed">{withdraw ? t('student.leave.withdrawHint', { name }) : t('student.leave.transferHint', { name })}</Text>
          <TextInput type="date" dir="ltr" label={t('student.leave.date')} value={date} max={today()} onChange={(e) => setDate(e.currentTarget.value)} />
          {withdraw ? (
            <>
              <Select label={t('student.leave.reason')} data={reasons.map((r) => ({ value: r, label: t(`leaveReason.${r}`) }))} value={reason} onChange={setReason} />
              <Radio.Group label={t('student.leave.feePolicy')} description={t('student.leave.feeHint')} value={policy} onChange={setPolicy}>
                <Stack gap="xs" mt="xs">
                  {policies.map((p) => (
                    <Radio key={p} value={p} label={t(`student.leave.feePolicy.${p}`)} />
                  ))}
                </Stack>
              </Radio.Group>
              <Textarea label={t('student.leave.note')} value={note} maxLength={200} onChange={(e) => setNote(e.currentTarget.value)} />
            </>
          ) : (
            <TextInput label={t('student.leave.destination')} value={note} maxLength={200} onChange={(e) => setNote(e.currentTarget.value)} />
          )}
          <ErrorAlert error={error} />
          <Button color={withdraw ? 'red' : undefined} onClick={save} loading={busy} disabled={!date || (withdraw && (!reason || !policy))}>
            {t(`student.leave.${kind}`)}
          </Button>
        </Stack>
      </Modal>
    </>
  );
}
