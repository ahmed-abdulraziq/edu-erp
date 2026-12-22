-- المرحلة 3 من الأساس: مفتاح التوجيه في الـ Outbox، ودور الناقل.

-- الجدول فارغ: لم يُنشر حدث قبل هذه المرحلة.
ALTER TABLE platform.outbox ADD COLUMN routing_key text NOT NULL;

-- دور الناقل: يقرأ الـ Outbox ويعلّم المنشور، ولا شيء غيره، بلا BYPASSRLS. دور الدخول (edu_sis_relay) من db/bootstrap.
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'edu_relay') THEN
        CREATE ROLE edu_relay NOLOGIN NOSUPERUSER NOBYPASSRLS;
    END IF;
END $$;
GRANT USAGE ON SCHEMA platform TO edu_relay;
GRANT SELECT, UPDATE (published_at) ON platform.outbox TO edu_relay;
CREATE POLICY relay_reads_all ON platform.outbox FOR ALL TO edu_relay USING (true);
