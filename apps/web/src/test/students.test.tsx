import { screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { sessions } from '../auth/session';
import { applyLocale } from '../i18n';
import { emptyGuardian, guardianBody, idError } from '../pages/staff/AddStudentPage';
import { StaffShell } from '../pages/staff/StaffShell';
import { StudentsPage } from '../pages/staff/StudentsPage';
import { fakeJwt, json, mockApi } from './api';
import { renderAt, Route } from './render';

describe('student identity', () => {
  it('follows the server rules: national ID for Saudis only, iqama for others, with the check digit', () => {
    expect(idError('SA', 'national_id', '1000000008')).toBeNull();
    expect(idError('SA', 'national_id', '1000000009')).toBe('id_number');
    expect(idError('SA', 'iqama', '2000000006')).toBe('id_type');
    expect(idError('EG', 'national_id', '1000000008')).toBe('id_type');
    expect(idError('EG', 'iqama', '2000000006')).toBeNull();
    expect(idError('EG', 'passport', 'A1234567')).toBeNull();
    expect(idError('EG', 'passport', 'a1')).toBe('id_number');
  });

  it('sends an existing guardian by profile only, and a new one by name and normalized mobile', () => {
    expect(guardianBody({ ...emptyGuardian(true), profileId: 'p1', existingName: 'عبدالله' })).toMatchObject({ profile_id: 'p1', name: null, phone: null });
    expect(guardianBody({ ...emptyGuardian(false), nameAr: ' نورة ', phone: '0551234567' })).toEqual({
      profile_id: null, name: { ar: 'نورة', en: null }, phone: '+966551234567', email: null,
      relationship: 'mother', is_financially_responsible: false, is_authorized_pickup: true, is_primary_contact: false,
    });
  });
});

const me = {
  person_id: 'p', display_name: { ar: 'المسجل', en: 'Registrar' }, locale: 'ar', is_operator: false,
  profile: { profile_id: 'pr', tenant_id: 't', kind: 'staff', school_name: { ar: 'مدرسة النخبة', en: null } },
  permissions: ['sis.student.read', 'sis.student.write'], features: ['sis.students'],
};
const page = (items: unknown[], counts = { enrolled: 2, withdrawn: 0, transferred_out: 0, unplaced: 1, no_financial_guardian: 0 }) =>
  json({ items, total: items.length, page: 1, page_size: 25, counts });
const reem = {
  id: 's1', student_number: '2026-0001', legal_name: { ar: 'ريم القحطاني', en: null }, nationality: 'SA', id_type: 'national_id',
  id_masked: '1•••••0008', status: 'enrolled', grade: { id: 'g5', code: 'G5', order: 5, name: { ar: 'الخامس الابتدائي', en: null } },
  section_id: 'sec', section_code: '5A', financial_guardian: { profile_id: 'f', name: { ar: 'عبدالله القحطاني', en: null } },
};

describe('students list', () => {
  beforeEach(() => {
    applyLocale('ar');
    sessions.set('staff', { accessToken: fakeJwt({ tid: 't' }), expiresAt: Date.now() + 600_000 });
  });

  it('shows the masked ID, section and financial guardian, and filters by a chip', async () => {
    const user = userEvent.setup();
    const calls = mockApi({
      'GET /api/core/auth/me': () => json(me),
      'GET /api/sis/academic/structure': () => json({ year: null, enrolled: 0, capacity: 0, unplaced: 0, stages: [] }),
      'GET /api/sis/students': (request) => (new URL(request.url).searchParams.get('filter') === 'unplaced' ? page([]) : page([reem])),
    });
    renderAt(
      '/students',
      <Route path="/" element={<StaffShell />}>
        <Route path="students" element={<StudentsPage />} />
      </Route>,
    );

    expect(await screen.findByText('ريم القحطاني')).toBeInTheDocument();
    expect(screen.getByText('1•••••0008')).toBeInTheDocument();
    expect(screen.getByText('عبدالله القحطاني')).toBeInTheDocument();
    expect(screen.getByRole('link', { name: 'إضافة طالب' })).toHaveAttribute('href', '/students/new');

    await user.click(screen.getByText('بلا شعبة 1'));
    expect(await screen.findByText('لا يوجد طلاب يطابقون البحث.')).toBeInTheDocument();
    await waitFor(() => expect(calls.some((c) => c.key === 'GET /api/sis/students' && c.headers.get('Authorization')?.startsWith('Bearer '))).toBe(true));
  });
});
