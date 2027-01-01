import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { sessions } from '../auth/session';
import { applyLocale } from '../i18n';
import { AttendancePage } from '../pages/staff/AttendancePage';
import { CalendarPage } from '../pages/staff/CalendarPage';
import { MessagesPage } from '../pages/staff/messages/MessagesPage';
import { NewMessagePage } from '../pages/staff/messages/NewMessagePage';
import { StaffShell } from '../pages/staff/StaffShell';
import { fakeJwt, json, mockApi } from './api';
import { renderAt, Route } from './render';

const t = (ar: string, en = ar) => ({ ar, en });
const me = (permissions: string[], features = ['sis.students', 'sis.attendance', 'sis.messaging', 'sis.student_portal']) => ({
  person_id: 'p', display_name: t('سعاد'), locale: 'ar', is_operator: false,
  profile: { profile_id: 'pr', tenant_id: 't', kind: 'staff', school_name: t('مدرسة المثال') }, permissions, features,
});
const principal = me(['sis.student.read', 'sis.academic.manage', 'sis.attendance.read', 'sis.messages.read', 'sis.messages.send']);
const structure = { year: null, enrolled: 0, capacity: 0, unplaced: 0, stages: [{ id: 'st', name: t('الابتدائية'), grades: [{ id: 'g5', code: 'G5', name: t('الخامس'), enrolled: 0, capacity: 0, sections: [{ id: 'c1', code: '5A' }] }] }] };
const preview = {
  students: 3000, without_guardian: 0, guardians: 1874, not_joined: 362, muted: 9, sms_muted: 0, no_phone: 3, sms_text: 'مدرسة المثال: نص', parts_ar: 2, parts_en: 2, included: 30000, remaining: 100,
  period_end: '2027-08-31', overage_price: 0.12,
  options: [{ sms: 'none', recipients: 0, parts: 0, overage: 0, cost: 0 }, { sms: 'not_joined', recipients: 362, parts: 724, overage: 624, cost: 74.88 }, { sms: 'all', recipients: 1874, parts: 3748, overage: 3648, cost: 437.76 }],
};

beforeEach(() => {
  applyLocale('ar');
  sessions.set('staff', { accessToken: fakeJwt({ tid: 't' }), expiresAt: Date.now() + 600_000 });
});

describe('messages', () => {
  const page = (
    <Route path="/" element={<StaffShell />}>
      <Route path="messages" element={<MessagesPage />} />
      <Route path="messages/new" element={<NewMessagePage />} />
      <Route path="messages/:id" element={<p>التقرير</p>} />
    </Route>
  );

  it('shows who gets the message and what it costs, and sends the cost the sender saw', async () => {
    const user = userEvent.setup();
    let attempts = 0;
    const calls = mockApi({
      'GET /api/core/auth/me': () => json(principal),
      'GET /api/sis/academic/structure': () => json(structure),
      'POST /api/sis/messages/preview': () => json(preview),
      'POST /api/sis/messages': () => (++attempts === 1 ? json({ code: 'cost_changed' }, 409) : json({ id: 'm1' }, 201)),
    });
    renderAt('/messages/new', page);
    expect(await screen.findByTestId('message-guardians')).toHaveTextContent('1,874');
    expect(screen.queryByTestId('message-cost')).not.toBeInTheDocument(); // التطبيق وحده بلا كلفة
    await user.click(screen.getByRole('radio', { name: /لمن لم يدخله بعد/ }));
    expect(screen.getByTestId('message-sms')).toHaveTextContent('362 × 2 = 724');
    expect(screen.getByTestId('message-cost')).toHaveTextContent('74.88');

    const send = screen.getByRole('button', { name: /إرسال إلى/ });
    expect(send).toBeDisabled(); // بلا عنوان ولا نص
    await user.type(screen.getByRole('textbox', { name: 'العنوان' }), 'تقديم الانصراف');
    await user.type(screen.getByRole('textbox', { name: 'الرسالة' }), 'ينتهي الدوام 11:30');
    await waitFor(() => expect(screen.getByRole('button', { name: /إرسال إلى/ })).toBeEnabled());
    await user.click(screen.getByRole('button', { name: /إرسال إلى/ }));
    expect(await screen.findByText(/تغيّرت التكلفة/)).toBeInTheDocument();
    await waitFor(() => expect(screen.getByRole('button', { name: /إرسال إلى/ })).toBeEnabled());
    await user.click(screen.getByRole('button', { name: /إرسال إلى/ }));
    expect(await screen.findByText('التقرير')).toBeInTheDocument();
    const sent = calls.filter((c) => c.key === 'POST /api/sis/messages').map((c) => JSON.parse(c.body));
    expect(sent[0]).toMatchObject({ sms: 'not_joined', accepted_cost: 74.88, content: { audience: 'all', title: 'تقديم الانصراف', title_en: null } });
    expect(sent[1].request_id).toBe(sent[0].request_id); // المحاولة نفسها لا ترسل مرتين
  });

  it('a text longer than four messages goes in the app only', async () => {
    const user = userEvent.setup();
    mockApi({
      'GET /api/core/auth/me': () => json(principal),
      'GET /api/sis/academic/structure': () => json(structure),
      'POST /api/sis/messages/preview': () => json({ ...preview, parts_ar: 5 }),
    });
    renderAt('/messages/new', page);
    await screen.findByTestId('message-guardians');
    await user.type(screen.getByRole('textbox', { name: 'العنوان' }), 'ع');
    await user.type(screen.getByRole('textbox', { name: 'الرسالة' }), 'ن');
    await user.click(screen.getByRole('radio', { name: /رسالة نصية للجميع/ }));
    expect(screen.getByText(/أطول من أربع رسائل/)).toBeInTheDocument();
    expect(screen.getByRole('button', { name: /إرسال إلى/ })).toBeDisabled();
    await user.click(screen.getByRole('radio', { name: /التطبيق فقط/ }));
    await waitFor(() => expect(screen.getByRole('button', { name: /إرسال إلى/ })).toBeEnabled());
  });

  it('is not in the menu without the feature, and a school without the student portal is not offered students', async () => {
    const user = userEvent.setup();
    mockApi({ 'GET /api/core/auth/me': () => json(me(principal.permissions, ['sis.students'])) });
    const { unmount } = renderAt('/', <Route path="/" element={<StaffShell />} />);
    await screen.findByRole('link', { name: 'الطلاب' });
    expect(screen.queryByRole('link', { name: 'التواصل' })).not.toBeInTheDocument();
    unmount();

    const calls = mockApi({
      'GET /api/core/auth/me': () => json(me(principal.permissions, ['sis.students', 'sis.messaging'])),
      'GET /api/sis/academic/structure': () => json(structure),
      'GET /api/sis/announcements': () => json([]),
      'POST /api/sis/announcements': () => json({ id: 'a' }, 201),
    });
    renderAt('/messages?tab=announcements', page);
    await user.click(await screen.findByRole('button', { name: 'إعلان جديد' }));
    expect(screen.queryByRole('checkbox', { name: 'الطلاب' })).not.toBeInTheDocument();
    await user.type(screen.getByRole('textbox', { name: 'العنوان' }), 'معرض العلوم');
    await user.type(screen.getByRole('textbox', { name: 'النص' }), 'في البهو');
    await user.type(screen.getByLabelText('إلى نهاية'), '2099-01-10');
    await user.click(screen.getByRole('button', { name: 'نشر الإعلان' }));
    await waitFor(() => expect(calls.some((c) => c.key === 'POST /api/sis/announcements')).toBe(true));
    expect(JSON.parse(calls.find((c) => c.key === 'POST /api/sis/announcements')!.body)).toMatchObject({ for_guardians: true, for_students: false, audience: 'all', ends_on: '2099-01-10' });
  });
});

describe('school calendar', () => {
  const calendar = (over: object = {}) => ({
    academic_year_id: 'y', code: '2026-2027', starts_on: '2026-08-23', ends_on: '2027-06-24', status: 'open', school_days: 209, absence_limit: 20,
    terms: [{ id: 't1', code: 'T1', starts_on: '2026-08-23', ends_on: '2027-01-07', days: 99 }], holidays: [],
    suggested: [{ name: t('إجازة اليوم الوطني'), starts_on: '2026-09-23', ends_on: '2026-09-26' }, { name: t('إجازة الخريف'), starts_on: '2026-11-20', ends_on: '2026-11-28' }], ...over,
  });

  it('adds the Ministry holidays the school keeps, with the dates it corrects, and turns the teacher reminder on', async () => {
    const user = userEvent.setup();
    const settings = { record_by: '07:30:00', auto_remind: false, auto_remind_after: 15 };
    const calls = mockApi({
      'GET /api/core/auth/me': () => json(principal),
      'GET /api/sis/academic/calendar': () => json(calendar()),
      'POST /api/sis/academic/years/y/holidays': () =>
        json(calendar({ school_days: 207, suggested: [], holidays: [{ id: 'h', name: t('إجازة اليوم الوطني'), kind: 'official', starts_on: '2026-09-23', ends_on: '2026-09-27', days: 3, recorded_sheets: 2 }] })),
      'GET /api/sis/attendance/settings': () => json(settings),
      'PUT /api/sis/attendance/settings': () => json({ ...settings, auto_remind: true }),
    });
    renderAt('/calendar', <Route path="/" element={<StaffShell />}><Route path="calendar" element={<CalendarPage />} /></Route>);
    expect(await screen.findByTestId('calendar-days')).toHaveTextContent('209');
    await user.click(screen.getByRole('button', { name: 'مراجعة إجازات الوزارة' }));
    const dialog = await screen.findByRole('dialog');
    await user.click(within(dialog).getByRole('checkbox', { name: 'إجازة الخريف' }));
    const last = within(dialog).getByLabelText('آخر يوم: إجازة اليوم الوطني');
    await user.clear(last);
    await user.type(last, '2026-09-27');
    await user.click(within(dialog).getByRole('button', { name: /إضافة إلى التقويم/ }));
    await waitFor(() => expect(screen.getByTestId('calendar-days')).toHaveTextContent('207'));
    expect(JSON.parse(calls.find((c) => c.key.startsWith('POST'))!.body).holidays).toEqual([{ name: t('إجازة اليوم الوطني'), kind: 'official', starts_on: '2026-09-23', ends_on: '2026-09-27' }]);
    expect(screen.getByText(/الكشوف: 2/)).toBeInTheDocument();
    await user.click(screen.getByRole('checkbox', { name: 'مفعّل' }));
    await waitFor(() => expect(screen.getByRole('checkbox', { name: 'مفعّل' })).toBeChecked());
  });

  it('lists who passed 10% unexcused absence, and says no one is blocked', async () => {
    mockApi({
      'GET /api/core/auth/me': () => json(principal),
      'GET /api/sis/attendance/sections': () => json({ code: 'x' }, 500),
      'GET /api/sis/attendance/absence-limits': () =>
        json({ year_code: '2026-2027', school_days: 174, limit: 17, holidays_entered: false, exceeded: 1, near: 1, students: [
          { student_id: 's1', name: t('سلمان الحربي'), student_number: '1', grade: t('الأول'), section: 'A', absences: 21, share: 0.1207, remaining: 0, exceeded: true },
          { student_id: 's2', name: t('ريم'), student_number: '2', grade: t('الأول'), section: 'A', absences: 16, share: 0.092, remaining: 1, exceeded: false },
        ] }),
    });
    renderAt('/attendance?tab=limits', <Route path="/" element={<StaffShell />}><Route path="attendance" element={<AttendancePage />} /></Route>);
    const row = (await screen.findByRole('link', { name: 'سلمان الحربي' })).closest('tr')!;
    expect(row).toHaveTextContent('12.1%');
    expect(row).toHaveTextContent('تجاوز');
    expect(screen.getByText('بقي له: 1')).toBeInTheDocument();
    expect(screen.getByText(/لا يُمنع أحد هنا آليًا/)).toBeInTheDocument();
    expect(screen.getByText(/لم تُدخل إجازات هذا العام/)).toBeInTheDocument();
  });
});
