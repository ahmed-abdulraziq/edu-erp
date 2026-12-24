import { File as NodeFile } from 'node:buffer';
import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { vi } from 'vitest';
import { sessions } from '../auth/session';
import { applyLocale } from '../i18n';
import { ImportReviewPage, ImportStartPage } from '../pages/staff/ImportPage';
import { LeavePage } from '../pages/staff/LeavePage';
import { RolloverPage } from '../pages/staff/RolloverPage';
import { StaffShell } from '../pages/staff/StaffShell';
import { StudentProfilePage } from '../pages/staff/StudentProfilePage';
import { fakeJwt, json, mockApi } from './api';
import { renderAt, Route } from './render';

const me = {
  person_id: 'p', display_name: { ar: 'المسجل', en: 'Registrar' }, locale: 'ar', is_operator: false,
  profile: { profile_id: 'pr', tenant_id: 't', kind: 'staff', school_name: { ar: 'مدرسة النخبة', en: null } },
  permissions: ['sis.student.read', 'sis.student.write', 'sis.academic.manage'], features: ['sis.students'],
};
const t = (ar: string, en = ar) => ({ ar, en });
const issue = (row: number, severity: string, message: string) => ({ row, student: 'ريم', severity, field: 'id_number', code: 'x', message: t(message), fix: t('صحّح الرقم') });
const batch = (over: object) => ({
  id: 'i1', file_name: 'students.xlsx', status: 'checked', year_code: '2025-2026', created_at: '2026-12-23T07:05:00Z', completed_at: null,
  total: 3, ready: 1, warnings: 1, errors: 1, skipped: 0, columns: ['الاسم', 'الهوية', 'ملاحظات'],
  mapping: [{ field: 'name_ar', label: t('اسم الطالب'), required: true, column: 0 }, { field: 'id_number', label: t('رقم الهوية'), required: true, column: 1 }],
  missing_fields: [], missing_sections: [], error_issues: 1, warning_issues: 1, issues: [issue(3, 'error', 'الرقم لا يبدأ بـ 1'), issue(2, 'warning', 'الاسم بالإنجليزية فارغ')], ...over,
});
const shell = { 'GET /api/core/auth/me': () => json(me) };

// Request من Node لا يقبل FormData وFile من jsdom: يُستعمل ما في Node نفسه، كما يكون الاثنان واحدًا في المتصفح
beforeAll(async () => {
  const form = await new Response(new URLSearchParams('a=1')).formData();
  vi.stubGlobal('FormData', form.constructor);
});

beforeEach(() => {
  applyLocale('ar');
  sessions.set('staff', { accessToken: fakeJwt({ tid: 't' }), expiresAt: Date.now() + 600_000 });
});

describe('Excel import', () => {
  const pages = (
    <Route path="/" element={<StaffShell />}>
      <Route path="students/import" element={<ImportStartPage />} />
      <Route path="students/import/:importId" element={<ImportReviewPage />} />
    </Route>
  );

  it('uploads the file, and a file with an error cannot be imported', async () => {
    const user = userEvent.setup();
    const calls = mockApi({
      ...shell,
      'GET /api/sis/imports/students': () => json([]),
      'POST /api/sis/imports/students': () => json(batch({}), 201),
      'GET /api/sis/imports/students/i1': () => json(batch({})),
    });
    renderAt('/students/import', pages);
    await user.upload(await screen.findByLabelText('اختيار ملف', { selector: 'input' }), new NodeFile(['x'], 'students.xlsx', { type: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet' }) as File);

    expect(await screen.findByText('الرقم لا يبدأ بـ 1')).toBeInTheDocument();
    expect(within(screen.getByRole('group', { name: 'بخطأ' })).getByText('1')).toBeInTheDocument();
    expect(screen.getByRole('button', { name: 'استيراد الطلاب (2)' })).toBeDisabled();
    expect(screen.getByRole('button', { name: 'تنزيل ملف الأخطاء (2)' })).toBeEnabled();
    expect(screen.getByText('لن يُستورد: ملاحظات')).toBeInTheDocument();
    const upload = calls.find((c) => c.key === 'POST /api/sis/imports/students')!;
    expect(upload.headers.get('Content-Type')).toMatch(/^multipart\/form-data/);
    expect(upload.body).toContain('filename="students.xlsx"');
  });

  it('refuses a file over the limit before sending it', async () => {
    const user = userEvent.setup();
    const calls = mockApi({ ...shell, 'GET /api/sis/imports/students': () => json([]) });
    renderAt('/students/import', pages);
    const big = new File(['x'], 'big.xlsx');
    Object.defineProperty(big, 'size', { value: 6 * 1024 * 1024 });
    await user.upload(await screen.findByLabelText('اختيار ملف', { selector: 'input' }), big);
    expect(await screen.findByText('الملف أكبر من 5 ميجابايت.')).toBeInTheDocument();
    expect(calls.some((c) => c.key.startsWith('POST'))).toBe(false);
  });

  it('asks for a column it did not find, then imports the clean file', async () => {
    const user = userEvent.setup();
    const missing = batch({ missing_fields: ['id_number'], issues: [], errors: 0, warnings: 0, ready: 3, mapping: [{ field: 'name_ar', label: t('اسم الطالب'), required: true, column: 0 }, { field: 'id_number', label: t('رقم الهوية'), required: true, column: null }] });
    const clean = batch({ issues: [], errors: 0, warnings: 0, ready: 3, error_issues: 0, warning_issues: 0 });
    const calls = mockApi({
      ...shell,
      'GET /api/sis/imports/students/i1': () => json(missing),
      'PUT /api/sis/imports/students/i1/mapping': () => json(clean),
      'POST /api/sis/imports/students/i1/commit': () => json({ ...clean, status: 'completed' }),
    });
    renderAt('/students/import/i1', pages);
    const save = await screen.findByRole('button', { name: 'حفظ وإعادة التحقق' });
    expect(save).toBeDisabled();
    expect(screen.queryByRole('button', { name: /استيراد الطلاب/ })).not.toBeInTheDocument();
    await user.click(screen.getByRole('combobox', { name: /رقم الهوية/ }));
    await user.click((await screen.findAllByText('الهوية', { selector: '[role=option] *' })).at(-1)!); // قائمة الحقل الثاني
    await user.click(save);
    await user.click(await screen.findByRole('button', { name: 'استيراد الطلاب (3)' }));
    expect(await screen.findByText('استُورد الطلاب: 3')).toBeInTheDocument();
    expect(JSON.parse(calls.find((c) => c.key.startsWith('PUT'))!.body)).toEqual({ mapping: [{ field: 'name_ar', column: 0 }, { field: 'id_number', column: 1 }] });
  });
});

describe('sections of the file', () => {
  it('lists what the school does not have, and creates it with one press', async () => {
    const user = userEvent.setup();
    const section = (code: string, students: number, gender: string) => ({ code, grade_id: 'g5', grade: t('الخامس الابتدائي'), students, gender });
    const calls = mockApi({
      ...shell,
      'GET /api/sis/imports/students/i1': () => json(batch({ missing_sections: [section('G5-أ', 34, 'girls'), section('5Z', 1, 'mixed')] })),
      'POST /api/sis/imports/students/i1/sections': () => json(batch({ issues: [], errors: 0, warnings: 0, ready: 3, error_issues: 0, warning_issues: 0 })),
    });
    renderAt('/students/import/i1', <Route path="/" element={<StaffShell />}><Route path="students/import/:importId" element={<ImportReviewPage />} /></Route>);
    expect(await screen.findByText(/5Z.*1.*مختلطة/)).toBeInTheDocument();
    expect(screen.getByLabelText('سعة كل شعبة')).toHaveValue('34'); // لا أقل من أكبر شعبة في الملف
    await user.click(screen.getByRole('button', { name: 'إنشاء الشعب (2)' }));
    expect(await screen.findByRole('button', { name: 'استيراد الطلاب (3)' })).toBeEnabled();
    expect(screen.queryByRole('button', { name: /إنشاء الشعب/ })).not.toBeInTheDocument();
    expect(JSON.parse(calls.find((c) => c.key.endsWith('/sections'))!.body)).toEqual({ capacity: 34 });
  });
});

describe('leaving the school', () => {
  it('needs a reason to withdraw, and applies the school fee policy when the registrar does not see fees', async () => {
    const user = userEvent.setup();
    const profile = {
      id: 's1', student_number: '2025-0001', legal_name: t('ريم القحطاني'), birth_date: '2016-03-14', gender: 'female', nationality: 'SA', id_type: 'national_id', id_number: '1000000008',
      address: null, status: 'enrolled', version: 2, guardians: [], siblings: [],
      enrollment: { id: 'e', year_code: '2025-2026', enrolled_on: '2025-08-24', ended_on: null, grade: { id: 'g5', code: 'G5', order: 5, name: t('الخامس') }, section_id: 'a', section_code: '5A', campus_unit_id: null },
      history: [{ from_status: null, to_status: 'enrolled', effective_date: '2025-08-24', reason_code: 'imported', note: null, recorded_at: '2026-01-01T00:00:00Z' }],
    };
    let left = false;
    const calls = mockApi({
      ...shell,
      'GET /api/sis/students/s1': () => json(left ? gone : profile),
      'POST /api/sis/students/s1/withdrawal': () => json(gone),
    });
    const gone = {
          ...profile, status: 'withdrawn', enrollment: { ...profile.enrollment, ended_on: '2026-01-15' },
          history: [{ from_status: 'enrolled', to_status: 'withdrawn', effective_date: '2026-01-15', reason_code: 'relocation', note: 'إلى جدة', recorded_at: '2026-01-15T00:00:00Z' }, ...profile.history],
    };
    const view = renderAt('/students/s1', <Route path="/" element={<StaffShell />}><Route path="students/:studentId" element={<StudentProfilePage />} /><Route path="students/:studentId/leave" element={<LeavePage />} /></Route>);
    await user.click(await screen.findByRole('link', { name: 'تسجيل انسحاب' }));
    const confirm = await screen.findByRole('button', { name: 'تأكيد الانسحاب' });
    expect(confirm).toBeDisabled();
    expect(screen.getByText(/تُطبَّق سياسة الرسوم في المدرسة آليًا/)).toBeInTheDocument(); // المسجّل لا يرى الرسوم ولا يختار سياستها
    await user.click(screen.getByRole('combobox', { name: 'السبب' }));
    await user.click(await screen.findByText('انتقال السكن', { selector: '[role=option] *' }));
    await user.click(confirm);

    expect(await screen.findByText('سُجّل الخروج.')).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'تأكيد الانسحاب' })).not.toBeInTheDocument();
    expect(JSON.parse(calls.find((c) => c.key.startsWith('POST'))!.body)).toMatchObject({ reason_code: 'relocation', fee_policy: null, note: null });
    expect(calls.some((c) => c.key.includes('leaving-fees'))).toBe(false);

    view.unmount();
    left = true;
    renderAt('/students/s1', <Route path="/" element={<StaffShell />}><Route path="students/:studentId" element={<StudentProfilePage />} /></Route>);
    expect(await screen.findByText('منسحب')).toBeInTheDocument();
    expect(screen.queryByRole('link', { name: 'تسجيل انسحاب' })).not.toBeInTheDocument();
    await user.click(screen.getByRole('tab', { name: 'السجل' }));
    expect(await screen.findByText('انسحب من المدرسة')).toBeInTheDocument();
    expect(screen.getByText('إلى جدة')).toBeInTheDocument();
    expect(screen.getByText('سُجّل بالاستيراد من Excel')).toBeInTheDocument();
  });
});

describe('yearly re-enrollment', () => {
  const year = (id: string, code: string, status: string) => ({ id, code, starts_on: `${code.slice(0, 4)}-08-23`, ends_on: `${code.slice(5)}-06-10`, status, terms: [] });
  const g5 = { id: 'g5', code: 'G5', order: 5, name: t('الخامس') };
  const g6 = { id: 'g6', code: 'G6', order: 6, name: t('السادس') };
  const preview = (counts: object, over = {}) => ({
    from_year: year('y1', '2025-2026', 'open'), to_year: year('y2', '2026-2027', 'planned'), blockers: [], approvable_from: '2026-03-12', counts, placed: 1, unplaced: 1,
    grades: [{ grade: g5, next_grade: g6, students: 2, promoted: 2, repeated: 0, graduated: 0, leaving: 0 }],
    next_year: [{ grade: g6, incoming: 2, unplaced: 1, sections: [{ id: 'a', code: '6A', gender: 'girls', capacity: 1, students: 1 }] }], ...over,
  });
  const page = <Route path="/" element={<StaffShell />}><Route path="academic/rollover" element={<RolloverPage />} /></Route>;

  it('approves exactly the counts that were reviewed', async () => {
    const user = userEvent.setup();
    const before = { promoted: 2, repeated: 0, graduated: 0, leaving: 0 };
    const after = { promoted: 1, repeated: 1, graduated: 0, leaving: 0 };
    let action = 'promote';
    const calls = mockApi({
      ...shell,
      'GET /api/sis/academic/years': () => json([year('y2', '2026-2027', 'planned'), year('y1', '2025-2026', 'open')]),
      'GET /api/sis/rollovers/y2': () => json(preview(before)),
      'GET /api/sis/rollovers/y2/students': () => json([{ id: 's1', student_number: '2025-0001', legal_name: t('ريم'), section_code: '5A', action, next_grade: g6, next_section_code: '6A' }]),
      'PUT /api/sis/rollovers/y2/students': () => {
        action = 'repeat';
        return json(preview(after));
      },
      'POST /api/sis/rollovers/y2/approve': () => json({ counts: after, placed: 1, unplaced: 1, approved_at: '2026-12-23T00:00:00Z' }),
    });
    renderAt('/academic/rollover', page);
    await user.click(await screen.findByRole('button', { name: 'مراجعة الطلاب · الخامس' }));
    await user.click(await screen.findByRole('radio', { name: 'يعيد' }));
    await waitFor(() => expect(within(screen.getByRole('group', { name: 'يعيدون الصف', hidden: true })).getByText('1')).toBeInTheDocument());
    await user.keyboard('{Escape}');
    await user.click(await screen.findByRole('button', { name: 'اعتماد الانتقال' }));
    await user.click(within(await screen.findByRole('dialog')).getByRole('button', { name: 'اعتماد الانتقال' }));
    expect(await screen.findByText(/انتقلت المدرسة إلى العام/)).toBeInTheDocument();
    expect(JSON.parse(calls.find((c) => c.key === 'POST /api/sis/rollovers/y2/approve')!.body)).toEqual({ counts: after });
  });

  it('cannot be approved in the middle of the year, and creates the new year with the same sections', async () => {
    const user = userEvent.setup();
    let created = false;
    const calls = mockApi({
      ...shell,
      'GET /api/sis/academic/years': () => json([year('y1', '2025-2026', 'open'), ...(created ? [year('y2', '2026-2027', 'planned')] : [])]),
      'POST /api/sis/academic/years': () => {
        created = true;
        return json(year('y2', '2026-2027', 'planned'), 201);
      },
      'POST /api/sis/academic/years/y2/copy-sections': () => json({ copied: 4 }),
      'GET /api/sis/rollovers/y2': () => json(preview({ promoted: 2, repeated: 0, graduated: 0, leaving: 0 }, { blockers: ['year_not_ending'] })),
    });
    renderAt('/academic/rollover', page);
    expect(await screen.findByDisplayValue('2026-2027')).toBeInTheDocument();
    await user.click(screen.getByRole('button', { name: 'إنشاء العام' }));
    expect(await screen.findByRole('button', { name: 'اعتماد الانتقال' })).toBeDisabled();
    expect(calls.some((c) => c.key.endsWith('/copy-sections'))).toBe(true);
    expect(calls.some((c) => c.key.endsWith('/status'))).toBe(false); // يبقى مخططًا
  });
});
