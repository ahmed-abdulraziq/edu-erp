-- دور التطبيق: يعمل به كل طلب، بلا BYPASSRLS، فتنطبق عليه سياسات المستأجر.
-- دور الدخول الفعلي (مثل edu_core_app) يُنشأ عند النشر عضوًا فيه (db/bootstrap).
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'edu_app') THEN
        CREATE ROLE edu_app NOLOGIN NOSUPERUSER NOBYPASSRLS;
    END IF;
END $$;

DO $$
DECLARE s text;
BEGIN
    FOREACH s IN ARRAY ARRAY['org', 'identity', 'commerce', 'sharing', 'notify', 'audit', 'platform'] LOOP
        EXECUTE format('GRANT USAGE ON SCHEMA %I TO edu_app', s);
        EXECUTE format('GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA %I TO edu_app', s);
        EXECUTE format('GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA %I TO edu_app', s);
        EXECUTE format('GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA %I TO edu_app', s);
    END LOOP;
END $$;

-- فوترة المنصة لدور التشغيل وحده (انظر V0011)
REVOKE ALL ON commerce.usage_snapshot, commerce.subscription_coverage, commerce.saas_invoice_line FROM edu_app;
-- التدقيق إلحاق فقط
REVOKE UPDATE, DELETE ON ALL TABLES IN SCHEMA audit FROM edu_app;
