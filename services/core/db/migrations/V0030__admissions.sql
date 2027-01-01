-- الشريحة 1ب، المرحلة 3: القبول الإلكتروني.
-- شؤون الطلاب تتابع وتسجّل، والوكيل يقرر أيضًا، والمدير وحده يضبط الصفحة والمقاعد.
INSERT INTO identity.permission (code, product, description) VALUES
 ('sis.admissions.read',    'sis', '{"ar":"عرض طلبات القبول","en":"View admission applications"}'),
 ('sis.admissions.process', 'sis', '{"ar":"متابعة طلبات القبول وتسجيل المقبولين","en":"Process applications and register accepted students"}'),
 ('sis.admissions.decide',  'sis', '{"ar":"قبول الطلبات والاعتذار عنها","en":"Accept and decline applications"}'),
 ('sis.admissions.manage',  'sis', '{"ar":"إعداد القبول ومقاعده","en":"Set up admissions and seats"}');

INSERT INTO identity.role_permission (role_id, permission_code)
SELECT r.id, p.code
FROM identity.role r
JOIN (VALUES
    ('school_admin', 'sis.admissions.read'), ('school_admin', 'sis.admissions.process'), ('school_admin', 'sis.admissions.decide'), ('school_admin', 'sis.admissions.manage'),
    ('registrar', 'sis.admissions.read'), ('registrar', 'sis.admissions.process'),
    ('deputy', 'sis.admissions.read'), ('deputy', 'sis.admissions.process'), ('deputy', 'sis.admissions.decide')
) AS m (role_code, perm) ON m.role_code = r.code AND r.tenant_id IS NULL
JOIN identity.permission p ON p.code = m.perm;

-- المتقدم ليس مستخدمًا: رسالة نصية إلى جواله وحدها. وفيها رقم الطلب لا اسم الطفل، فلا يبقى في السجل اسم بعد حذف الطلب.
INSERT INTO notify.template (tenant_id, code, channel, locale, subject, body)
SELECT NULL, t.code, 'sms', t.locale, NULL, t.body
FROM (VALUES
 ('admissions.code', 'ar', '{{school}}: رمز التقديم {{code}}. صالح 5 دقائق، ولا تعطه أحدًا.'),
 ('admissions.code', 'en', '{{school_en}}: your application code is {{code}}. Valid for 5 minutes. Do not share it.'),
 ('admissions.submitted', 'ar', '{{school}}: وصل طلبك {{number}}. تابعه: {{link}}'),
 ('admissions.submitted', 'en', '{{school_en}}: we received your application {{number}}. Follow it: {{link}}'),
 ('admissions.returned', 'ar', '{{school}}: طلبك {{number}} ينقصه شيء. أكمله: {{link}}'),
 ('admissions.returned', 'en', '{{school_en}}: your application {{number}} needs something more. Complete it: {{link}}'),
 ('admissions.meeting', 'ar', '{{school}}: موعد لطلبك {{number}} يوم {{date}} الساعة {{time}}. التفاصيل: {{link}}'),
 ('admissions.meeting', 'en', '{{school_en}}: an appointment for application {{number}} on {{date}} at {{time}}. Details: {{link}}'),
 ('admissions.waitlisted', 'ar', '{{school}}: طلبك {{number}} في قائمة الانتظار، ونخبرك إن خلا مقعد. {{link}}'),
 ('admissions.waitlisted', 'en', '{{school_en}}: application {{number}} is on the waiting list. We will tell you if a seat opens. {{link}}'),
 ('admissions.accepted', 'ar', '{{school}}: قُبل طلبك {{number}}. أكّد المقعد قبل نهاية {{date}}: {{link}}'),
 ('admissions.accepted', 'en', '{{school_en}}: application {{number}} is accepted. Confirm the seat by {{date}}: {{link}}'),
 ('admissions.registered', 'ar', '{{school}}: اكتمل التسجيل للطلب {{number}}. ادخل تطبيق ولي الأمر بهذا الجوال.'),
 ('admissions.registered', 'en', '{{school_en}}: registration for application {{number}} is complete. Sign in to the guardian app with this mobile number.'),
 ('admissions.declined', 'ar', '{{school}}: صدر قرار في طلبك {{number}}: {{link}}'),
 ('admissions.declined', 'en', '{{school_en}}: there is a decision on application {{number}}: {{link}}')
) AS t (code, locale, body);
