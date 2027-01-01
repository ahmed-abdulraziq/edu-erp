-- الشريحة 1ب، المرحلة 2: الشهادات والوثائق.
-- شؤون الطلاب والوكيل يصدران، والمدير وحده يلغي ويضبط الشعار والتوقيع.
INSERT INTO identity.permission (code, product, description) VALUES
 ('sis.documents.read',   'sis', '{"ar":"عرض وثائق الطلاب","en":"View student documents"}'),
 ('sis.documents.issue',  'sis', '{"ar":"إصدار وثائق الطلاب","en":"Issue student documents"}'),
 ('sis.documents.manage', 'sis', '{"ar":"إلغاء الوثائق وإعدادها","en":"Revoke and set up documents"}');

INSERT INTO identity.role_permission (role_id, permission_code)
SELECT r.id, p.code
FROM identity.role r
JOIN (VALUES
    ('school_admin', 'sis.documents.read'), ('school_admin', 'sis.documents.issue'), ('school_admin', 'sis.documents.manage'),
    ('registrar', 'sis.documents.read'), ('registrar', 'sis.documents.issue'),
    ('deputy', 'sis.documents.read'), ('deputy', 'sis.documents.issue')
) AS m (role_code, perm) ON m.role_code = r.code AND r.tenant_id IS NULL
JOIN identity.permission p ON p.code = m.perm;

INSERT INTO notify.template (tenant_id, code, channel, locale, subject, body)
SELECT NULL, t.code, c.channel::notify.channel, t.locale,
       CASE c.channel WHEN 'in_app' THEN t.subject WHEN 'push' THEN t.school END,
       CASE c.channel WHEN 'sms' THEN t.school || ': ' || t.body ELSE t.body END
FROM (VALUES
 ('documents.issued', 'ar', '{{school}}', 'الوثيقة جاهزة', 'صدرت {{document}} لـ{{student}}. تجدها في التطبيق.'),
 ('documents.issued', 'en', '{{school_en}}', 'Document ready', 'The {{document_en}} for {{student_en}} is ready in the app.'),
 ('documents.declined', 'ar', '{{school}}', 'طلب وثيقة', 'تعذّر إصدار {{document}} لـ{{student}}. السبب في التطبيق.'),
 ('documents.declined', 'en', '{{school_en}}', 'Document request', 'The {{document_en}} for {{student_en}} could not be issued. See the reason in the app.')
) AS t (code, locale, school, subject, body)
CROSS JOIN (VALUES ('sms'), ('in_app'), ('push')) AS c (channel);
