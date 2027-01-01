-- الشريحة 1ب، المرحلة 1: التقييم والنتائج.
-- معلم المادة وحده يرصد (دليل الاختبارات، ص 59)، والوكيل يراجع ويعتمد، والمدير ينشر ويضبط القالب. من يعتمد لا يرصد.
INSERT INTO identity.permission (code, product, description) VALUES
 ('sis.results.read',    'sis', '{"ar":"عرض نتائج المدرسة","en":"View school results"}'),
 ('sis.results.write',   'sis', '{"ar":"رصد الدرجات","en":"Enter grades"}'),
 ('sis.results.approve', 'sis', '{"ar":"اعتماد الدرجات والسلوك","en":"Approve grades and conduct"}'),
 ('sis.results.publish', 'sis', '{"ar":"نشر النتائج","en":"Publish results"}'),
 ('sis.results.manage',  'sis', '{"ar":"إعداد قالب التقييم","en":"Manage the assessment template"}');

INSERT INTO identity.role (id, tenant_id, product, code, name, allowed_profile_kinds) VALUES
 ('7a000000-0000-7000-8000-000000000008', NULL, 'sis', 'deputy', '{"ar":"وكيل المدرسة","en":"Deputy principal"}', '{staff}');

INSERT INTO identity.role_permission (role_id, permission_code)
SELECT r.id, p.code
FROM identity.role r
JOIN (VALUES
    ('school_admin', 'sis.results.read'), ('school_admin', 'sis.results.approve'),
    ('school_admin', 'sis.results.publish'), ('school_admin', 'sis.results.manage'),
    ('deputy', 'sis.results.read'), ('deputy', 'sis.results.approve'),
    ('deputy', 'sis.student.read'), ('deputy', 'sis.attendance.read'), ('deputy', 'sis.attendance.write'),
    ('teacher', 'sis.results.write')
) AS m (role_code, perm) ON m.role_code = r.code AND r.tenant_id IS NULL
JOIN identity.permission p ON p.code = m.perm;

-- لا درجة ولا تقدير ولا «لم ينجح» في أي رسالة: النتيجة في التطبيق وحده. ونتيجة أعمال الفصل في التطبيق بلا رسالة جوال.
INSERT INTO notify.template (tenant_id, code, channel, locale, subject, body)
SELECT NULL, t.code, c.channel::notify.channel, t.locale,
       CASE c.channel WHEN 'in_app' THEN t.subject WHEN 'push' THEN t.school END,
       CASE c.channel WHEN 'sms' THEN t.school || ': ' || t.body WHEN 'push' THEN t.push ELSE t.body END
FROM (VALUES
 ('results.coursework', 'ar', '{{school}}', 'أعمال الفصل', 'نُشرت درجات أعمال الفصل لـ{{student}}. تجدها في التطبيق.', 'نُشرت درجات أعمال الفصل لأحد أبنائك. التفاصيل في التطبيق.', false),
 ('results.coursework', 'en', '{{school_en}}', 'Coursework', 'Coursework marks for {{student_en}} are now available in the app.', 'Coursework marks for one of your children are available. See the app for details.', false),
 ('results.term', 'ar', '{{school}}', 'نتيجة الفصل', 'نُشرت نتيجة {{student}} للفصل الدراسي. تجدها في التطبيق.', 'نُشرت نتيجة أحد أبنائك. التفاصيل في التطبيق.', true),
 ('results.term', 'en', '{{school_en}}', 'Term result', 'The term result for {{student_en}} is now available in the app.', 'A result for one of your children is available. See the app for details.', true),
 ('results.second_round', 'ar', '{{school}}', 'نتيجة الدور الثاني', 'نُشرت نتيجة الدور الثاني لـ{{student}}. تجدها في التطبيق.', 'نُشرت نتيجة أحد أبنائك. التفاصيل في التطبيق.', true),
 ('results.second_round', 'en', '{{school_en}}', 'Second-round result', 'The second-round result for {{student_en}} is now available in the app.', 'A result for one of your children is available. See the app for details.', true),
 ('results.corrected', 'ar', '{{school}}', 'تعديل في النتيجة', 'عُدّلت نتيجة {{student}} بالزيادة. تجد النتيجة المحدّثة في التطبيق.', 'عُدّلت نتيجة أحد أبنائك. التفاصيل في التطبيق.', true),
 ('results.corrected', 'en', '{{school_en}}', 'Result updated', 'The result for {{student_en}} was raised. See the updated result in the app.', 'A result for one of your children was updated. See the app for details.', true)
) AS t (code, locale, school, subject, body, push, sms)
JOIN (VALUES ('sms'), ('in_app'), ('push')) AS c (channel) ON t.sms OR c.channel <> 'sms';
