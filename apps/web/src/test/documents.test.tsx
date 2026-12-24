import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { sessions } from '../auth/session';
import { applyLocale } from '../i18n';
import { VerifyPage } from '../pages/public/VerifyPage';
import { DocumentsPage } from '../pages/staff/documents/DocumentsPage';
import { AcademicRecordCard } from '../pages/staff/results/AcademicRecordCard';
import { RolloverPage } from '../pages/staff/RolloverPage';
import { StaffShell } from '../pages/staff/StaffShell';
import { fakeJwt, json, mockApi } from './api';
import { renderAt, Route } from './render';

const t = (ar: string, en = ar) => ({ ar, en });
const me = (permissions: string[], features = ['sis.students', 'sis.documents', 'sis.results']) => ({
  person_id: 'p', display_name: t('الوكيلة'), locale: 'ar', is_operator: false,
  profile: { profile_id: 'pr', tenant_id: 't', kind: 'staff', school_name: t('مدرسة المثال') }, permissions, features,
});
const deputy = me(['sis.student.read', 'sis.documents.read', 'sis.documents.issue', 'sis.results.read', 'sis.results.approve', 'sis.academic.manage']);
const request = (id: string, kind: string) => ({
  id, student_id: 's1', student_name: t('ريم'), student_number: 'S-1', guardian: t('عبدالله'), kind, addressed_to: 'السفارة', note: kind === 'statement' ? 'مشاركتها في الأولمبياد' : null,
  status: 'open', created_at: '2026-12-24T06:12:00Z', document_id: null, decline_reason: null,
});
const row = (over: object = {}) => ({
  id: 'd1', number: 'DOC-2026-000001', kind: 'enrollment', result_kind: null, student_id: 's1', student_name: t('ريم'), student_number: 'S-1', issued_at: '2026-12-24T06:20:00Z',
  by_guardian: false, status: 'valid', revoke_reason: null, visible_to_guardian: true, addressed_to: 'السفارة', ...over,
});

beforeEach(() => {
  applyLocale('ar');
  sessions.set('staff', { accessToken: fakeJwt({ tid: 't' }), expiresAt: Date.now() + 600_000 });
});

describe('documents', () => {
  const page = (
    <Route path="/" element={<StaffShell />}>
      <Route path="documents" element={<DocumentsPage />} />
    </Route>
  );

  it('issues a requested certificate with one press, and asks for the text of a statement', async () => {
    const user = userEvent.setup();
    let open = [request('r1', 'enrollment'), request('r2', 'statement')];
    const calls = mockApi({
      'GET /api/core/auth/me': () => json(deputy),
      'GET /api/sis/document-requests': () => json(open),
      'POST /api/sis/documents': () => {
        open = open.slice(1);
        return json(row(), 201);
      },
    });
    renderAt('/documents', page);
    const table = await screen.findByTestId('document-requests');
    await user.click(within(within(table).getAllByRole('row')[1]!).getByRole('button', { name: 'إصدار' }));
    expect(await screen.findByText(/صدرت الوثيقة/)).toHaveTextContent('DOC-2026-000001');
    expect(JSON.parse(calls.find((c) => c.key === 'POST /api/sis/documents')!.body)).toMatchObject({ student_id: 's1', kind: 'enrollment', addressed_to: 'السفارة', request_id: 'r1' });

    await waitFor(() => expect(within(screen.getByTestId('document-requests')).getAllByRole('row')).toHaveLength(2));
    await user.click(within(screen.getByTestId('document-requests')).getByRole('button', { name: 'إصدار' }));
    const dialog = await screen.findByRole('dialog');
    expect(within(dialog).getByText(/مشاركتها في الأولمبياد/)).toBeInTheDocument();
    expect(within(dialog).getByRole('button', { name: 'إصدار' })).toBeDisabled();
    await user.type(within(dialog).getByRole('textbox', { name: /نص الإفادة بالعربية/ }), 'شاركت الطالبة في الأولمبياد');
    await user.click(within(dialog).getByRole('button', { name: 'إصدار' }));
    await waitFor(() => expect(calls.filter((c) => c.key === 'POST /api/sis/documents')).toHaveLength(2));
    expect(JSON.parse(calls.filter((c) => c.key === 'POST /api/sis/documents')[1]!.body)).toMatchObject({ kind: 'statement', request_id: 'r2', body: { ar: 'شاركت الطالبة في الأولمبياد', en: null } });
  });

  it('a school without the documents module has no such page in the menu', async () => {
    mockApi({ 'GET /api/core/auth/me': () => json(me(deputy.permissions, ['sis.students'])) });
    renderAt('/', <Route path="/" element={<StaffShell />} />);
    await screen.findByRole('link', { name: 'الطلاب' });
    expect(screen.queryByRole('link', { name: 'الوثائق' })).not.toBeInTheDocument();
  });
});

describe('verification page', () => {
  const page = <Route path="/verify/:code?" element={<VerifyPage />} />;
  const verified = {
    status: 'valid', kind: 'result_notice', result_kind: 'end', number: 'DOC-2026-000002', school: t('مدرسة المثال'), student: t('ريم ع. س. ا.'), grade: t('الخامس الابتدائي'),
    academic_year: '2026-2027', issued_at: '2026-12-24T06:20:00Z', has_marks: true,
  };

  it('says it is genuine without a sign-in, and answers what the visitor reads on the paper', async () => {
    sessions.clear('staff');
    const user = userEvent.setup();
    const calls = mockApi({
      'GET /api/sis/verify/ABC': () => json(verified),
      'POST /api/sis/verify/ABC/check': () => json({ total: true, average: false, id_last4: null, file: null }),
    });
    renderAt('/verify/ABC', page);
    expect(await screen.findByText('وثيقة صحيحة وسارية')).toBeInTheDocument();
    expect(screen.getByText('ريم ع. س. ا.')).toBeInTheDocument();
    await user.type(screen.getByRole('textbox', { name: 'مجموع الدرجات' }), '٧٢٢');
    await user.type(screen.getByRole('textbox', { name: 'المعدل' }), '٩٠٫٦١');
    await user.click(screen.getByRole('button', { name: 'مطابقة' }));
    expect(await screen.findByText('مجموع الدرجات: مطابق')).toBeInTheDocument();
    expect(screen.getByText('المعدل: لا يطابق ما صدر')).toBeInTheDocument();
    const sent = calls.find((c) => c.key.startsWith('POST'))!;
    expect(JSON.parse(sent.body)).toEqual({ total: 722, average: 90.61, id_last4: null, sha256: null });
    expect(sent.headers.get('Authorization')).toBeNull();
  });

  it('says so when no document has the code, and accepts a typed code', async () => {
    const user = userEvent.setup();
    mockApi({ 'GET /api/sis/verify/HKVWSYQ6DR6B4HY926T0': () => json({ code: 'document_unknown' }, 404) });
    renderAt('/verify', page);
    await user.type(await screen.findByRole('textbox', { name: 'رمز التحقق' }), 'HKVWS-YQ6DR-6B4HY-926T0');
    await user.click(screen.getByRole('button', { name: 'تحقق' }));
    expect(await screen.findByRole('alert')).toHaveTextContent('لا توجد وثيقة بهذا الرمز');
  });
});

describe('cumulative average', () => {
  const record = (over: object = {}) => ({
    record: { years: [], cumulative: { value: 88.25, complete: false, years: [{ grade_order: 10, weight: 20, average: 90, source: 'entered', school_name: 'مدرسة سابقة' }, { grade_order: 11, weight: 40, average: 87.5, source: 'published', school_name: null }] }, volunteer: { hours: 12, score: 30 }, ...over },
    volunteer_work: [{ id: 'v1', activity: 'تنظيف الشاطئ', done_on: '2026-11-01', hours: 12 }],
  });

  it('a year published here cannot be typed over', async () => {
    const user = userEvent.setup();
    const calls = mockApi({
      'GET /api/core/auth/me': () => json(deputy),
      'GET /api/sis/students/s1/academic-record': () => json(record()),
      'PUT /api/sis/students/s1/prior-years': () => json(record({ cumulative: null })),
    });
    renderAt('/x', <Route path="/" element={<StaffShell />}><Route path="x" element={<AcademicRecordCard studentId="s1" />} /></Route>);
    expect(await screen.findByTestId('cumulative')).toHaveTextContent('88.25');
    await user.click(screen.getByRole('button', { name: 'سنوات من مدرسة سابقة' }));
    const dialog = await screen.findByRole('dialog');
    expect(within(dialog).queryByRole('textbox', { name: /الثاني الثانوي/ })).not.toBeInTheDocument();
    const first = within(dialog).getByRole('textbox', { name: /الأول الثانوي/ });
    await user.clear(first);
    await user.type(first, '91.5');
    await user.click(within(dialog).getByRole('button', { name: 'حفظ' }));
    await waitFor(() => expect(screen.getByTestId('cumulative')).toHaveTextContent('—'));
    expect(JSON.parse(calls.find((c) => c.key.startsWith('PUT'))!.body)).toEqual({
      years: [{ grade_order: 10, average: 91.5, excluded: false, school_name: 'مدرسة سابقة' }, { grade_order: 12, average: null, excluded: false, school_name: null }],
    });
  });
});

describe('moving to a new year from the results', () => {
  it('waits for the school where a result does not decide, then allows the approval', async () => {
    const user = userEvent.setup();
    const grade = { id: 'g12', code: 'G12', order: 12, name: t('الثالث الثانوي') };
    const counts = { promoted: 0, repeated: 0, graduated: 70, leaving: 0, undecided: 1 };
    const preview = (c: typeof counts) => ({
      from_year: { id: 'y1', code: '2026-2027' }, to_year: { id: 'y2', code: '2027-2028' }, blockers: [], approvable_from: '2026-10-01', counts: c, placed: 0, unplaced: 0,
      grades: [{ grade, next_grade: null, students: 71, ...c, from_results: true }], next_year: [],
    });
    const student = { id: 's9', student_number: 'S-9', legal_name: t('فهد'), grade, section_code: '12A', action: 'undecided', reason: 'carry', failed_subjects: 2, decided: false, next_grade: null, next_section_code: null };
    const calls = mockApi({
      'GET /api/core/auth/me': () => json(deputy),
      'GET /api/sis/academic/years': () => json([{ id: 'y1', code: '2026-2027', status: 'open', starts_on: '2026-08-23', ends_on: '2027-06-20', terms: [] }, { id: 'y2', code: '2027-2028', status: 'planned', starts_on: '2027-08-22', ends_on: '2028-06-20', terms: [] }]),
      'GET /api/sis/rollovers/y2': () => json(preview(counts)),
      'GET /api/sis/rollovers/y2/students': () => json([student]),
      'PUT /api/sis/rollovers/y2/students': () => json(preview({ ...counts, repeated: 1, undecided: 0 })),
    });
    renderAt('/r', <Route path="/" element={<StaffShell />}><Route path="r" element={<RolloverPage />} /></Route>);
    const approve = await screen.findByRole('button', { name: 'اعتماد الانتقال' });
    expect(approve).toBeDisabled();
    expect(screen.getByText('طلاب ينتظرون قرارك: 1')).toBeInTheDocument();
    const table = await screen.findByTestId('undecided');
    expect(within(table).getByText('بقيت عليه مواد: 2، ولا يتخرج قبل اجتيازها')).toBeInTheDocument();
    await user.click(within(table).getByRole('radio', { name: 'يعيد' }));
    await waitFor(() => expect(approve).toBeEnabled());
    expect(JSON.parse(calls.find((c) => c.key.startsWith('PUT'))!.body)).toEqual({ items: [{ student_id: 's9', action: 'repeat' }] });
  });
});
