-- الشريحة 1أ، المرحلة 6: الإشعارات الفورية، وصندوق الإشعارات في تطبيق ولي الأمر وبوابة الموظفين.

-- جهاز يستقبل الإشعارات الفورية: رمزه من Firebase، ويخص الشخص لا مدرسة بعينها. رمز سُجّل لشخص آخر ينتقل إليه
-- (جوال دخل به غير صاحبه السابق)، والرمز الذي ترفضه الخدمة يُحذف.
CREATE TABLE notify.device (
    id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    person_id      uuid NOT NULL REFERENCES identity.person(id),
    token          text NOT NULL UNIQUE,
    platform       text NOT NULL CHECK (platform IN ('android', 'ios')),
    app_version    text,
    registered_at  timestamptz NOT NULL DEFAULT now(),
    last_seen_at   timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX device_person_idx ON notify.device (person_id);
GRANT SELECT, INSERT, UPDATE, DELETE ON notify.device TO edu_app;

-- الصندوق يُقرأ بالملف: من له ملف موظف وملف ولي أمر في المدرسة نفسها يرى في كل تطبيق رسائله وحدها.
-- والمعرّف مرتب بالزمن (UUIDv7)، فهو مؤشر الصفحات.
DROP INDEX notify.message_inbox_idx;
CREATE INDEX message_inbox_idx ON notify.message (tenant_id, recipient_profile_id, id DESC) WHERE channel = 'in_app';
CREATE INDEX message_unread_idx ON notify.message (tenant_id, recipient_profile_id) WHERE channel = 'in_app' AND read_at IS NULL;

-- داخل التطبيق اسم المدرسة ظاهر في رأس الصفحة، فلا يتكرر في كل رسالة
UPDATE notify.template SET body = regexp_replace(body, '^\{\{school(_en)?\}\}: ', ''), version = version + 1
WHERE tenant_id IS NULL AND channel = 'in_app' AND body ~ '^\{\{school(_en)?\}\}: ';
UPDATE notify.template SET body = upper(left(body, 1)) || substr(body, 2) WHERE tenant_id IS NULL AND channel = 'in_app' AND locale = 'en';

-- الإشعار الفوري يمر بخوادم Google خارج المملكة: بلا اسم طالب ولا مبلغ ولا رقم فاتورة، والتفاصيل في التطبيق.
INSERT INTO notify.template (tenant_id, code, channel, locale, subject, body) VALUES
 (NULL, 'attendance.absent', 'push', 'ar', '{{school}}', 'سُجّل غياب لأحد أبنائك. التفاصيل في التطبيق.'),
 (NULL, 'attendance.absent', 'push', 'en', '{{school_en}}', 'One of your children was marked absent. See the app for details.'),
 (NULL, 'attendance.corrected', 'push', 'ar', '{{school}}', 'صُحّح حضور أحد أبنائك. التفاصيل في التطبيق.'),
 (NULL, 'attendance.corrected', 'push', 'en', '{{school_en}}', 'Attendance for one of your children was corrected. See the app for details.'),
 (NULL, 'attendance.late', 'push', 'ar', '{{school}}', 'سُجّل تأخر لأحد أبنائك. التفاصيل في التطبيق.'),
 (NULL, 'attendance.late', 'push', 'en', '{{school_en}}', 'One of your children arrived late. See the app for details.'),
 (NULL, 'fees.invoice_issued', 'push', 'ar', '{{school}}', 'صدرت لك فاتورة جديدة. المبلغ والموعد في التطبيق.'),
 (NULL, 'fees.invoice_issued', 'push', 'en', '{{school_en}}', 'You have a new invoice. See the app for the amount and due date.'),
 (NULL, 'fees.reminder_before', 'push', 'ar', '{{school}}', 'اقترب موعد سداد فاتورة. التفاصيل في التطبيق.'),
 (NULL, 'fees.reminder_before', 'push', 'en', '{{school_en}}', 'An invoice is due soon. See the app for details.'),
 (NULL, 'fees.reminder_due', 'push', 'ar', '{{school}}', 'لديك فاتورة تستحق اليوم. التفاصيل في التطبيق.'),
 (NULL, 'fees.reminder_due', 'push', 'en', '{{school_en}}', 'An invoice is due today. See the app for details.'),
 (NULL, 'fees.reminder_overdue', 'push', 'ar', '{{school}}', 'مضى موعد سداد فاتورة. التفاصيل في التطبيق.'),
 (NULL, 'fees.reminder_overdue', 'push', 'en', '{{school_en}}', 'An invoice is overdue. See the app for details.'),
 (NULL, 'fees.receipt', 'push', 'ar', '{{school}}', 'استلمنا دفعتك. الإيصال في التطبيق.'),
 (NULL, 'fees.receipt', 'push', 'en', '{{school_en}}', 'We received your payment. The receipt is in the app.'),
 -- تذكير المعلم الذي لم يسجّل: تطلبه إدارة المدرسة من لوحتها. برسالة جوال أيضًا، فمن نسي لا يفتح البوابة
 (NULL, 'attendance.reminder', 'sms', 'ar', NULL, '{{school}}: لم يُسجَّل حضور {{section}} ليوم {{date}} بعد. نرجو تسجيله الآن.'),
 (NULL, 'attendance.reminder', 'sms', 'en', NULL, '{{school_en}}: attendance for {{section_en}} on {{date}} has not been recorded yet. Please record it now.'),
 (NULL, 'attendance.reminder', 'in_app', 'ar', 'تذكير بتسجيل الحضور', 'لم يُسجَّل حضور {{section}} ليوم {{date}} بعد.'),
 (NULL, 'attendance.reminder', 'in_app', 'en', 'Attendance reminder', 'Attendance for {{section_en}} on {{date}} has not been recorded yet.');
