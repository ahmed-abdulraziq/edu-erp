-- المرحلة 3: إرسال الإشعارات فعليًا، وسجل الإرسال.
--
-- رسائل الدخول (رمز التحقق، واستعادة كلمة المرور) تخص الشخص لا مدرسة بعينها، وقد لا يُعرف صاحبها
-- (رمز ولي الأمر يُطلب برقم الجوال). فالسجل يقبل مستأجرًا فارغًا وشخصًا فارغًا لهذه الرسائل.
-- السجل لا يحفظ الأسرار: الرموز والروابط تُحجب قبل الحفظ، والوجهة تُحفظ مخفاة.

ALTER TABLE notify.message
    ALTER COLUMN tenant_id DROP NOT NULL,
    ALTER COLUMN recipient_person_id DROP NOT NULL,
    ADD COLUMN locale text NOT NULL DEFAULT 'ar',
    ADD COLUMN recipient_hint text NOT NULL DEFAULT '',
    ADD COLUMN template_version integer,
    ADD COLUMN error text;
ALTER TABLE notify.message ALTER COLUMN locale DROP DEFAULT, ALTER COLUMN recipient_hint DROP DEFAULT;

-- رسائل النظام (بلا مستأجر): يكتبها التطبيق ولا يقرؤها؛ يقرؤها دور التشغيل وحده.
-- (لا UPDATE: تُكتب بحالتها النهائية بعد محاولة الإرسال.)
CREATE POLICY system_messages_insert ON notify.message FOR INSERT TO edu_app
    WITH CHECK (tenant_id IS NULL);
CREATE POLICY system_messages_ops ON notify.message FOR SELECT TO edu_ops
    USING (tenant_id IS NULL);

GRANT SELECT, INSERT, UPDATE ON notify.message TO edu_app;
GRANT SELECT ON notify.template TO edu_app;

-- قوالب النظام بالعربية والإنجليزية. المعاملات بين {{ }}.
INSERT INTO notify.template (tenant_id, code, channel, locale, subject, body) VALUES
(NULL, 'auth.otp', 'sms', 'ar', NULL,
 'رمز التحقق: {{code}}. صالح 5 دقائق. لا تشاركه مع أحد.'),
(NULL, 'auth.otp', 'sms', 'en', NULL,
 'Your verification code is {{code}}. It expires in 5 minutes. Do not share it.'),
(NULL, 'auth.invitation', 'email', 'ar', 'دعوة للانضمام',
 E'مرحبًا،\n\nدُعيت للانضمام إلى حساب مدرستك. لإكمال التسجيل افتح الرابط التالي خلال 7 أيام:\n{{link}}\n\nإن لم تتوقع هذه الدعوة فتجاهل الرسالة.'),
(NULL, 'auth.invitation', 'email', 'en', 'You are invited',
 E'Hello,\n\nYou have been invited to join your school''s account. To finish signing up, open this link within 7 days:\n{{link}}\n\nIf you did not expect this invitation, ignore this message.'),
(NULL, 'auth.password_reset', 'email', 'ar', 'استعادة كلمة المرور',
 E'طُلبت استعادة كلمة المرور لحسابك. افتح الرابط التالي خلال 30 دقيقة:\n{{link}}\n\nإن لم تطلب ذلك فتجاهل الرسالة، ولن تتغير كلمة المرور.'),
(NULL, 'auth.password_reset', 'email', 'en', 'Reset your password',
 E'A password reset was requested for your account. Open this link within 30 minutes:\n{{link}}\n\nIf you did not ask for this, ignore this message; your password will not change.'),
(NULL, 'auth.password_reset', 'sms', 'ar', NULL,
 'لاستعادة كلمة المرور افتح الرابط خلال 30 دقيقة: {{link}}'),
(NULL, 'auth.password_reset', 'sms', 'en', NULL,
 'To reset your password, open this link within 30 minutes: {{link}}'),
(NULL, 'guardian.welcome', 'sms', 'ar', NULL,
 'أضافتك مدرسة أبنائك وليَّ أمر. حمّل التطبيق وادخل برقم جوالك.'),
(NULL, 'guardian.welcome', 'sms', 'en', NULL,
 'Your children''s school added you as a guardian. Download the app and sign in with your mobile number.');
