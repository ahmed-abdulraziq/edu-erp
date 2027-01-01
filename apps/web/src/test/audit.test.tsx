import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { sessions } from '../auth/session';
import { applyLocale } from '../i18n';
import { AuditPage } from '../pages/account/AuditPage';
import { fakeJwt, json, mockApi } from './api';
import { renderAt, Route } from './render';

const t = (ar: string, en = ar) => ({ ar, en });
const line = (id: string, over: object = {}) => ({
  id, occurred_at: '2026-12-31T06:14:00Z', category: 'data_access', action: 'student.health.read', action_name: t('الاطلاع على السجل الصحي'), outcome: 'success',
  actor: { kind: 'staff', name: t('أمل الزهراني'), organization: null, profile_id: 'p1' },
  resource: { type: 'student', name: t('طالب'), id: 's1', label: t('S-1042') }, ip_address: null, school: null, ...over,
});

describe('the audit log', () => {
  beforeEach(() => {
    applyLocale('ar');
    sessions.set('staff', { accessToken: fakeJwt({ tid: 't' }), expiresAt: Date.now() + 600_000 });
  });

  it('searches by our team, opens the student from the line, and pages back in time', async () => {
    const queries: URLSearchParams[] = [];
    mockApi({
      'GET /api/core/staff': () => json([]),
      'GET /api/core/audit': (request) => {
        const query = new URL(request.url).searchParams;
        queries.push(query);
        if (query.get('after')) return json({ items: [line('older')], total: null, next: null });
        return query.get('by') === 'platform'
          ? json({ items: [line('ours', { actor: { kind: 'platform', name: null, organization: null, profile_id: null }, resource: { type: 'subscription', name: t('اشتراك'), id: null, label: null } })], total: 1, next: null })
          : json({ items: [line('1'), line('2', { outcome: 'denied' })], total: 51, next: '9_x' });
      },
    });
    renderAt('/audit', <Route path="/audit" element={<AuditPage app="staff" />} />);
    expect(await screen.findByTestId('audit-total')).toHaveTextContent('51');
    expect(screen.getAllByRole('link', { name: /S-1042/ })[0]).toHaveAttribute('href', '/students/s1');
    expect(within(screen.getByRole('table')).getByText('مُنع')).toBeInTheDocument();
    await userEvent.click(screen.getByRole('button', { name: 'أظهر الأقدم' }));
    await waitFor(() => expect(screen.getAllByRole('link', { name: /S-1042/ })).toHaveLength(3));
    expect(queries.at(-1)?.get('after')).toBe('9_x');

    await userEvent.selectOptions(screen.getByLabelText('من فعله'), 'platform');
    await userEvent.click(screen.getByRole('button', { name: 'ابحث' }));
    await waitFor(() => expect(within(screen.getByRole('table')).getByText('فريق المنصة')).toBeInTheDocument());
    expect(queries.at(-1)?.get('by')).toBe('platform');
    expect(queries.at(-1)?.get('person')).toBeNull();
  });

  it('starts from the student it was opened for, over a year', async () => {
    const queries: URLSearchParams[] = [];
    mockApi({
      'GET /api/core/staff': () => json([]),
      'GET /api/core/audit': (request) => {
        queries.push(new URL(request.url).searchParams);
        return json({ items: [], total: 0, next: null });
      },
    });
    renderAt('/audit?record=S-1042', <Route path="/audit" element={<AuditPage app="staff" />} />);
    await screen.findByText('لا شيء في هذه الفترة بهذا البحث.');
    expect(queries[0]?.get('record')).toBe('S-1042');
    expect(Date.parse(queries[0]!.get('to')!) - Date.parse(queries[0]!.get('from')!)).toBe(365 * 86_400_000);
    expect(screen.queryByRole('button', { name: /Excel/ })).toBeNull();
    // البحث نفسه ثانية: سطر وصل بعد الأول
    await userEvent.click(screen.getByRole('button', { name: 'ابحث' }));
    await waitFor(() => expect(queries).toHaveLength(2));
  });
});
