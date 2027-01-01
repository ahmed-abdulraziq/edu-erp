-- الشريحة 1ب، المرحلة 4: رسائل المدرسة، وعدّ الرسائل النصية من الباقة، وتفضيلات ولي الأمر.

-- sms_parts: ما يُحسب من الباقة، لأن شركات الاتصالات تحسب النص الطويل أجزاء. وما أُرسل قبل هذا الإصدار يُحسب جزءًا واحدًا.
-- quiet: أوقف صاحبه هذا النوع، فيبقى في صندوقه بلا تنبيه ولا عدّ.
ALTER TABLE notify.message
    ADD COLUMN sms_parts smallint CHECK (sms_parts > 0),
    ADD COLUMN quiet boolean NOT NULL DEFAULT false,
    ADD CONSTRAINT sms_parts_of_sms CHECK (sms_parts IS NULL OR channel = 'sms');

DROP INDEX notify.message_unread_idx;
CREATE INDEX message_unread_idx ON notify.message (tenant_id, recipient_profile_id) WHERE channel = 'in_app' AND read_at IS NULL AND NOT quiet;
CREATE INDEX message_sms_sent ON notify.message (tenant_id, sent_at) INCLUDE (sms_parts, template_code) WHERE channel = 'sms' AND status IN ('sent', 'delivered');

-- الصف الموجود يعني اختيارًا؛ وما لا صف له يصل. إشعار التطبيق (in_app) يشمل التنبيه الفوري.
ALTER TABLE notify.preference ADD CONSTRAINT preference_choices CHECK (
    category IN ('attendance', 'fees', 'results', 'documents', 'messages') AND channel IN ('in_app', 'sms')
    AND (enabled OR channel = 'sms' OR category NOT IN ('attendance', 'fees')));

-- سعر الزيادة مع خطته، لا في الشيفرة: ريال قبل الضريبة لكل وحدة فوق الحد.
ALTER TABLE commerce.plan_feature ADD COLUMN overage_unit_price numeric(10, 4) CHECK (overage_unit_price > 0);
UPDATE commerce.plan_feature SET overage_unit_price = 0.12 WHERE feature_code = 'sis.sms_messages';

INSERT INTO identity.permission (code, product, description) VALUES
 ('sis.messages.read', 'sis', '{"ar":"عرض رسائل المدرسة وإعلاناتها ومن وصلته","en":"View school messages, announcements and who received them"}'),
 ('sis.messages.send', 'sis', '{"ar":"إرسال رسائل المدرسة ونشر إعلاناتها","en":"Send school messages and post announcements"}');

INSERT INTO identity.role_permission (role_id, permission_code)
SELECT r.id, p.code
FROM identity.role r
JOIN (VALUES
    ('school_admin', 'sis.messages.read'), ('school_admin', 'sis.messages.send'),
    ('deputy', 'sis.messages.read'), ('deputy', 'sis.messages.send'),
    ('registrar', 'sis.messages.read'), ('registrar', 'sis.messages.send')
) AS m (role_code, perm) ON m.role_code = r.code AND r.tenant_id IS NULL
JOIN identity.permission p ON p.code = m.perm;

-- النص كما كتبته المدرسة. الرسالة النصية بلا العنوان، واسم المدرسة في أولها.
INSERT INTO notify.template (tenant_id, code, channel, locale, subject, body)
SELECT NULL, 'messages.school', t.channel::notify.channel, t.locale, t.subject, t.body
FROM (VALUES
 ('in_app', 'ar', '{{title}}', '{{text}}'),
 ('in_app', 'en', '{{title_en}}', '{{text_en}}'),
 ('push', 'ar', '{{school}}: {{title}}', '{{text}}'),
 ('push', 'en', '{{school_en}}: {{title_en}}', '{{text_en}}'),
 ('sms', 'ar', NULL, '{{school}}: {{text}}'),
 ('sms', 'en', NULL, '{{school_en}}: {{text_en}}')
) AS t (channel, locale, subject, body);
