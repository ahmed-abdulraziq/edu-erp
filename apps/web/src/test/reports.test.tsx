import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { sessions } from '../auth/session';
import { applyLocale } from '../i18n';
import { percent } from '../pages/staff/reports/parts';
import { ReportsPage } from '../pages/staff/reports/ReportsPage';
import { StaffShell } from '../pages/staff/StaffShell';
import { fakeJwt, json, mockApi } from './api';
import { renderAt, Route } from './render';

const t = (ar: string, en: string | null = null) => ({ ar, en });
const me = (permissions: string[]) => () =>
  json({
    person_id: 'p', display_name: t('أمل', 'Amal'), locale: 'ar', is_operator: false, profile: { profile_id: 'pr', tenant_id: 't', kind: 'staff', school_name: t('النخبة') },
    permissions, features: ['sis.attendance', 'sis.students', 'sis.fees'],
  });
const collection = (over: object = {}) => ({
  as_of: '2027-09-10', currency: 'SAR', year: '2027-2028', installment: '1', installments: [{ seq: 1, due_on: '2027-09-15' }],
  rows: [{ grade_id: 'g1', grade: t('الأول', 'Grade 1'), students: 79, billed: 1000, collected: 740, remaining: 260, not_due: 260, overdue: 0 }],
  totals: { students: 79, invoices: 60, billed: 1000, collected: 740, remaining: 260, not_due: 260, overdue: 0, overdue_guardians: 0 }, opening_arrears: 214300, opening_guardians: 41, ...over,
});
const open = (url: string) => renderAt(url, <Route path="/" element={<StaffShell />}><Route path="reports/:report?" element={<ReportsPage />} /></Route>);

describe('reports', () => {
  beforeEach(() => {
    applyLocale('ar');
    sessions.set('staff', { accessToken: fakeJwt({ tid: 't' }), expiresAt: Date.now() + 600_000 });
  });

  it('never rounds an incomplete share up to all or down to nothing', () => {
    expect([percent(999, 1000), percent(9999, 10000), percent(1, 1000), percent(0, 5), percent(5, 5), percent(1, 0)].map((x) => x.replace(/[\u2066\u2069]/g, ''))).toEqual(['99.9%', '99.9%', '0.1%', '0%', '100%', '—']);
  });

  it('opens on the first report, filters it, and exports what is on the screen', async () => {
    const queries: string[] = [];
    mockApi({
      'GET /api/core/auth/me': me(['sis.fees.read', 'sis.student.read']),
      'GET /api/sis/academic/structure': () => json({ stages: [{ id: 's', grades: [{ id: 'g1', name: t('الأول') }] }] }),
      'GET /api/sis/reports/collection': (r) => (queries.push(new URL(r.url).search), json(collection())),
      'GET /api/sis/reports/collection/excel': (r) => (queries.push(`excel${new URL(r.url).search}`), new Response(new Blob(['x']))),
    });
    URL.createObjectURL = () => 'blob:x';
    URL.revokeObjectURL = () => undefined;
    open('/reports');
    const row = within(await screen.findByRole('row', { name: /الأول/ }));
    expect(row.getByText(/74%/)).toBeInTheDocument();
    expect(screen.getByTestId('report-billed')).toHaveTextContent('1,000');
    const menu = within(screen.getByRole('navigation', { name: 'قائمة التقارير' }));
    expect(menu.getAllByRole('link')).toHaveLength(4); // بلا الحضور: ليس في صلاحياته
    expect(menu.getByRole('link', { current: 'page' })).toHaveTextContent('التحصيل والمتأخرات');

    await userEvent.selectOptions(screen.getByLabelText('الجنسية'), 'SA');
    await userEvent.selectOptions(screen.getByLabelText('الصف'), 'g1');
    await waitFor(() => expect(queries.at(-1)).toBe('?grade_id=g1&nationality=SA'));
    await userEvent.click(screen.getByRole('button', { name: 'تصدير Excel' }));
    await waitFor(() => expect(queries.at(-1)).toBe('excel?installment=1&grade_id=g1&nationality=SA&locale=ar'));
  });

  it('runs a statement from the guardian in the address', async () => {
    mockApi({
      'GET /api/core/auth/me': me(['sis.fees.read']),
      'GET /api/sis/reports/statement/g': () => json({
        guardian_id: 'g', guardian: t('عبدالله القحطاني'), students: [t('سارة')], currency: 'SAR', from: '2027-09-01', to: '2027-09-10', opening_balance: 0, charged: 5375, paid: 6000, closing_balance: -625,
        entries: [
          { date: '2027-09-01', kind: 'invoice', number: 'FEE-1', installment_seq: 1, is_opening_balance: false, is_final: false, method: null, charge: 5375, paid: 0, balance: 5375 },
          { date: '2027-09-03', kind: 'payment', number: 'RC-1', installment_seq: 0, is_opening_balance: false, is_final: false, method: 'mada', charge: 0, paid: 6000, balance: -625 },
        ],
      }),
    });
    open('/reports/statement?guardian=g');
    expect(await screen.findByTestId('report-balance')).toHaveTextContent(/625.*رصيد له/);
    expect(screen.getByRole('row', { name: /دفعة · مدى/ })).toHaveTextContent('−625');
  });
});
