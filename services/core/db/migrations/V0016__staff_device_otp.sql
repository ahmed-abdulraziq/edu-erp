-- التحقق المتعدد كما في أهداف الجودة (قرار 22 ديسمبر 2026):
-- الموظفون: رمز OTP برسالة عند الدخول من جهاز جديد.
-- مسؤولو المدارس وموظفو التشغيل: تطبيق مصادقة في كل دخول.

-- جهاز موثوق: بعد رمز رسالة صحيح يُعطى الجهاز رمزًا يحفظه، فلا يُطلب منه رمز في الدخول التالي.
-- يُخزَّن ملخّص الرمز وحده. وينتهي بعد 90 يومًا، أو يُبطل مع استعادة كلمة المرور.
CREATE TABLE identity.trusted_device (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    person_id        uuid NOT NULL REFERENCES identity.person(id),
    token_hash       bytea NOT NULL UNIQUE,
    created_at       timestamptz NOT NULL DEFAULT now(),
    last_used_at     timestamptz,
    expires_at       timestamptz NOT NULL,
    revoked_at       timestamptz
);
CREATE INDEX trusted_device_person_idx ON identity.trusted_device (person_id);

-- تحدي الموظف مربوط بشخصه، وتحدي ولي الأمر بلا شخص (يُعرف الشخص من الرقم بعد التحقق)؛
-- فلا يُستهلك أحدهما بمنحة الآخر.
ALTER TABLE identity.otp_challenge ADD COLUMN person_id uuid REFERENCES identity.person(id);

-- من يلزمه تطبيق المصادقة: موظف تشغيل، أو صاحب دور مسؤول المدرسة أو ملف مسؤول الحساب في أي مدرسة.
-- يُسأل قبل معرفة المدرسة، فيقرأ عبر المستأجرين مثل profiles_of_person، ولا يعيد إلا نعم أو لا.
CREATE FUNCTION identity.requires_authenticator(p_person uuid)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT EXISTS (SELECT 1 FROM identity.platform_operator o WHERE o.person_id = p_person AND o.revoked_at IS NULL)
        OR EXISTS (SELECT 1 FROM identity.profile p
                   WHERE p.person_id = p_person AND p.kind = 'customer_admin' AND p.status IN ('invited', 'active'))
        OR EXISTS (SELECT 1 FROM identity.profile p
                   JOIN identity.role_assignment ra ON ra.profile_id = p.id AND ra.tenant_id = p.tenant_id
                   JOIN identity.role r ON r.id = ra.role_id
                   WHERE p.person_id = p_person AND p.status IN ('invited', 'active')
                     AND r.code = 'school_admin' AND (ra.valid_to IS NULL OR ra.valid_to > now()))
$$;
REVOKE ALL ON FUNCTION identity.requires_authenticator(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION identity.requires_authenticator(uuid) TO edu_app;

GRANT SELECT, INSERT, UPDATE ON identity.trusted_device TO edu_app;
