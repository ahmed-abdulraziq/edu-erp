import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import type { ReactElement } from 'react';
import { sessions } from '../auth/session';
import { applyLocale } from '../i18n';
import { AttendancePage } from '../pages/staff/AttendancePage';
import { AttendanceSheetPage } from '../pages/staff/AttendanceSheetPage';
import { HomePage } from '../pages/staff/HomePage';
import { StaffShell } from '../pages/staff/StaffShell';
import { fakeJwt, json, mockApi } from './api';
import { renderAt, Route } from './render';

const t = (ar: string, en: string | null = null) => ({ ar, en });
const today = new Intl.DateTimeFormat('en-CA', { timeZone: 'Asia/Riyadh' }).format(new Date());
const me = (permissions: string[], kind = 'staff') => () =>
  json({
    person_id: 'p', display_name: t('أمل الغامدي', 'Amal'), locale: 'ar', is_operator: false,
    profile: { profile_id: 'pr', tenant_id: 't', kind, school_name: t('مدرسة النخبة') }, permissions, features: ['sis.attendance', 'sis.students'],
  });
const teacher = { 'GET /api/core/auth/me': me(['sis.attendance.write'], 'teacher') };
const admin = { 'GET /api/core/auth/me': me(['sis.attendance.read', 'sis.attendance.write']) };

const section = (over: object = {}) => ({
  section_id: 'sec', code: '5B', grade: t('الخامس', 'Grade 5'), campus_unit_id: null, gender: 'girls', homeroom: { profile_id: 'pr', name: t('أمل الغامدي') },
  students: 3, recorded: false, recorded_at: null, present: 0, absent: 0, late: 0, excused: 0, can_record: true, minutes_late: null, reminded_at: null, ...over,
});
const day = (sections: object[], totals: object = {}) => ({
  date: today, today, hijri: t('١'), in_year: true, is_school_day: true, record_by: '07:30:00', sections,
  totals: { sections: sections.length, recorded_sections: 0, students: 0, attended: 0, absent: 0, late: 0, excused: 0, ...totals },
});
const student = (id: string, name: string, status: string | null = null, minutes: number | null = null) => ({ student_id: id, name: t(name), student_number: id, status, minutes_late: minutes });
const sheet = (over: object = {}) => ({
  section: section(), date: today, today, hijri: t('١'), in_year: true, is_school_day: true, version: null, recorded_at: null, updated_at: null, recorded_by: null,
  absent_notified: 0, absent_without_guardian: 0, students: [student('a', 'جنى العنزي'), student('b', 'رهف المالكي'), student('c', 'شهد الزهراني')], ...over,
});

const at = (url: string, path: string, element: ReactElement) =>
  renderAt(url, <Route path="/" element={<StaffShell />}>{path ? <Route path={path} element={element} /> : <Route index element={element} />}</Route>);
const row = (name: string) => within(screen.getByRole('group', { name }));

describe('attendance', () => {
  beforeEach(() => {
    applyLocale('ar');
    sessions.set('staff', { accessToken: fakeJwt({ tid: 't' }), expiresAt: Date.now() + 600_000 });
  });

  it('opens the teacher on their own sections, the one still to record first', async () => {
    const calls = mockApi({
      ...teacher,
      'GET /api/sis/attendance/sections': () => json(day([section({ section_id: 'x', code: '5A', recorded: true, recorded_at: `${today}T04:10:00Z`, present: 20, absent: 2 }), section()])),
    });
    at('/', '', <HomePage />);
    const links = await screen.findAllByRole('link', { name: /تسجيل الحضور|عرض أو تعديل/ });
    expect(links.map((l) => l.getAttribute('href'))).toEqual(['/attendance/sec', '/attendance/x']);
    expect(screen.getByText('غائبة: 2')).toBeInTheDocument();
    expect(screen.queryByRole('link', { name: 'الطلاب' })).not.toBeInTheDocument();
    expect(calls.some((c) => c.key === 'GET /api/sis/students')).toBe(false);
  });

  it('calls no section late on a holiday, for the teacher or the office', async () => {
    const holiday = { ...day([section()]), is_school_day: false, holiday: t('إجازة اليوم الوطني') };
    const sections = { 'GET /api/sis/attendance/sections': () => json(holiday) };
    mockApi({ ...teacher, ...sections });
    const { unmount } = at('/', '', <HomePage />);
    expect(await screen.findByText(/إجازة: إجازة اليوم الوطني/)).toBeInTheDocument();
    expect(screen.queryByText('لم يُسجَّل')).not.toBeInTheDocument();
    expect(screen.queryByRole('link', { name: 'تسجيل الحضور' })).not.toBeInTheDocument();
    unmount();

    mockApi({ ...admin, ...sections });
    at('/attendance', 'attendance', <AttendancePage />);
    expect(await screen.findByText(/إجازة: إجازة اليوم الوطني/)).toBeInTheDocument();
    expect(screen.queryByText(/لم يُسجَّل|لم تسجّل/)).not.toBeInTheDocument();
  });

  it('starts everyone present, records by exception, and says how many guardians were told', async () => {
    const user = userEvent.setup();
    const calls = mockApi({
      ...teacher,
      [`GET /api/sis/attendance/sections/sec/days/${today}`]: () => json(sheet()),
      [`PUT /api/sis/attendance/sections/sec/days/${today}`]: () =>
        json(sheet({ version: 1, recorded_at: `${today}T04:32:00Z`, updated_at: `${today}T04:32:00Z`, absent_notified: 1, students: [student('a', 'جنى العنزي', 'present'), student('b', 'رهف المالكي', 'absent'), student('c', 'شهد الزهراني', 'late', 15)] })),
    });
    at('/attendance/sec', 'attendance/:sectionId', <AttendanceSheetPage />);
    await screen.findByRole('group', { name: 'جنى العنزي' });
    expect(screen.getByTestId('sheet-counts')).toHaveTextContent('3حاضرة0غائبة0متأخرة0مستأذنة');
    await user.click(row('رهف المالكي').getByRole('button', { name: 'غائبة' }));
    await user.click(row('شهد الزهراني').getByRole('button', { name: 'متأخرة' }));
    await user.click(within(screen.getByRole('group', { name: 'دقائق تأخر شهد الزهراني' })).getByRole('checkbox', { name: '15' }));
    expect(screen.getByTestId('sheet-counts')).toHaveTextContent('1حاضرة1غائبة1متأخرة0مستأذنة');
    await user.click(screen.getByRole('button', { name: 'حفظ الحضور' }));
    expect(await screen.findByText(/أُرسل إشعار الغياب إلى أولياء الأمور: 1/)).toBeInTheDocument();
    expect(JSON.parse(calls.find((c) => c.key.startsWith('PUT'))!.body)).toEqual({
      version: null,
      marks: [{ student_id: 'a', status: 'present', minutes_late: null }, { student_id: 'b', status: 'absent', minutes_late: null }, { student_id: 'c', status: 'late', minutes_late: 15 }],
    });
    expect(screen.getByRole('button', { name: 'حفظ الحضور' })).toBeDisabled();
    await user.click(row('رهف المالكي').getByRole('button', { name: 'حاضرة' }));
    expect(screen.getByTestId('sheet-state')).toHaveTextContent('تعديلات لم تُحفظ');
  });

  it('keeps what the teacher chose when a student joined meanwhile', async () => {
    const user = userEvent.setup();
    let joined = false;
    mockApi({
      ...teacher,
      [`GET /api/sis/attendance/sections/sec/days/${today}`]: () => json(sheet(joined ? { students: [...sheet().students, student('d', 'لانا الحربي')] } : {})),
      [`PUT /api/sis/attendance/sections/sec/days/${today}`]: () => {
        joined = true;
        return json({ code: 'roster_changed' }, 409);
      },
    });
    at('/attendance/sec', 'attendance/:sectionId', <AttendanceSheetPage />);
    await screen.findByRole('group', { name: 'رهف المالكي' });
    await user.click(row('رهف المالكي').getByRole('button', { name: 'غائبة' }));
    await user.click(screen.getByRole('button', { name: 'حفظ الحضور' }));
    await user.click(await screen.findByRole('button', { name: 'تحديث الكشف' }));
    expect(await screen.findByRole('group', { name: 'لانا الحربي' })).toBeInTheDocument();
    expect(row('رهف المالكي').getByRole('button', { name: 'غائبة' })).toHaveAttribute('aria-pressed', 'true');
    expect(screen.getByRole('button', { name: 'حفظ الحضور' })).toBeEnabled();
  });

  it('is view-only for a teacher who is not the homeroom teacher', async () => {
    mockApi({ ...teacher, [`GET /api/sis/attendance/sections/sec/days/${today}`]: () => json(sheet({ section: section({ can_record: false }) })) });
    at('/attendance/sec', 'attendance/:sectionId', <AttendanceSheetPage />);
    expect(await screen.findByText(/يسجّله رائد الفصل/)).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'حفظ الحضور' })).not.toBeInTheDocument();
  });

  it('shows the office the day and the sections still missing', async () => {
    const user = userEvent.setup();
    mockApi({
      ...admin,
      'GET /api/sis/attendance/sections': () =>
        json(day([section({ section_id: 'x', code: '5A', recorded: true, recorded_at: `${today}T04:10:00Z`, present: 30, absent: 2, late: 1 }), section()], { recorded_sections: 1, students: 33, attended: 31, absent: 2, late: 1 })),
    });
    at('/attendance', 'attendance', <AttendancePage />);
    expect(await screen.findByTestId('attendance-totals')).toHaveTextContent('93.9%');
    expect(screen.getAllByRole('row')).toHaveLength(3);
    await user.click(screen.getByText('لم تسجّل (1)'));
    await waitFor(() => expect(screen.getAllByRole('row')).toHaveLength(2));
    expect(screen.getByText('لم يُسجَّل')).toBeInTheDocument();
  });

  it('shows the office which sections are late and reminds their teachers', async () => {
    let reminded = false;
    const calls = mockApi({
      'GET /api/core/auth/me': me(['sis.attendance.read', 'sis.student.read']),
      'GET /api/sis/students/summary': () => json({ enrolled: 3120, joined_this_week: 18, left_this_week: 3, unplaced: 0, no_financial_guardian: 0 }),
      'GET /api/sis/attendance/sections': () => json(day([
        section({ section_id: 'a', code: '3C', minutes_late: 42, reminded_at: reminded ? `${today}T05:30:00Z` : null }),
        section({ section_id: 'b', code: '7A', minutes_late: 135, homeroom: null }),
        section({ section_id: 'c', recorded: true, recorded_at: `${today}T04:10:00Z` }),
      ])),
      'POST /api/sis/attendance/reminders': () => ((reminded = true), json({ reminded: 1, recently_reminded: 0, without_teacher: 1, not_sent: 0 })),
    });
    at('/', '', <HomePage />);
    const card = within(await screen.findByRole('region', { name: 'شعب لم تسجّل الحضور' }));
    expect(card.getByText('متأخرة 42 د')).toBeInTheDocument();
    expect(card.getByText('متأخرة 2.3 س')).toBeInTheDocument();
    expect(card.queryByText(/5B/)).not.toBeInTheDocument();
    expect(screen.getByTestId('stat-students')).toHaveTextContent('3,120');
    expect(screen.getByTestId('stat-students')).toHaveTextContent('انضموا هذا الأسبوع: 18 · انسحبوا أو نُقلوا: 3');
    await userEvent.click(card.getByRole('button', { name: 'تذكير المعلمين' }));
    expect(await card.findByRole('status')).toHaveTextContent('ذُكّر معلمو الشعب: 1بلا معلم مسند، فلم يُذكَّر أحد: 1');
    expect(await card.findByText(/^ذُكّر \u2066?\d\d:30/)).toBeInTheDocument();
    expect(calls.filter((c) => c.key.startsWith('POST /api/sis')).map((c) => c.body)).toEqual(['{"section_ids":null}']);
  });

  it('counts unread notifications, reads them on opening, and leads to the section', async () => {
    const calls = mockApi({
      ...teacher,
      'GET /api/sis/attendance/sections': () => json(day([section()])),
      'GET /api/core/me/notifications/unread': () => json({ unread: 2 }),
      'GET /api/core/me/notifications': () => json({ unread: 2, next: null, items: [
        { id: '9', category: 'attendance', template: 'attendance.reminder', title: t('تذكير بتسجيل الحضور'), body: t('لم يُسجَّل حضور الخامس 5B بعد.'), refs: { section_id: 'sec' }, sent_at: `${today}T05:00:00Z`, read: false },
      ] }),
      'POST /api/core/me/notifications/read': () => json({ unread: 0 }),
    });
    at('/', '', <HomePage />);
    await userEvent.click(await screen.findByRole('button', { name: 'الإشعارات غير المقروءة: 2', hidden: true }));
    const item = await screen.findByRole('button', { name: /تذكير بتسجيل الحضور/, hidden: true });
    await waitFor(() => expect(calls.some((c) => c.key === 'POST /api/core/me/notifications/read')).toBe(true));
    expect(screen.getByRole('button', { name: 'الإشعارات', hidden: true })).toBeInTheDocument();
    await userEvent.click(item);
    await waitFor(() => expect(screen.queryByText('تذكير بتسجيل الحضور')).not.toBeInTheDocument());
  });
});
