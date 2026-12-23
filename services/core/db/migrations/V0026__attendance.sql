-- الشريحة 1أ، المرحلة 5: الحضور.
-- sis.attendance.read: حضور المدرسة كلها (أو الفرع الممنوح). والمعلم بلا هذا الإذن يصل شعبه المسندة إليه وحدها.
INSERT INTO identity.permission (code, product, description) VALUES
 ('sis.attendance.read', 'sis', '{"ar":"عرض حضور المدرسة","en":"View school attendance"}');

INSERT INTO identity.role_permission (role_id, permission_code)
SELECT id, 'sis.attendance.read' FROM identity.role WHERE tenant_id IS NULL AND code IN ('school_admin', 'registrar');

-- كان المعلم يقرأ ملفات طلاب المدرسة كلها وأولياء أمورهم. مساحته تعرض له أسماء طلاب شعبه، وهذا ما يحتاجه
DELETE FROM identity.role_permission rp USING identity.role r
WHERE r.id = rp.role_id AND r.tenant_id IS NULL AND r.code = 'teacher' AND rp.permission_code = 'sis.student.read';

-- الغياب وتصحيحه برسالة جوال وفي التطبيق. والتأخر في التطبيق وحده: بلا قالب للرسالة لا تُرسل
INSERT INTO notify.template (tenant_id, code, channel, locale, subject, body)
SELECT NULL, t.code, c.channel::notify.channel, t.locale, CASE WHEN c.channel = 'in_app' THEN t.subject END, t.body
FROM (VALUES
 ('attendance.absent', 'ar', 'غياب', '{{school}}: سُجّل غياب {{student}} يوم {{date}}.', true),
 ('attendance.absent', 'en', 'Absence', '{{school_en}}: {{student_en}} was marked absent on {{date}}.', true),
 ('attendance.corrected', 'ar', 'تصحيح الحضور', '{{school}}: تصحيح، حالة {{student}} يوم {{date}}: {{status}}، وليس غيابًا.', true),
 ('attendance.corrected', 'en', 'Attendance corrected', '{{school_en}}: correction, {{student_en}} was {{status_en}} on {{date}}, not absent.', true),
 ('attendance.late', 'ar', 'تأخر', 'سُجّل تأخر {{student}} {{minutes}} دقيقة يوم {{date}}.', false),
 ('attendance.late', 'en', 'Late arrival', '{{student_en}} arrived {{minutes}} minutes late on {{date}}.', false)
) AS t (code, locale, subject, body, sms)
JOIN (VALUES ('sms'), ('in_app')) AS c (channel) ON t.sms OR c.channel = 'in_app';
