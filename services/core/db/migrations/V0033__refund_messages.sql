-- الشريحة 1ب، المرحلة 5: رسالة ولي الأمر حين يُرد له مبلغ. إشعار الجوال بلا مبلغ، كغيره من إشعارات الرسوم.
INSERT INTO notify.template (tenant_id, code, channel, locale, subject, body)
SELECT NULL, 'fees.refund', t.channel::notify.channel, t.locale, t.subject, t.body
FROM (VALUES
 ('sms',    'ar', NULL,            '{{school}}: رددنا إليك {{amount}} ر.س. رقم السند {{number}}.'),
 ('sms',    'en', NULL,            '{{school_en}}: we refunded you SAR {{amount}}. Voucher {{number}}.'),
 ('in_app', 'ar', 'رد مبلغ',       'رددنا إليك {{amount}} ر.س. رقم السند {{number}}.'),
 ('in_app', 'en', 'Refund',        'We refunded you SAR {{amount}}. Voucher {{number}}.'),
 ('push',   'ar', '{{school}}',    'رددنا إليك مبلغًا. التفاصيل في التطبيق.'),
 ('push',   'en', '{{school_en}}', 'We sent you a refund. See the app for details.')
) AS t (channel, locale, subject, body);
