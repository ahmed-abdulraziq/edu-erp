import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import type { ReactElement } from 'react';
import { sessions } from '../auth/session';
import { applyLocale } from '../i18n';
import { GradeSheetPage } from '../pages/staff/results/GradeSheetPage';
import { ResultsPage } from '../pages/staff/results/ResultsPage';
import { SectionResultsPage } from '../pages/staff/results/SectionResultsPage';
import { parseMark } from '../pages/staff/results/shared';
import { TemplatePage } from '../pages/staff/results/TemplatePage';
import { StaffShell } from '../pages/staff/StaffShell';
import { fakeJwt, json, mockApi } from './api';
import { renderAt, Route } from './render';

const t = (ar: string, en: string | null = null) => ({ ar, en });
const me = (permissions: string[], features = ['sis.results']) => ({
  'GET /api/core/auth/me': () =>
    json({
      person_id: 'p', display_name: t('أمل الغامدي'), locale: 'ar', is_operator: false,
      profile: { profile_id: 'pr', tenant_id: 't', kind: 'staff', school_name: t('مدرسة النخبة') }, permissions, features,
    }),
});
const teacher = me(['sis.results.write']);
const deputy = me(['sis.results.read', 'sis.results.approve']);
const principal = me(['sis.results.read', 'sis.results.approve', 'sis.results.publish', 'sis.results.manage']);

const term = { id: 't1', code: 'T1', starts_on: '2026-08-23', ends_on: '2027-01-10' };
const state = (status: string) => ({ status, entered: 0, expected: 6, at: null });
const subject = (id: string, name: string, mid: string, end = 'none', mine = false) => ({ plan_id: id, subject_id: `s-${id}`, subject: t(name), model: 'final', teacher: t('أمل'), mine, mid: state(mid), end: state(end) });
const section = (code: string, subjects: object[], over: object = {}) => ({
  section_id: `sec-${code}`, code, gender: 'girls', grade_id: 'g5', grade: t('الخامس', 'Grade 5'), students: 3, conduct_missing: 0, missing_periods: 0, subjects, releases: [], retakes: 0, retakes_approved: 0, carries: 0, carries_approved: 0, ...over,
});
const overview = (sections: object[]) => ({ 'GET /api/sis/assessment/overview': () => json({ term, terms: [term], is_last_term: false, sections }) });

const items = [
  { item_id: 'i1', part: 'mid', component: 'tasks', name: t('مهام 1', 'Tasks 1'), max: 20 },
  { item_id: 'i2', part: 'mid', component: 'tests', name: t('قصير 1', 'Test 1'), max: 20 },
];
const student = (id: string, name: string, cells: object[] = []) => ({ student_id: id, name: t(name), student_number: id, cells, total: null, letter: null, below_final_min: false });
const cell = (item: string, score: number | null, absence: string | null = null) => ({ item_id: item, score, absence, level: null, note: null, locked: false });
const sheet = (over: object = {}) => ({
  section_id: 'sec', section_code: '5B', gender: 'girls', grade: t('الخامس'), term, plan_id: 'math', subject_id: 's', subject: t('الرياضيات', 'Mathematics'), model: 'final', part: 'mid', status: 'none', version: 0,
  saved_at: null, submitted_at: null, submitted_by: null, return_note: null, returned_by: null, approved_at: null, approved_by: null, published: false, can_edit: true, can_review: false, pass_mark: 50, final_min: 8,
  items, students: [student('a', 'جنى العنزي'), student('b', 'رهف المالكي')], distribution: null, ...over,
});
const sheetUrl = '/api/sis/assessment/sheets/sec/math/mid';

const at = (url: string, path: string, element: ReactElement) => renderAt(url, <Route path="/" element={<StaffShell />}><Route path={path} element={element} /></Route>);
const openSheet = () => at('/results/sheets/sec/math/mid', 'results/sheets/:sectionId/:planId/:part', <GradeSheetPage />);
const box = (item: string, name: string) => screen.getByRole('textbox', { name: `${item} · ${name}` });

beforeEach(() => {
  sessions.set('staff', { accessToken: fakeJwt({ tid: 't' }), refreshToken: 'r', expiresAt: Date.now() + 3_600_000 });
  applyLocale('ar');
});

it('reads marks in both digit sets, absences by letter, and refuses what does not fit', () => {
  expect(parseMark('16.5', 20)).toEqual({ score: 16.5, absence: null });
  expect(parseMark('١٦٫٥', 20)).toEqual({ score: 16.5, absence: null });
  expect(parseMark('غ', 20)).toEqual({ score: null, absence: 'absent' });
  expect(parseMark('E', 20)).toEqual({ score: null, absence: 'excused' });
  expect(parseMark(' ', 20)).toBeNull();
  for (const bad of ['21', '-1', '1.005', 'x', '1.2.3']) expect(parseMark(bad, 20)).toBeUndefined();
});

it('saves the sheet by itself, holds back a wrong mark, and submits when complete', async () => {
  let version = 0;
  const calls = mockApi({
    ...teacher,
    [`GET ${sheetUrl}`]: () => json(sheet()),
    [`PUT ${sheetUrl}`]: () => json(sheet({ version: ++version, status: 'open', saved_at: '2026-12-24T10:42:00Z' })),
    [`POST ${sheetUrl}/submit`]: () => json(sheet({ version, status: 'submitted', can_edit: false })),
  });
  const user = userEvent.setup();
  openSheet();
  await screen.findByRole('heading', { name: /الرياضيات · الخامس/ });
  expect(screen.getByRole('button', { name: 'رفع للاعتماد' })).toBeDisabled();

  await user.type(box('مهام 1', 'جنى العنزي'), '18{Enter}');
  expect(box('مهام 1', 'رهف المالكي')).toHaveFocus();
  await user.keyboard('25');
  expect(screen.getByTestId('sheet-state')).toHaveTextContent('صحح الخانات الحمراء');
  await user.clear(box('مهام 1', 'رهف المالكي'));
  await user.type(box('مهام 1', 'رهف المالكي'), 'غ');
  await waitFor(() => expect(screen.getByTestId('sheet-state')).toHaveTextContent('حُفظ تلقائيًا'), { timeout: 3000 });
  const saved = calls.filter((c) => c.key === `PUT ${sheetUrl}`);
  expect(saved).toHaveLength(1); // الدرجة الخاطئة لم تُرسل
  expect(JSON.parse(saved[0]!.body)).toEqual({
    version: 0,
    marks: [
      { student_id: 'a', item_id: 'i1', score: 18, absence: null, level: null, note: null },
      { student_id: 'b', item_id: 'i1', score: null, absence: 'absent', level: null, note: null },
    ],
  });

  await user.click(screen.getByRole('button', { name: /^قصير 1/ })); // على الجوال خانة في كل مرة
  await user.type(box('قصير 1', 'جنى العنزي'), '١٦٫٥{Enter}19');
  await user.click(screen.getByRole('button', { name: 'رفع للاعتماد' })); // قبل الحفظ التلقائي: يُحفظ ثم يُرفع
  await screen.findByText(/رُفع للاعتماد/);
  expect(JSON.parse(calls.find((c) => c.key === `POST ${sheetUrl}/submit`)!.body)).toEqual({ version });
  expect(screen.queryByRole('textbox')).not.toBeInTheDocument();
});

it('warns the teacher of inflated marks before submitting, without blocking it', async () => {
  const full = [student('a', 'جنى العنزي', [cell('i1', 20), cell('i2', 20)]), student('b', 'رهف المالكي', [cell('i1', 19), cell('i2', 20)])];
  mockApi({ ...teacher, [`GET ${sheetUrl}`]: () => json(sheet({ version: 1, status: 'open', students: full, distribution: { average: 98.8, letters: [], below_pass: 0, absent: 0, top_heavy: true } })) });
  openSheet();
  expect(await screen.findByText(/من 95 فأعلى/)).toBeInTheDocument();
  expect(screen.getByRole('button', { name: 'رفع للاعتماد' })).toBeEnabled();
});

it('shows the note of a returned sheet and offers the latest version after a conflict', async () => {
  mockApi({
    ...teacher,
    [`GET ${sheetUrl}`]: () => json(sheet({ version: 2, status: 'returned', return_note: 'راجعي درجة رهف', returned_by: t('نورة') })),
    [`PUT ${sheetUrl}`]: () => json({ code: 'sheet_changed' }, 409),
  });
  const user = userEvent.setup();
  openSheet();
  expect(await screen.findByText('أعادها نورة: راجعي درجة رهف')).toBeInTheDocument();
  await user.type(box('مهام 1', 'جنى العنزي'), '7');
  await user.click(await screen.findByRole('button', { name: 'فتح النسخة الأحدث' }, { timeout: 3000 }));
  await waitFor(() => expect(box('مهام 1', 'جنى العنزي')).toHaveValue(''));
});

it('lets the deputy review a submitted sheet without editing it', async () => {
  const submitted = sheet({
    status: 'submitted', version: 3, can_edit: false, can_review: true, submitted_by: t('أمل الغامدي'), submitted_at: '2026-12-24T10:45:00Z',
    students: [student('a', 'جنى العنزي', [cell('i1', 18), cell('i2', 17)]), student('b', 'رهف المالكي', [cell('i1', 5), cell('i2', null, 'absent')])],
    distribution: { average: 50, letters: [{ letter: 'A', count: 0 }, { letter: 'B', count: 1 }, { letter: 'F', count: 1 }], below_pass: 1, absent: 1, top_heavy: false },
  });
  const calls = mockApi({
    ...deputy,
    ...overview([section('5A', [subject('math', 'الرياضيات', 'submitted'), subject('ar', 'لغتي', 'open')])]),
    'GET /api/sis/assessment/sheets/sec-5A/math/mid': () => json(submitted),
    [`POST ${sheetUrl}/approve`]: () => json(sheet({ ...submitted, status: 'approved' })),
  });
  const user = userEvent.setup();
  at('/results', 'results', <ResultsPage />);
  await user.click(await screen.findByRole('button', { name: '5A · الرياضيات: مرفوع' }));
  const panel = await screen.findByRole('region', { name: /الرياضيات/ });
  expect(within(panel).getByTestId('distribution')).toHaveTextContent('أ0ب1ر1');
  expect(within(panel).getByRole('button', { name: 'إعادة بملاحظة' })).toBeDisabled(); // بلا ملاحظة
  await user.click(within(panel).getByRole('button', { name: 'اعتماد' }));
  expect(await screen.findByText('اعتُمد كشف الرياضيات.')).toBeInTheDocument();
  expect(JSON.parse(calls.find((c) => c.key.endsWith('/approve'))!.body)).toEqual({ version: 3 });
});

it('publishes every ready section of a grade and names the ones that were refused', async () => {
  const done = [subject('math', 'الرياضيات', 'approved')];
  const url = (code: string) => `POST /api/sis/assessment/sections/sec-${code}/terms/t1/publish`;
  const calls = mockApi({
    ...principal,
    ...overview([section('5A', done), section('5B', done), section('5C', [subject('math', 'الرياضيات', 'submitted')])]),
    [url('5A')]: () => json({}),
    [url('5B')]: () => json({ code: 'marks_missing' }, 409),
  });
  const user = userEvent.setup();
  at('/results', 'results', <ResultsPage />);
  await user.click(await screen.findByRole('button', { name: 'نشر الجاهز (2)' }));
  await user.click(within(await screen.findByRole('dialog')).getByRole('button', { name: 'نشر النتيجة' }));
  expect(await screen.findByText(/نُشرت 1 شعبة. تحتاج 1 نظرك/)).toHaveTextContent('5B');
  expect(calls.filter((c) => c.key.endsWith('/publish')).map((c) => c.key)).toEqual([url('5A'), url('5B')]);
});

it('shows what blocks publishing, and keeps the button from the deputy', async () => {
  const results = (over: object) => ({
    'GET /api/sis/assessment/sections/sec/terms/t1/results': () =>
      json({ section_id: 'sec', section_code: '5B', grade: t('الخامس'), term, kind: 'end', published_at: null, blockers: [], warnings: [], gaps: [], students: [], ...over }),
  });
  mockApi({ ...principal, ...results({ blockers: ['marks_missing'], gaps: [{ student_id: 'a', student: t('جنى العنزي'), subject: t('لغتي') }] }) });
  const page = at('/results/sections/sec/t1/end', 'results/sections/:sectionId/:termId/:kind', <SectionResultsPage />);
  expect(await screen.findByText('درجات ناقصة: جنى العنزي (لغتي)')).toBeInTheDocument();
  expect(screen.getByRole('button', { name: 'نشر النتيجة' })).toBeDisabled();
  page.unmount();

  mockApi({ ...deputy, ...results({}) });
  at('/results/sections/sec/t1/end', 'results/sections/:sectionId/:termId/:kind', <SectionResultsPage />);
  expect(await screen.findByText('النشر لمدير المدرسة.')).toBeInTheDocument();
  expect(screen.queryByRole('button', { name: 'نشر النتيجة' })).not.toBeInTheDocument();
});

it('keeps a subject at 100 and its distribution locked once entry started', async () => {
  const item = (part: string, component: string, max: number) => ({ part, component, name: t(component), max });
  const plan = (id: string, name: string, locked: boolean) => ({
    subject_id: id, name: t(name), model: 'final', tasks_max: 40, tests_max: 20, final_max: 40, weekly_periods: null, in_average: true, is_extended: false, locked,
    items: [item('mid', 'tasks', 40), item('mid', 'tests', 20), item('end', 'tests', 20), item('end', 'final', 40)],
  });
  const template = {
    grade_id: 'g5', grade: t('الخامس'), term, rules_locked: false, published: false, subjects: [plan('m', 'الرياضيات', true), plan('l', 'لغتي', false)],
    rules: { basis: 'year', scale: 'basic', has_average: true, pass_mark: 50, final_min_percent: 20, attendance_periods: 5, conduct_periods: 5 },
  };
  const calls = mockApi({
    ...principal,
    'GET /api/sis/academic/subjects': () => json([]),
    'GET /api/sis/assessment/template': () => json({ term, terms: [term], grades: [{ grade_id: 'g5', name: t('الخامس'), order: 5, subjects: 2, missing_periods: 2, locked: true }] }),
    'GET /api/sis/assessment/template/t1/g5': () => json(template),
    'PUT /api/sis/assessment/template/t1/g5': () => json(template),
  });
  const user = userEvent.setup();
  at('/results/template', 'results/template', <TemplatePage />);
  expect(await screen.findByRole('textbox', { name: 'المهام · الرياضيات' })).toBeDisabled();
  expect(screen.getByText(/بقي عدد الحصص في 2 مادة/)).toBeInTheDocument();
  const save = screen.getByRole('button', { name: 'حفظ القالب' });
  const tasks = screen.getByRole('textbox', { name: 'المهام · لغتي' });
  await user.clear(tasks);
  await user.type(tasks, '30');
  expect(screen.getByText(/مجموع الدرجات يجب أن يكون 100/)).toBeInTheDocument();
  expect(save).toBeDisabled();
  const tests = screen.getByRole('textbox', { name: 'التقويمات · لغتي' });
  await user.clear(tests);
  await user.type(tests, '30');
  await user.type(screen.getByRole('textbox', { name: 'حصص الأسبوع · الرياضيات' }), '6');
  await user.click(save);
  await screen.findByText('حُفظ');
  const body = JSON.parse(calls.find((c) => c.key.startsWith('PUT'))!.body);
  expect(body.subjects.map((s: { weekly_periods: number; tasks_max: number }) => [s.weekly_periods, s.tasks_max])).toEqual([[6, 40], [null, 30]]);
});

it('has no results menu for a school on the basic plan', async () => {
  mockApi({ ...me(['sis.results.read', 'sis.results.manage'], ['sis.students']) });
  at('/x', 'x', <p>صفحة</p>);
  await screen.findByText('صفحة');
  expect(screen.queryByRole('link', { name: 'النتائج' })).not.toBeInTheDocument();
  expect(screen.queryByRole('link', { name: 'قالب التقييم' })).not.toBeInTheDocument();
});
