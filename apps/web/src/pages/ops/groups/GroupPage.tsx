import { Alert, Anchor, Badge, Button, Grid, Select, Stack, Table, Text, TextInput } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useParams } from 'react-router';
import { opsApi, unwrap, type CoreModel } from '../../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { tokens } from '../../../theme/tokens';
import { money } from '../../staff/money';
import { dayBefore, Row, StageBadge } from '../../staff/subscription/shared';
import { Card, CardTitle, formatDate, Ltr, PageHeader } from '../../staff/ui';
import { ActionModal } from '../billing/ActionModal';
import { PartyForm } from '../billing/PartyForm';
import { Bills, ContractCard, Stages, type School } from '../billing/SchoolPage';
import { AddToContract, GroupContract } from './GroupContract';

export type Group = CoreModel<'GroupItem'>;
export type ContractPage = CoreModel<'GroupContractPage'>;
type Linked = Group['schools'][number];

/** المجموعة عندنا: مدارسها، وعقدها وحصة كل مدرسة منه، وفواتيرها، وخروج مدرسة منها. */
export function GroupPage() {
  const { groupId = '' } = useParams();
  const loaded = useLoad(async () => {
    const path = { params: { path: { groupId } } };
    const [group, contract] = await Promise.all([unwrap(opsApi.core.GET('/ops/groups/{groupId}', path)), unwrap(opsApi.core.GET('/ops/groups/{groupId}/contract', path))]);
    const order = group.schools.map((s) => s.tenant_id); // الترتيب نفسه في الجدولين
    return { group, contract: { ...contract, schools: contract.schools.toSorted((a, b) => order.indexOf(a.tenant_id) - order.indexOf(b.tenant_id)) } };
  }, [groupId]);
  return <LoadState loaded={loaded}>{(data) => <Page key={groupId} {...data} reload={loaded.reload} />}</LoadState>;
}

function Page({ group, contract: page, reload }: { group: Group; contract: ContractPage; reload: () => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [leaving, setLeaving] = useState<Linked>();
  const [editing, setEditing] = useState(false);
  const [inviting, setInviting] = useState(false);
  const { subscription: s, contract, billing } = page;
  const active = group.schools.filter((x) => !x.valid_to);
  const left = group.schools.filter((x) => x.valid_to);
  const over = !!s && ['cancelled', 'terminated', 'suspended', 'read_only'].includes(s.stage.state) && s.stage.reason === 'ended';
  const asSchool: School | null = s && { school: group.name, short_code: group.short_code, subscription: s, contract, billing, history: page.history };
  return (
    <>
      <div>
        <Anchor component={Link} to="/ops/groups" fz="sm">
          {t('ops.nav.groups')}
        </Anchor>
        <PageHeader
          title={localized(group.name, locale)}
          subtitle={[t('ops.group.count', { count: String(active.length) }), s && localized(s.plan_name, locale), s && t('ops.billing.students', { count: s.students.toLocaleString('en-US') })].filter(Boolean).join(' · ')}
          actions={s && <StageBadge state={s.stage.state} />}
        />
      </div>
      <Grid gap="lg">
        <Grid.Col span={{ base: 12, md: 8 }}>
          <Stack gap="lg">
            <Schools active={active} page={page} onLeave={setLeaving} />
            {active.length > 0 && (!s?.contracted || over) && <GroupContract key={page.schools.map((x) => x.tenant_id).join()} groupId={group.tenant_id} page={page} onSigned={reload} />}
            {s?.contracted && !over && <AddToContract groupId={group.tenant_id} page={page} onAdded={reload} />}
            {asSchool && <Stages school={asSchool} tenantId={group.tenant_id} onChanged={reload} />}
            {asSchool && <Bills school={asSchool} tenantId={group.tenant_id} onChanged={reload} />}
          </Stack>
        </Grid.Col>
        <Grid.Col span={{ base: 12, md: 4 }}>
          <Stack gap="lg">
            <LinkSchool groupId={group.tenant_id} onLinked={reload} />
            <Card>
              <CardTitle
                actions={
                  <Button variant="subtle" size="compact-sm" onClick={() => setInviting(true)}>
                    {t('ops.group.inviteAdmin')}
                  </Button>
                }
              >
                {t('ops.group.admin')}
              </CardTitle>
              <div style={{ padding: '4px 20px 16px' }}>
                {group.admins.length === 0 && (
                  <Text fz="sm" c="dimmed" py="sm">
                    {t('ops.group.noAdmin')}
                  </Text>
                )}
                {group.admins.map((a) => (
                  <Row key={a.email} label={<Ltr>{a.email}</Ltr>} value={`${localized(a.name, locale)} · ${t(`ops.admin.${a.status}`, { defaultValue: a.status })}`} />
                ))}
              </div>
            </Card>
            {contract && s && <ContractCard contract={contract} subscription={s} />}
            <Card>
              <CardTitle
                actions={
                  billing && (
                    <Button variant="subtle" size="compact-sm" onClick={() => setEditing((e) => !e)}>
                      {t(editing ? 'action.cancel' : 'action.edit')}
                    </Button>
                  )
                }
              >
                {t('ops.party.title')}
              </CardTitle>
              <Stack p="lg" gap="sm">
                {billing && !editing ? (
                  <div>
                    <Row label={t('ops.party.name')} value={billing.name} />
                    <Row label={t('ops.party.vat_number')} value={billing.vat_number ? <Ltr>{billing.vat_number}</Ltr> : t('ops.party.noVat')} />
                    <Row label={t('ops.party.commercial_registration')} value={<Ltr>{billing.commercial_registration}</Ltr>} />
                    <Row label={t('ops.party.address')} value={[billing.building_number, billing.street, billing.district, billing.city, billing.postal_zone].join('، ')} />
                  </div>
                ) : (
                  <PartyForm
                    party={billing}
                    action={t('action.save')}
                    onSubmit={async (body) => {
                      await unwrap(opsApi.core.PUT('/ops/groups/{groupId}/billing-details', { params: { path: { groupId: group.tenant_id } }, body }));
                      setEditing(false);
                      reload();
                    }}
                  />
                )}
              </Stack>
            </Card>
            {left.length > 0 && (
              <Card>
                <CardTitle>{t('ops.group.left')}</CardTitle>
                <div style={{ padding: '4px 20px 16px' }}>
                  {left.map((x) => (
                    <Row key={x.link_id} label={localized(x.name, locale)} value={`${formatDate(x.valid_to, locale)} · ${x.end_document_ref ?? ''}`} />
                  ))}
                </div>
              </Card>
            )}
          </Stack>
        </Grid.Col>
      </Grid>
      {leaving && <Leave group={group} school={leaving} covered={!!s?.schools.some((x) => x.tenant_id === leaving.tenant_id)} onDone={reload} onClose={() => setLeaving(undefined)} />}
      {inviting && (
        <ActionModal
          title={t('ops.group.inviteAdmin')}
          text={t('ops.group.inviteHint')}
          action={t('ops.operators.send')}
          fields={[
            { name: 'name', label: t('ops.create.adminName') },
            { name: 'email', label: t('ops.create.adminEmail'), dir: 'ltr' },
          ]}
          onSubmit={async (v) => {
            await unwrap(
              opsApi.core.POST('/ops/groups/{tenantId}/admins', {
                params: { path: { tenantId: group.tenant_id } },
                body: { email: v.email!.trim(), display_name: { ar: v.name!.trim(), en: null }, role: 'group_admin', campus_id: null, kind: 'group_staff', locale, phone: null },
              }),
            );
            reload();
          }}
          onClose={() => setInviting(false)}
        />
      )}
    </>
  );
}

/** مدارس المجموعة الآن: ما يغطيه عقدها بحصته منه، وما له اشتراكه أو لا يغطيه شيء بعد. */
function Schools({ active, page, onLeave }: { active: Linked[]; page: ContractPage; onLeave: (s: Linked) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const s = page.subscription;
  const shares = new Map(s?.schools.map((x) => [x.tenant_id, x]));
  const own = new Map(page.schools.map((x) => [x.tenant_id, x.own_contract_until]));
  const total = [...shares.values()];
  const sum = (of: 'students' | 'share' | 'alone') => total.reduce((n, x) => n + x[of], 0);
  return (
    <Card>
      <CardTitle>{t('ops.group.schools')}</CardTitle>
      {active.length === 0 ? (
        <Text p="lg" c="dimmed">
          {t('ops.group.noSchools')}
        </Text>
      ) : (
        <Table.ScrollContainer minWidth={680}>
          <Table verticalSpacing="sm" horizontalSpacing="md" data-testid="group-schools">
            <Table.Thead bg={tokens.color.surfaceMuted}>
              <Table.Tr>
                <Table.Th>{t('ops.col.school')}</Table.Th>
                <Table.Th>{t('ops.group.students')}</Table.Th>
                <Table.Th>{t('ops.group.share')}</Table.Th>
                <Table.Th>{t('ops.group.alone')}</Table.Th>
                <Table.Th />
              </Table.Tr>
            </Table.Thead>
            <Table.Tbody>
              {active.map((x) => {
                const share = shares.get(x.tenant_id);
                const until = own.get(x.tenant_id);
                return (
                  <Table.Tr key={x.link_id}>
                    <Table.Th scope="row">
                      <Anchor component={Link} to={`/ops/schools/${x.tenant_id}`} fw={600}>
                        {localized(x.name, locale)}
                      </Anchor>
                      <Text fz="xs" c="dimmed" fw={400}>
                        {t(`ops.link.${x.link_type}`)} · {t('ops.group.since', { date: formatDate(x.valid_from, locale) })}
                      </Text>
                    </Table.Th>
                    {share ? (
                      <>
                        <Table.Td>{share.students.toLocaleString('en-US')}</Table.Td>
                        <Table.Td fw={600}>{money(share.share)}</Table.Td>
                        <Table.Td c="dimmed">{money(share.alone)}</Table.Td>
                      </>
                    ) : (
                      <Table.Td colSpan={3}>
                        <Badge variant="light" radius="sm" tt="none" color={until ? 'blue' : 'yellow'}>
                          {until ? t('ops.group.own', { date: formatDate(dayBefore(until), locale) }) : t('ops.group.uncovered')}
                        </Badge>
                      </Table.Td>
                    )}
                    <Table.Td ta="end">
                      <Button size="compact-sm" variant="subtle" color="red" onClick={() => onLeave(x)}>
                        {t('ops.group.leave')}
                      </Button>
                    </Table.Td>
                  </Table.Tr>
                );
              })}
            </Table.Tbody>
            {total.length > 1 && (
              <Table.Tfoot>
                <Table.Tr>
                  <Table.Th>{t('ops.group.sum')}</Table.Th>
                  <Table.Th>{sum('students').toLocaleString('en-US')}</Table.Th>
                  <Table.Th>{money(sum('share'))}</Table.Th>
                  <Table.Th>{money(sum('alone'))}</Table.Th>
                  <Table.Th />
                </Table.Tr>
              </Table.Tfoot>
            )}
          </Table>
        </Table.ScrollContainer>
      )}
    </Card>
  );
}

function LinkSchool({ groupId, onLinked }: { groupId: string; onLinked: () => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const schools = useLoad(() => unwrap(opsApi.core.GET('/ops/schools')), []);
  const [v, setV] = useState({ school: null as string | null, type: 'owned', document: '' });
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const link = async () => {
    setBusy(true);
    setError(undefined);
    try {
      await unwrap(opsApi.core.POST('/ops/groups/{groupId}/schools', { params: { path: { groupId } }, body: { school_tenant_id: v.school, link_type: v.type, document_ref: v.document.trim() } }));
      setV({ ...v, school: null, document: '' });
      onLinked();
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  return (
    <Card>
      <CardTitle>{t('ops.group.link')}</CardTitle>
      <Stack p="lg" gap="sm">
        <Select label={t('ops.col.school')} searchable data={(schools.data ?? []).map((s) => ({ value: s.tenant_id, label: `${localized(s.name, locale)} (${s.short_code})` }))} value={v.school} onChange={(school) => setV({ ...v, school })} />
        <Select label={t('ops.link.type')} allowDeselect={false} data={['owned', 'managed', 'affiliated'].map((x) => ({ value: x, label: t(`ops.link.${x}`) }))} value={v.type} onChange={(type) => type && setV({ ...v, type })} />
        <TextInput label={t('ops.link.document')} value={v.document} onChange={(e) => setV({ ...v, document: e.currentTarget.value })} />
        <Text fz="xs" c="dimmed" lh={1.7}>
          {t('ops.group.linkHint')}
        </Text>
        <ErrorAlert error={error} />
        <Button loading={busy} disabled={!v.school || !v.document.trim()} onClick={link}>
          {t('ops.group.linkDo')}
        </Button>
      </Stack>
    </Card>
  );
}

function Leave({ group, school, covered, onDone, onClose }: { group: Group; school: Linked; covered: boolean; onDone: () => void; onClose: () => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  return (
    <ActionModal
      title={t('ops.leave.title', { school: localized(school.name, locale) })}
      text={t('ops.leave.text')}
      note={
        <Alert variant="light" color="orange" data-testid="leave-effects">
          <ul style={{ margin: 0, paddingInlineStart: 18 }}>
            {['data', 'numbers', 'family', covered ? 'covered' : 'own'].map((k) => (
              <li key={k} style={{ marginBlock: 4 }}>
                {t(`ops.leave.${k}`)}
              </li>
            ))}
          </ul>
        </Alert>
      }
      action={t('ops.group.leave')}
      danger
      fields={[
        { name: 'document', label: t('ops.link.document') },
        { name: 'code', label: t('ops.leave.code'), hint: t('ops.leave.codeHint', { code: `\u2066${school.short_code}\u2069` }), dir: 'ltr' },
      ]}
      onSubmit={async (v) => {
        await unwrap(opsApi.core.POST('/ops/groups/{groupId}/schools/{schoolId}/end', { params: { path: { groupId: group.tenant_id, schoolId: school.tenant_id } }, body: { document_ref: v.document!.trim(), short_code: v.code!.trim() } }));
        onDone();
      }}
      onClose={onClose}
    />
  );
}
