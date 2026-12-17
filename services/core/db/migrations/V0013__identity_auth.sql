-- المرحلة 2 من الأساس: جداول الدخول التي لم تكن في نموذج النواة 0.4.
-- (رموز OpenIddict نفسها في V0014.)

-- موظفو التشغيل (اللوحة الداخلية): ليسوا ملفات في مستأجر، فلا يصلحون في identity.profile.
CREATE TABLE identity.platform_operator (
    person_id        uuid PRIMARY KEY REFERENCES identity.person(id),
    granted_at       timestamptz NOT NULL DEFAULT now(),
    granted_by       uuid REFERENCES identity.person(id),
    revoked_at       timestamptz
);

-- دعوة ملف في مستأجر: يعيّن بها المدعو كلمة المرور ويوثّق بريده.
-- الرمز المرسل = معرّف المستأجر + سر عشوائي؛ يُخزَّن ملخّص السر وحده.
CREATE TABLE identity.invitation (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid NOT NULL REFERENCES org.tenant(id),
    profile_id       uuid NOT NULL,
    identifier_id    uuid NOT NULL REFERENCES identity.person_identifier(id),
    token_hash       bytea NOT NULL UNIQUE,
    expires_at       timestamptz NOT NULL,
    accepted_at      timestamptz,
    revoked_at       timestamptz,
    created_by       uuid REFERENCES identity.person(id),
    created_at       timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (tenant_id, profile_id) REFERENCES identity.profile(tenant_id, id)
);
ALTER TABLE identity.invitation ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON identity.invitation
    USING (tenant_id = platform.current_tenant());

-- استعادة كلمة المرور: على مستوى الشخص، لا المستأجر.
CREATE TABLE identity.password_reset (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    person_id        uuid NOT NULL REFERENCES identity.person(id),
    token_hash       bytea NOT NULL UNIQUE,
    expires_at       timestamptz NOT NULL,
    used_at          timestamptz,
    created_at       timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX password_reset_person_idx ON identity.password_reset (person_id);

-- رمز الدخول المؤقت (OTP) لولي الأمر برقم الجوال.
CREATE TABLE identity.otp_challenge (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    phone            citext NOT NULL,          -- E.164
    code_hash        bytea NOT NULL,
    expires_at       timestamptz NOT NULL,
    attempts         smallint NOT NULL DEFAULT 0,
    consumed_at      timestamptz,
    created_at       timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX otp_challenge_phone_idx ON identity.otp_challenge (phone, created_at DESC);

-- حدود المحاولات: مفتاح ملخَّص (لا يُخزَّن البريد أو الجوال نصًا هنا)، ونافذة، وحظر مؤقت.
CREATE TABLE identity.throttle (
    key_hash         bytea PRIMARY KEY,
    hits             integer NOT NULL,
    window_started_at timestamptz NOT NULL,
    blocked_until    timestamptz
);

-- مفاتيح ASP.NET Core Data Protection (تذاكر التحقق المتعدد، وتشفير أسرار تطبيق المصادقة)،
-- مشتركة بين نسخ الخدمة. تنتقل إلى خزنة المفاتيح مع النشر (المرحلة 5).
CREATE TABLE identity.data_protection_key (
    id               integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    friendly_name    text,
    xml              text NOT NULL,
    created_at       timestamptz NOT NULL DEFAULT now()
);

-- ملفات الشخص في كل المستأجرين، لاختيار الملف عند الدخول وتبديل المدرسة.
-- الدخول يسبق معرفة المستأجر، وidentity.profile مقيّد بالمستأجر؛ فهذه الدالة وحدها
-- تقرأ عبر المستأجرين، ولا تعيد إلا ملفات الشخص المعطى.
CREATE FUNCTION identity.profiles_of_person(p_person uuid)
RETURNS TABLE (profile_id uuid, tenant_id uuid, kind identity.profile_kind,
               status identity.profile_status, organization_name jsonb)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT p.id, p.tenant_id, p.kind, p.status, o.name
    FROM identity.profile p
    JOIN org.tenant t ON t.id = p.tenant_id
    JOIN org.organization o ON o.id = t.organization_id
    WHERE p.person_id = p_person
      AND (p.valid_to IS NULL OR p.valid_to > current_date)
    ORDER BY p.created_at, p.id
$$;
REVOKE ALL ON FUNCTION identity.profiles_of_person(uuid) FROM PUBLIC;

-- مفاتيح منع التكرار لواجهات الخدمات (Idempotency-Key)، تُحفظ 24 ساعة.
CREATE TABLE platform.idempotency (
    client_id        text NOT NULL,
    key              text NOT NULL,
    request_hash     bytea NOT NULL,
    status_code      smallint NOT NULL,
    response         jsonb NOT NULL,
    created_at       timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (client_id, key)
);

-- التدقيق: أقسام 2027، وقسم احتياطي حتى لا تفشل كتابة سطر لشهر لم يُنشأ قسمه.
DO $$
DECLARE m date := '2027-01-01';
BEGIN
    WHILE m < '2028-01-01' LOOP
        EXECUTE format('CREATE TABLE audit.%I PARTITION OF audit.event FOR VALUES FROM (%L) TO (%L)',
                       'event_' || to_char(m, 'YYYY_MM'), m, (m + interval '1 month')::date);
        m := (m + interval '1 month')::date;
    END LOOP;
END $$;
CREATE TABLE audit.event_default PARTITION OF audit.event DEFAULT;

-- صلاحيات دور التطبيق على الجداول الجديدة
GRANT SELECT, INSERT, UPDATE, DELETE ON identity.platform_operator, identity.invitation,
    identity.password_reset, identity.otp_challenge, identity.throttle, platform.idempotency TO edu_app;
GRANT SELECT, INSERT ON identity.data_protection_key TO edu_app;
GRANT EXECUTE ON FUNCTION identity.profiles_of_person(uuid) TO edu_app;
GRANT INSERT, SELECT ON ALL TABLES IN SCHEMA audit TO edu_app;

-- دور التشغيل: صلاحيات التطبيق نفسها وفوترة المنصة، وبلا BYPASSRLS؛
-- فكل عملية تشغيل على مدرسة تضبط مستأجرها صراحة. دور الدخول (edu_core_ops) من db/bootstrap.
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'edu_ops') THEN
        CREATE ROLE edu_ops NOLOGIN NOSUPERUSER NOBYPASSRLS IN ROLE edu_app;
    END IF;
END $$;
GRANT SELECT, INSERT, UPDATE, DELETE
    ON commerce.usage_snapshot, commerce.subscription_coverage, commerce.saas_invoice_line TO edu_ops;
