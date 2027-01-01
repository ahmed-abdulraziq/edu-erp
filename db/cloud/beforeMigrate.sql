-- استدعاء Flyway قبل كل ترحيل في القاعدة المُدارة (صورتا services/*/db/Dockerfile)، ويقابل db/bootstrap محليًا.
--
-- البنية بالكود (infra/tofu) تُنشئ القاعدتين ودور الترحيل وحده. أدوار الخدمات تُنشأ هنا بـ SQL، لأن كل مستخدم
-- تُنشئه واجهة Cloud SQL يُضاف إلى cloudsqlsuperuser (إنشاء أدوار وقواعد) ولا يمكن سحبه منه. كلمات المرور من
-- الخزنة عبر متغيرات Flyway (FLYWAY_PLACEHOLDERS_*)، وتُضبط في كل تشغيل، فتدويرها في الخزنة ثم ترحيل يكفي.
-- الأدوار على مستوى الخادم، فيكفي أي من القاعدتين، ويُعاد بلا أثر.
DO $$
DECLARE
    service record;
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'edu_app') THEN
        CREATE ROLE edu_app NOLOGIN NOSUPERUSER NOBYPASSRLS;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'edu_campus') THEN
        CREATE ROLE edu_campus NOLOGIN NOSUPERUSER NOBYPASSRLS;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'edu_ops') THEN
        CREATE ROLE edu_ops NOLOGIN NOSUPERUSER NOBYPASSRLS;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'edu_relay') THEN
        CREATE ROLE edu_relay NOLOGIN NOSUPERUSER NOBYPASSRLS;
    END IF;
    IF NOT pg_has_role('edu_ops', 'edu_app', 'MEMBER') THEN
        GRANT edu_app TO edu_ops;
    END IF;
    IF NOT pg_has_role('edu_campus', 'edu_app', 'MEMBER') THEN
        GRANT edu_app TO edu_campus;
    END IF;

    FOR service IN
        SELECT * FROM (VALUES
            ('edu_core_app', 'edu_app', '${core_app_password}'),
            ('edu_core_ops', 'edu_ops', '${core_ops_password}'),
            ('edu_core_relay', 'edu_relay', '${core_relay_password}'),
            ('edu_sis_app', 'edu_app', '${sis_app_password}'),
            ('edu_sis_relay', 'edu_relay', '${sis_relay_password}')) AS s(login, grp, password)
    LOOP
        IF length(service.password) < 32 THEN
            RAISE EXCEPTION 'password for % is missing or shorter than 32 characters', service.login;
        END IF;
        IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = service.login) THEN
            EXECUTE format('CREATE ROLE %I LOGIN NOSUPERUSER NOBYPASSRLS NOCREATEDB NOCREATEROLE PASSWORD %L',
                           service.login, service.password);
        ELSE
            EXECUTE format('ALTER ROLE %I WITH LOGIN PASSWORD %L', service.login, service.password);
        END IF;
        IF NOT pg_has_role(service.login, service.grp, 'MEMBER') THEN
            EXECUTE format('GRANT %I TO %I', service.grp, service.login);
        END IF;
    END LOOP;

    -- يتحول إليه طلب الموظف المقصور على فرع، ولا يُورث: بغير ذلك تسري سياسات الفرع على كل طلب
    IF NOT pg_has_role('edu_sis_app', 'edu_campus', 'SET') THEN
        GRANT edu_campus TO edu_sis_app WITH INHERIT FALSE, SET TRUE;
    END IF;

    -- عزل المستأجرين على RLS: لا يُرحَّل إن كان لأي دور خدمة ما يتجاوزه أو يوسّع صلاحياته
    IF EXISTS (SELECT 1 FROM pg_roles r
               WHERE r.rolname IN ('edu_core_app', 'edu_sis_app', 'edu_core_ops', 'edu_core_relay', 'edu_sis_relay',
                                   'edu_app', 'edu_ops', 'edu_relay', 'edu_campus')
                 AND (r.rolsuper OR r.rolbypassrls OR r.rolcreaterole OR r.rolcreatedb
                      OR EXISTS (SELECT 1 FROM pg_roles g WHERE g.rolname = 'cloudsqlsuperuser'
                                 AND pg_has_role(r.oid, g.oid, 'MEMBER')))) THEN
        RAISE EXCEPTION 'a service role can bypass row-level security or manage roles; tenant isolation would not hold';
    END IF;
END
$$;
