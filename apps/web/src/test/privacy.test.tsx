import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { sessions } from '../auth/session';
import { applyLocale } from '../i18n';
import { schoolToday } from '../pages/staff/attendance';
import { DataRequestPage } from '../pages/staff/privacy/DataRequestPage';
import { DataRequestsPage } from '../pages/staff/privacy/DataRequestsPage';
import { StudentDataPage } from '../pages/student/StudentDataPage';
import { fakeJwt, json, mockApi } from './api';
import { renderAt, Route } from './render';

const t = (ar: string, en = ar) => ({ ar, en });
const day = (from: number) => new Date(Date.parse(schoolToday()) + from * 86_400_000).toISOString().slice(0, 10);
const request = (over: object = {}) => ({
  id: 'r1', number: 'DR-2026-000041', kind: 'erasure', student_id: 's1', student_name: t('ليان خالد المطيري'), student_number: 'S-1042', requester_profile_id: 'g1', requester: t('خالد المطيري'), requester_kind: 'guardian',
  source: 'app', field: null, proposed: null, proposed_en: null, note: null, status: 'open', received_on: day(-13), due_on: day(2), extended: false, extension_reason: null, refusal: null, answer: null, handled_at: null,
  file_until: null, created_at: '2026-12-18T08:00:00Z', ...over,
});
const erasure = (over: object = {}) => ({
  items: [
    { code: 'health', count: 1, action: 'delete', until: null },
    { code: 'academic', count: 9, action: 'choice', until: null },
    { code: 'invoices', count: 6, action: 'keep', until: '2032-03-01' },
  ],
  guardian_too: true, student_left: true, left_on: '2026-06-14', blocks: [], outstanding: 0, credit: 0, ...over,
});
const detail = (over: object = {}) => ({
  request: request(), identity_check: null, student_status: 'withdrawn', current_value: null, current_value_en: null, automatic: false, erasure: null, can_extend: true, has_file: false, ...over,
});
const page = <Route path="/data-requests/:requestId" element={<DataRequestPage />} />;

describe('data requests', () => {
  beforeEach(() => {
    applyLocale('ar');
    sessions.set('staff', { accessToken: fakeJwt({ tid: 't' }), expiresAt: Date.now() + 600_000 });
  });

  it('lists what is open with the days left, and marks what is late', async () => {
    mockApi({
      'GET /api/sis/data-requests': () =>
        json({
          open: 2, nearest_due: day(-1), done_this_year: 37, average_days: 3.2, late: 1,
          items: [request({ id: 'late', due_on: day(-1) }), request({ id: 'r2', number: 'DR-2026-000042', kind: 'correction', field: 'birth_date', source: 'school', due_on: day(11) })],
        }),
    });
    renderAt('/data-requests', <Route path="/data-requests" element={<DataRequestsPage />} />);
    const [, late, next] = await screen.findAllByRole('row');
    expect(within(late!).getByText(/^فات/)).toBeInTheDocument();
    expect(within(next!).getByText('تصحيح: تاريخ الميلاد')).toBeInTheDocument();
    expect(within(next!).getByText(/11 يومًا/)).toBeInTheDocument();
    expect(within(next!).getByText(/سجّلته المدرسة/)).toBeInTheDocument();
    expect(screen.getByTestId('data-late')).toHaveTextContent('1');
  });

  it('deletes only after the number is typed, and keeps the academic record unless told otherwise', async () => {
    const sent: unknown[] = [];
    mockApi({
      'GET /api/sis/data-requests/r1': () => json(detail(sent.length ? { request: request({ status: 'done', handled_at: '2026-12-31T08:00:00Z' }) } : { erasure: erasure() })),
      'POST /api/sis/data-requests/r1/erase': async (r) => {
        sent.push(await r.json());
        return json(request({ status: 'erasing' }));
      },
    });
    renderAt('/data-requests/r1', page);
    const table = await screen.findByTestId('erasure');
    expect(within(table).getByText('تبقى حتى 1 مارس 2032')).toBeInTheDocument();
    const erase = screen.getByRole('button', { name: 'احذف البيانات نهائيًا' });
    expect(erase).toBeDisabled();
    expect(screen.getByRole('radio', { name: /^يبقى/ })).toBeChecked();
    await userEvent.type(screen.getByLabelText('للتأكيد، اكتب رقم الطلب'), 'dr-2026-000041');
    await userEvent.click(erase);
    await screen.findByText('أُنجز الطلب، ووصل صاحبه إشعار.');
    expect(sent).toEqual([{ confirm: 'dr-2026-000041', academic: false }]);
  });

  it('shows no delete button while the guardian has a balance', async () => {
    mockApi({ 'GET /api/sis/data-requests/r1': () => json(detail({ erasure: erasure({ blocks: ['balance_open'], outstanding: 1200 }) })) });
    renderAt('/data-requests/r1', page);
    expect(await screen.findByText(/سوِّه أولًا/)).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'احذف البيانات نهائيًا' })).toBeNull();
    expect(screen.getByText(/1,200/)).toBeInTheDocument();
  });

  it('approves a correction as asked, or closes it with what was corrected by hand', async () => {
    const sent: unknown[] = [];
    mockApi({
      'GET /api/sis/data-requests/r1': () => json(detail({ request: request({ kind: 'correction', field: 'birth_date', proposed: '2016-03-15' }), current_value: '2016-03-14', automatic: true })),
      'POST /api/sis/data-requests/r1/correct': async (r) => {
        sent.push(await r.json());
        return json(request({ status: 'done' }));
      },
    });
    renderAt('/data-requests/r1', page);
    expect(await screen.findByText('14 مارس 2016')).toBeInTheDocument();
    expect(screen.getByText('15 مارس 2016')).toBeInTheDocument();
    await userEvent.click(screen.getByRole('button', { name: 'وافق وصحّح' }));
    await waitFor(() => expect(sent).toEqual([{ manual: false, answer: null }]));
    await userEvent.click(await screen.findByRole('radio', { name: 'صححته بنفسي في مكانه' }));
    await userEvent.type(screen.getByLabelText(/ما الذي صححته/), 'صُحّح من الأصل');
    await userEvent.click(screen.getByRole('button', { name: 'أغلق الطلب' }));
    await waitFor(() => expect(sent[1]).toEqual({ manual: true, answer: 'صُحّح من الأصل' }));
  });

  it.each([
    ['2005-01-01', 'access', { student_id: 's1', requester_profile_id: null }],
    ['2016-01-01', 'access', { student_id: 's1', requester_profile_id: 'g1' }],
  ])('records a request from whoever may ask for a student born %s', async (birth, kind, expected) => {
    let sent: Record<string, unknown> = {};
    mockApi({
      'GET /api/sis/data-requests': () => json({ open: 0, nearest_due: null, done_this_year: 0, average_days: null, late: 0, items: [] }),
      'GET /api/sis/students': () => json({ items: [{ id: 's1', legal_name: t('ليان خالد المطيري'), student_number: 'S-1042' }], total: 1, page: 1, page_size: 8, counts: {} }),
      'GET /api/sis/students/s1': () =>
        json({ id: 's1', legal_name: t('ليان خالد المطيري'), birth_date: birth, guardians: [{ link_id: 'l', profile_id: 'g1', person_id: 'p', name: t('خالد المطيري'), relationship: 'father' }] }),
      'POST /api/sis/data-requests': async (r) => {
        sent = (await r.json()) as Record<string, unknown>;
        return json(request({ id: 'r9' }), 201);
      },
    });
    renderAt('/data-requests', <><Route path="/data-requests" element={<DataRequestsPage />} /><Route path="/data-requests/r9" element={<p>الطلب المسجل</p>} /></>);
    await userEvent.click(await screen.findByRole('button', { name: 'سجّل طلبًا وصل للمدرسة' }));
    await userEvent.type(await screen.findByLabelText(/ابحث عن الطالب/), 'ليان');
    await userEvent.click(await screen.findByRole('option', { name: /ليان/ }));
    await userEvent.type(await screen.findByLabelText(/كيف تحققت من هويته/), 'حضر بهويته الوطنية');
    await userEvent.click(screen.getByRole('button', { name: 'سجّل الطلب' }));
    await screen.findByText('الطلب المسجل');
    expect(sent).toMatchObject({ kind, ...expected, identity_check: 'حضر بهويته الوطنية', received_on: schoolToday(), field: null });
  });
});

describe('a student’s own data', () => {
  beforeEach(() => {
    applyLocale('ar');
    sessions.set('student', { accessToken: fakeJwt({ tid: 't' }), expiresAt: Date.now() + 600_000 });
  });

  it('asks from 18, and is sent to the guardian before that', async () => {
    let adult = false;
    const sent: unknown[] = [];
    mockApi({
      'GET /api/sis/student/data-requests': () =>
        json({
          subjects: [{ student_id: 's1', name: t('ليان خالد المطيري'), enrolled: true, adult, birth_date: '2008-01-01', gender: 'female', nationality: 'SA', id_number: '1' }],
          requests: sent.length ? [request({ kind: 'access', requester_kind: 'student' })] : [],
        }),
      'POST /api/sis/student/data-requests': async (r) => {
        sent.push(await r.json());
        return json(request(), 201);
      },
    });
    const minor = renderAt('/student/data', <Route path="/student/data" element={<StudentDataPage />} />);
    expect(await screen.findByText(/يطلبها ولي أمرك/)).toBeInTheDocument();
    expect(screen.queryByRole('button')).toBeNull();
    minor.unmount();

    adult = true;
    renderAt('/student/data', <Route path="/student/data" element={<StudentDataPage />} />);
    await userEvent.click(await screen.findByRole('button', { name: 'أرسل الطلب' }));
    expect(await screen.findByText(/^ترد المدرسة قبل/)).toBeInTheDocument();
    expect(sent).toEqual([{ kind: 'access', student_id: 's1', field: null, proposed: null, proposed_en: null, note: null }]);
  });
});
