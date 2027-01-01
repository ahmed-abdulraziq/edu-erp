-- الشريحة 1أ، المرحلة 4: رسائل الرسوم يطلبها منتج إدارة الطلاب (POST /notifications)، والنواة تعرف الوجهة واللغة وترسل.
-- الرابط معامل سري: يُرسل ولا يُحفظ في السجل. رسالة التطبيق (in_app) هي السجل نفسه، ويعرضها صندوق الرسائل في المرحلة 6.

CREATE INDEX message_request ON notify.message (tenant_id, source_product, idempotency_key);

INSERT INTO notify.template (tenant_id, code, channel, locale, subject, body)
SELECT NULL, t.code, 'sms'::notify.channel, t.locale, NULL, t.body || CASE WHEN t.cta IS NULL THEN '' ELSE ' ' || t.cta || ' {{link}}' END
FROM (VALUES
 ('fees.invoice_issued', 'ar', '{{school}}: صدرت الفاتورة {{number}} بمبلغ {{amount}} ر.س، وتستحق {{due_on}}.', 'التفاصيل والدفع:'),
 ('fees.invoice_issued', 'en', '{{school_en}}: invoice {{number}} for SAR {{amount}} was issued, due {{due_on}}.', 'View and pay:'),
 ('fees.reminder_before', 'ar', '{{school}}: تذكير، الفاتورة {{number}} تستحق {{due_on}}، والمتبقي {{amount}} ر.س.', 'للدفع:'),
 ('fees.reminder_before', 'en', '{{school_en}}: reminder, invoice {{number}} is due {{due_on}}. SAR {{amount}} remains.', 'Pay:'),
 ('fees.reminder_due', 'ar', '{{school}}: الفاتورة {{number}} تستحق اليوم، والمتبقي {{amount}} ر.س.', 'للدفع:'),
 ('fees.reminder_due', 'en', '{{school_en}}: invoice {{number}} is due today. SAR {{amount}} remains.', 'Pay:'),
 ('fees.reminder_overdue', 'ar', '{{school}}: مضى موعد الفاتورة {{number}} ({{due_on}})، والمتبقي {{amount}} ر.س.', 'للدفع:'),
 ('fees.reminder_overdue', 'en', '{{school_en}}: invoice {{number}} was due {{due_on}}. SAR {{amount}} remains.', 'Pay:'),
 ('fees.receipt', 'ar', '{{school}}: استلمنا {{amount}} ر.س. رقم الإيصال {{number}}.', NULL),
 ('fees.receipt', 'en', '{{school_en}}: we received SAR {{amount}}. Receipt {{number}}.', NULL)
) AS t (code, locale, body, cta);

INSERT INTO notify.template (tenant_id, code, channel, locale, subject, body)
SELECT NULL, t.code, 'in_app'::notify.channel, t.locale, t.subject, s.body
FROM (VALUES
 ('fees.invoice_issued', 'ar', 'فاتورة جديدة'), ('fees.invoice_issued', 'en', 'New invoice'),
 ('fees.reminder_before', 'ar', 'موعد سداد قريب'), ('fees.reminder_before', 'en', 'Payment due soon'),
 ('fees.reminder_due', 'ar', 'موعد السداد اليوم'), ('fees.reminder_due', 'en', 'Payment due today'),
 ('fees.reminder_overdue', 'ar', 'فاتورة متأخرة'), ('fees.reminder_overdue', 'en', 'Overdue invoice'),
 ('fees.receipt', 'ar', 'إيصال دفع'), ('fees.receipt', 'en', 'Payment receipt')
) AS t (code, locale, subject)
JOIN LATERAL (
    SELECT regexp_replace(m.body, ' (التفاصيل والدفع|View and pay|للدفع|Pay): \{\{link\}\}$', '') AS body
    FROM notify.template m WHERE m.tenant_id IS NULL AND m.code = t.code AND m.channel = 'sms' AND m.locale = t.locale
) s ON true;
