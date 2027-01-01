-- دور التطبيق: يعمل به كل طلب، بلا BYPASSRLS، فتنطبق عليه سياسات المستأجر.
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'edu_app') THEN
        CREATE ROLE edu_app NOLOGIN NOSUPERUSER NOBYPASSRLS;
    END IF;
END $$;

DO $$
DECLARE s text;
BEGIN
    FOREACH s IN ARRAY ARRAY['ref', 'academic', 'student', 'attendance', 'fees', 'einvoice', 'assessment', 'family', 'platform'] LOOP
        EXECUTE format('GRANT USAGE ON SCHEMA %I TO edu_app', s);
        EXECUTE format('GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA %I TO edu_app', s);
        EXECUTE format('GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA %I TO edu_app', s);
        EXECUTE format('GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA %I TO edu_app', s);
    END LOOP;
END $$;
