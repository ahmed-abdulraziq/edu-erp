-- الشريحة 1ب، المرحلة 6: رسائل الاشتراك، وما احتاجه محرك الفوترة بعد 0034.

-- سطر ألغاه إشعار دائن كامل لا يمنع فوترة الفترة نفسها من جديد (إلغاء التجديد ثم العودة عنه).
ALTER TABLE commerce.saas_invoice_line ADD COLUMN voided boolean NOT NULL DEFAULT false;
DROP INDEX commerce.invoice_line_no_double_billing;
CREATE UNIQUE INDEX invoice_line_no_double_billing ON commerce.saas_invoice_line
    (subscription_id, COALESCE(tenant_id, '00000000-0000-0000-0000-000000000000'), service_start) WHERE kind = 'recurring' AND NOT voided;

CREATE OR REPLACE FUNCTION commerce.guard_invoice_line() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE v_invoice uuid := CASE WHEN TG_OP = 'INSERT' THEN NEW.invoice_id ELSE OLD.invoice_id END;
BEGIN
    IF (SELECT status <> 'draft' FROM commerce.saas_invoice WHERE id = v_invoice)
        AND NOT (TG_OP = 'UPDATE' AND to_jsonb(NEW) - 'voided' = to_jsonb(OLD) - 'voided'
                 AND EXISTS (SELECT 1 FROM commerce.saas_invoice i WHERE i.id = v_invoice AND i.credited_amount = i.subtotal_amount + i.tax_amount)) THEN
        RAISE EXCEPTION 'lines of an issued invoice do not change';
    END IF;
    RETURN COALESCE(NEW, OLD);
END $$;

-- الرسالة تُحفظ مع خطوتها ثم تُرسل: عطل بينهما لا يضيّعها ولا يكررها.
ALTER TABLE commerce.collection_step ADD COLUMN params jsonb;
CREATE INDEX collection_step_unsent ON commerce.collection_step (id) WHERE outcome = 'queued';

-- وقت الخطوة وقت الحالة، لا وقت القاعدة: المحرك يعمل ليوم بعينه.
CREATE INDEX subscription_history_sub ON commerce.subscription_state_history (subscription_id, id);

INSERT INTO notify.template (tenant_id, code, channel, locale, subject, body)
SELECT NULL, t.code, t.channel::notify.channel, t.locale, t.subject, t.body
FROM (VALUES
 -- فاتورة جديدة اعتمدتها الهيئة
 ('billing.invoice', 'email',  'ar', 'فاتورة اشتراك {{school}} رقم {{number}}', E'صدرت فاتورة اشتراك {{school}} رقم {{number}} بمبلغ {{amount}} ر.س شاملًا الضريبة، وتستحق في {{due}}.\n\nالدفع برقم سداد أو بطاقة، وتنزيل الفاتورة الضريبية:\n{{url}}'),
 ('billing.invoice', 'email',  'en', 'Subscription invoice {{number}} for {{school_en}}', E'The subscription invoice {{number}} for {{school_en}} is ready: SAR {{amount}} including VAT, due on {{due}}.\n\nPay by SADAD or card, and download the tax invoice:\n{{url}}'),
 ('billing.invoice', 'in_app', 'ar', 'فاتورة اشتراك جديدة', 'فاتورة رقم {{number}} بمبلغ {{amount}} ر.س، تستحق في {{due}}.'),
 ('billing.invoice', 'in_app', 'en', 'New subscription invoice', 'Invoice {{number}}: SAR {{amount}}, due on {{due}}.'),
 -- قبل الاستحقاق
 ('billing.due_soon', 'email',  'ar', 'فاتورة اشتراك {{school}} تستحق في {{due}}', E'بقي على فواتير اشتراك {{school}} {{amount}} ر.س، وتستحق في {{due}}.\n\n{{url}}'),
 ('billing.due_soon', 'email',  'en', 'The {{school_en}} subscription is due on {{due}}', E'SAR {{amount}} is due on {{due}} for the {{school_en}} subscription.\n\n{{url}}'),
 ('billing.due_soon', 'in_app', 'ar', 'فاتورة الاشتراك تستحق قريبًا', '{{amount}} ر.س تستحق في {{due}}.'),
 ('billing.due_soon', 'in_app', 'en', 'Subscription payment due soon', 'SAR {{amount}} is due on {{due}}.'),
 -- كل يوم في السماح
 ('billing.overdue', 'email',  'ar', 'اشتراك {{school}} متأخر السداد', E'فات موعد {{amount}} ر.س من اشتراك {{school}}. النظام يعمل كاملًا حتى {{until}}، وبعدها يصير للقراءة فقط: لا حضور ولا درجات ولا فواتير جديدة.\n\nالدفع يعيد كل شيء في الحال:\n{{url}}'),
 ('billing.overdue', 'email',  'en', 'The {{school_en}} subscription is overdue', E'SAR {{amount}} of the {{school_en}} subscription is overdue. Everything keeps working until {{until}}; after that the system becomes read-only: no attendance, grades or new invoices.\n\nPaying restores it at once:\n{{url}}'),
 ('billing.overdue', 'in_app', 'ar', 'اشتراك المدرسة متأخر السداد', '{{amount}} ر.س متأخرة. يصير النظام للقراءة فقط في {{until}}.'),
 ('billing.overdue', 'in_app', 'en', 'School subscription overdue', 'SAR {{amount}} is overdue. The system becomes read-only on {{until}}.'),
 -- قراءة فقط
 ('billing.read_only', 'email',  'ar', 'اشتراك {{school}} للقراءة فقط', E'صار نظام {{school}} للقراءة فقط: العرض والتصدير متاحان، ولا إدخال جديد. إن لم يُجدَّد الاشتراك حتى {{until}} يُعلَّق الدخول إلا لمالك الحساب.\n\n{{url}}'),
 ('billing.read_only', 'email',  'en', 'The {{school_en}} subscription is read-only', E'The {{school_en}} system is now read-only: you can view and export, but not enter anything new. Without renewal by {{until}}, sign-in is suspended for everyone but the account owner.\n\n{{url}}'),
 ('billing.read_only', 'in_app', 'ar', 'النظام للقراءة فقط', 'لا إدخال جديد حتى يُجدَّد الاشتراك. يُعلَّق الدخول في {{until}}.'),
 ('billing.read_only', 'in_app', 'en', 'The system is read-only', 'Nothing new can be entered until the subscription is renewed. Sign-in is suspended on {{until}}.'),
 ('billing.read_only', 'sms',    'ar', NULL, 'اشتراك {{school}} للقراءة فقط الآن. يُعلَّق الدخول في {{until}} ما لم يُجدَّد: {{url}}'),
 ('billing.read_only', 'sms',    'en', NULL, 'The {{school_en}} subscription is read-only. Sign-in is suspended on {{until}} unless renewed: {{url}}'),
 -- تعليق
 ('billing.suspended', 'email',  'ar', 'عُلّق اشتراك {{school}}', E'عُلّق اشتراك {{school}}. لا يدخل إلا مالك الحساب: للدفع أو لتصدير بيانات المدرسة. إن بقي كذلك حتى {{until}} يُنهى الاشتراك، ثم تُحفظ البيانات {{days}} يومًا وتُحذف.\n\n{{url}}'),
 ('billing.suspended', 'email',  'en', 'The {{school_en}} subscription is suspended', E'The {{school_en}} subscription is suspended. Only the account owner can sign in, to pay or to export the school data. If nothing changes by {{until}}, the subscription ends; the data is then kept for {{days}} days and deleted.\n\n{{url}}'),
 ('billing.suspended', 'in_app', 'ar', 'عُلّق اشتراك المدرسة', 'الدخول لمالك الحساب وحده: للدفع أو التصدير. ينتهي الاشتراك في {{until}}.'),
 ('billing.suspended', 'in_app', 'en', 'School subscription suspended', 'Only the account owner can sign in, to pay or export. The subscription ends on {{until}}.'),
 ('billing.suspended', 'sms',    'ar', NULL, 'عُلّق اشتراك {{school}}. الدخول لمالك الحساب للدفع أو تصدير البيانات: {{url}}'),
 ('billing.suspended', 'sms',    'en', NULL, 'The {{school_en}} subscription is suspended. The account owner can still pay or export the data: {{url}}'),
 -- إنهاء، ثم اقتراب الحذف
 ('billing.ended', 'email',  'ar', 'انتهى اشتراك {{school}}', E'انتهى اشتراك {{school}}. بياناتها محفوظة حتى {{until}}، ثم تُحذف نهائيًا إلا الفواتير الضريبية التي يلزم النظام بحفظها. نزّل نسخة كاملة قبل ذلك:\n{{url}}'),
 ('billing.ended', 'email',  'en', 'The {{school_en}} subscription has ended', E'The {{school_en}} subscription has ended. Its data is kept until {{until}}, then permanently deleted, except the tax invoices that the law requires us to keep. Download a full copy before then:\n{{url}}'),
 ('billing.ended', 'in_app', 'ar', 'انتهى اشتراك المدرسة', 'البيانات محفوظة حتى {{until}}. نزّل نسخة كاملة قبل ذلك.'),
 ('billing.ended', 'in_app', 'en', 'School subscription ended', 'The data is kept until {{until}}. Download a full copy before then.'),
 ('billing.ended', 'sms',    'ar', NULL, 'انتهى اشتراك {{school}}. تُحذف بياناتها بعد {{until}}. نزّل نسختك: {{url}}'),
 ('billing.ended', 'sms',    'en', NULL, 'The {{school_en}} subscription has ended. Its data is deleted after {{until}}. Download your copy: {{url}}'),
 -- عاد
 ('billing.active', 'email',  'ar', 'عاد اشتراك {{school}} كاملًا', E'وصل السداد، وعاد نظام {{school}} يعمل كاملًا. شكرًا لكم.\n\n{{url}}'),
 ('billing.active', 'email',  'en', 'The {{school_en}} subscription is active again', E'Your payment arrived and the {{school_en}} system is fully working again. Thank you.\n\n{{url}}'),
 ('billing.active', 'in_app', 'ar', 'عاد الاشتراك كاملًا', 'وصل السداد، والنظام يعمل كاملًا.'),
 ('billing.active', 'in_app', 'en', 'Subscription active again', 'Your payment arrived and everything works again.'),
 -- وصل مال
 ('billing.paid', 'email',  'ar', 'وصل سداد فاتورة {{number}}', E'وصلنا {{amount}} ر.س عن فاتورة اشتراك {{school}} رقم {{number}}. شكرًا لكم.\n\n{{url}}'),
 ('billing.paid', 'email',  'en', 'Payment received for invoice {{number}}', E'We received SAR {{amount}} for invoice {{number}} of the {{school_en}} subscription. Thank you.\n\n{{url}}'),
 ('billing.paid', 'in_app', 'ar', 'وصل سداد الاشتراك', '{{amount}} ر.س عن فاتورة {{number}}.'),
 ('billing.paid', 'in_app', 'en', 'Subscription payment received', 'SAR {{amount}} for invoice {{number}}.'),
 -- البطاقة المحفوظة رُفضت
 ('billing.charge_failed', 'email',  'ar', 'تعذر السحب من البطاقة المنتهية بـ {{card}}', E'لم يُقبل سحب {{amount}} ر.س من البطاقة المنتهية بـ {{card}} لاشتراك {{school}}. ادفع ببطاقة أخرى أو برقم سداد:\n{{url}}'),
 ('billing.charge_failed', 'email',  'en', 'The card ending in {{card}} was declined', E'Charging SAR {{amount}} to the card ending in {{card}} for the {{school_en}} subscription was declined. Pay with another card or by SADAD:\n{{url}}'),
 ('billing.charge_failed', 'in_app', 'ar', 'تعذر السحب من البطاقة', 'لم يُقبل سحب {{amount}} ر.س من البطاقة المنتهية بـ {{card}}.'),
 ('billing.charge_failed', 'in_app', 'en', 'Card declined', 'SAR {{amount}} could not be charged to the card ending in {{card}}.'),
 -- عرض التجديد، والتجربة التي تنتهي
 ('billing.renewal_offer', 'email',  'ar', 'تجديد اشتراك {{school}} في {{until}}', E'يتجدد اشتراك {{school}} في {{until}} لعدد {{students}} طالب، بمبلغ {{amount}} ر.س قبل الضريبة. لتغيير الخطة أو العدد أو إيقاف التجديد:\n{{url}}'),
 ('billing.renewal_offer', 'email',  'en', 'The {{school_en}} subscription renews on {{until}}', E'The {{school_en}} subscription renews on {{until}} for {{students}} students: SAR {{amount}} before VAT. To change the plan or the number, or to stop renewing:\n{{url}}'),
 ('billing.renewal_offer', 'in_app', 'ar', 'تجديد الاشتراك في {{until}}', '{{students}} طالب، {{amount}} ر.س قبل الضريبة.'),
 ('billing.renewal_offer', 'in_app', 'en', 'Subscription renews on {{until}}', '{{students}} students, SAR {{amount}} before VAT.'),
 ('billing.trial_ending', 'email',  'ar', 'تنتهي تجربة {{school}} في {{until}}', E'تنتهي الفترة التجريبية لمدرسة {{school}} في {{until}}، ثم يصير النظام للقراءة فقط حتى الاشتراك. ما أدخلتموه يبقى كما هو.\n\n{{url}}'),
 ('billing.trial_ending', 'email',  'en', 'The {{school_en}} trial ends on {{until}}', E'The {{school_en}} trial ends on {{until}}; after that the system is read-only until you subscribe. Everything you entered stays.\n\n{{url}}'),
 ('billing.trial_ending', 'in_app', 'ar', 'تنتهي التجربة في {{until}}', 'بعدها يصير النظام للقراءة فقط حتى الاشتراك.'),
 ('billing.trial_ending', 'in_app', 'en', 'Your trial ends on {{until}}', 'After that the system is read-only until you subscribe.')
) AS t (code, channel, locale, subject, body);

-- رسالة عن فاتورة بعينها لا تمنع مثلها عن فاتورة أخرى في اليوم نفسه
DROP INDEX commerce.collection_step_once;
CREATE UNIQUE INDEX collection_step_once ON commerce.collection_step
    (subscription_id, template, day, COALESCE(invoice_id, '00000000-0000-0000-0000-000000000000')) WHERE template IS NOT NULL;
