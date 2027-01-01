-- المرحلة 9 من 1ب: البحث في سجل التدقيق وتصديره، وحفظه ثلاث سنوات ثم حذف الشهر الأقدم كاملًا.

-- 1) رقم السجل كما يعرفه الناس ---------------------------------------------
ALTER TABLE audit.event ADD COLUMN resource_label text CHECK (length(resource_label) <= 60);
COMMENT ON COLUMN audit.event.resource_label IS 'رقم الطالب أو الفاتورة وقت الحدث. لا اسم شخص: السطر يبقى بعد حذف بياناته';

-- 2) من يقرأ ماذا ----------------------------------------------------------
-- المدرسة: ما جرى على بياناتها، وما عمله موظفوها، ومحاولات دخولهم الفاشلة (لا مدرسة لها لأن الداخل لم يُعرف بعد).
-- فريقنا: السجل كله. والكتابة إلحاق كما كانت. والأقسام لا تُقرأ وحدها فتتخطى السياسة.
ALTER TABLE audit.event ENABLE ROW LEVEL SECURITY;
CREATE POLICY append ON audit.event FOR INSERT TO edu_app WITH CHECK (true);
CREATE POLICY own_school ON audit.event FOR SELECT TO edu_app USING (
    data_tenant_id = platform.current_tenant() OR acting_tenant_id = platform.current_tenant()
    OR (data_tenant_id IS NULL AND acting_tenant_id IS NULL AND category = 'security' AND platform.current_tenant() IS NOT NULL
        AND EXISTS (SELECT 1 FROM identity.profile p WHERE p.person_id = actor_person_id AND p.tenant_id = platform.current_tenant() AND p.kind IN ('staff', 'teacher', 'group_staff'))));
CREATE POLICY operations ON audit.event FOR SELECT TO edu_ops USING (true);
DO $$
DECLARE v_part regclass;
BEGIN
    FOR v_part IN SELECT inhrelid::regclass FROM pg_inherits WHERE inhparent = 'audit.event'::regclass LOOP
        EXECUTE format('REVOKE ALL ON %s FROM edu_app, edu_ops', v_part);
    END LOOP;
END $$;

CREATE INDEX audit_event_acting_idx ON audit.event (acting_tenant_id, occurred_at) WHERE acting_tenant_id IS DISTINCT FROM data_tenant_id;
CREATE INDEX audit_event_actor_idx ON audit.event (actor_person_id, occurred_at);
CREATE INDEX audit_event_resource_idx ON audit.event (data_tenant_id, resource_id, occurred_at);
CREATE INDEX audit_event_label_idx ON audit.event (data_tenant_id, resource_label, occurred_at) WHERE resource_label IS NOT NULL;
CREATE INDEX audit_event_time_idx ON audit.event (occurred_at);

-- 3) من هو الفاعل ----------------------------------------------------------
-- موظف المجموعة في مستأجر آخر، وموظف منصتنا بلا مدرسة: المدرسة تعرف أن الفاعل منا أو من مجموعتها، واسم موظف المجموعة.
-- لا يُجاب إلا عن فاعل في سطر تراه المدرسة، فلا تصير الدالة بابًا لأسماء الناس.
CREATE FUNCTION audit.actors(p_people uuid[], p_profiles uuid[]) RETURNS TABLE (person_id uuid, profile_id uuid, kind text, name jsonb, organization jsonb)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT a.person, a.profile,
           CASE WHEN pr.id IS NOT NULL THEN pr.kind::text WHEN op.person_id IS NOT NULL THEN 'platform' ELSE 'person' END,
           CASE WHEN pr.id IS NOT NULL THEN coalesce(pr.display_name, pe.display_name) WHEN op.person_id IS NOT NULL THEN NULL ELSE pe.display_name END,
           CASE WHEN pr.tenant_id IS DISTINCT FROM platform.current_tenant() THEN o.name END
    FROM (SELECT DISTINCT x.person, x.profile FROM unnest(p_people, p_profiles) AS x (person, profile)) a
    LEFT JOIN identity.profile pr ON pr.id = a.profile
    LEFT JOIN identity.person pe ON pe.id = a.person
    LEFT JOIN identity.platform_operator op ON op.person_id = a.person
    LEFT JOIN org.tenant t ON t.id = pr.tenant_id LEFT JOIN org.organization o ON o.id = t.organization_id
    WHERE a.person IS NOT NULL AND platform.current_tenant() IS NOT NULL
      AND (EXISTS (SELECT 1 FROM identity.profile m WHERE m.person_id = a.person AND m.tenant_id = platform.current_tenant())
           OR EXISTS (SELECT 1 FROM audit.event e WHERE e.actor_person_id = a.person AND e.actor_profile_id IS NOT DISTINCT FROM a.profile AND e.data_tenant_id = platform.current_tenant()))
$$;
REVOKE ALL ON FUNCTION audit.actors(uuid[], uuid[]) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION audit.actors(uuid[], uuid[]) TO edu_app;

-- لفريقنا: بالأسماء كلها، ومعها المدرسة التي جرى فيها
CREATE FUNCTION audit.ops_actors(p_people uuid[], p_profiles uuid[]) RETURNS TABLE (person_id uuid, profile_id uuid, kind text, name jsonb, organization jsonb)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT a.person, a.profile, CASE WHEN pr.id IS NOT NULL THEN pr.kind::text WHEN op.person_id IS NOT NULL THEN 'platform' ELSE 'person' END, coalesce(pr.display_name, pe.display_name), o.name
    FROM (SELECT DISTINCT x.person, x.profile FROM unnest(p_people, p_profiles) AS x (person, profile)) a
    LEFT JOIN identity.profile pr ON pr.id = a.profile
    LEFT JOIN identity.person pe ON pe.id = a.person
    LEFT JOIN identity.platform_operator op ON op.person_id = a.person
    LEFT JOIN org.tenant t ON t.id = pr.tenant_id LEFT JOIN org.organization o ON o.id = t.organization_id
    WHERE a.person IS NOT NULL
$$;
CREATE FUNCTION audit.ops_schools(p_tenants uuid[]) RETURNS TABLE (tenant_id uuid, name jsonb)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT t.id, o.name FROM org.tenant t JOIN org.organization o ON o.id = t.organization_id WHERE t.id = ANY (p_tenants)
$$;
REVOKE ALL ON FUNCTION audit.ops_actors(uuid[], uuid[]), audit.ops_schools(uuid[]) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION audit.ops_actors(uuid[], uuid[]), audit.ops_schools(uuid[]) TO edu_ops;

-- 4) الأقسام الشهرية -------------------------------------------------------
-- كل يوم: أقسام ثلاثة أشهر قادمة موجودة، وما أتم 36 شهرًا يُحذف قسمه كاملًا. الحذف شهرًا بشهر، فلا يُعدَّل سطر وحده.
CREATE FUNCTION audit.maintain(p_today date) RETURNS TABLE (change text, partition_name text)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
    v_month date;
    v_name  text;
    v_old   record;
BEGIN
    IF p_today > (now() AT TIME ZONE 'Asia/Riyadh')::date THEN
        RAISE EXCEPTION 'the audit log is never cut ahead of time';
    END IF;
    FOR v_month IN SELECT (date_trunc('month', p_today) + make_interval(months => n))::date FROM generate_series(0, 3) n LOOP
        v_name := 'event_' || to_char(v_month, 'YYYY_MM');
        IF to_regclass('audit.' || v_name) IS NULL THEN
            EXECUTE format('CREATE TABLE audit.%I PARTITION OF audit.event FOR VALUES FROM (%L) TO (%L)', v_name, v_month || ' 00:00:00+00', (v_month + interval '1 month')::date || ' 00:00:00+00');
            EXECUTE format('REVOKE ALL ON audit.%I FROM edu_app, edu_ops', v_name);
            change := 'created'; partition_name := v_name; RETURN NEXT;
        END IF;
    END LOOP;
    FOR v_old IN SELECT c.relname FROM pg_inherits i JOIN pg_class c ON c.oid = i.inhrelid
            WHERE i.inhparent = 'audit.event'::regclass AND c.relname ~ '^event_\d{4}_\d{2}$'
              AND to_date(substr(c.relname, 7), 'YYYY_MM') + interval '1 month' <= date_trunc('month', p_today) - interval '36 months' LOOP
        EXECUTE format('DROP TABLE audit.%I', v_old.relname);
        change := 'dropped'; partition_name := v_old.relname; RETURN NEXT;
    END LOOP;
END $$;
REVOKE ALL ON FUNCTION audit.maintain(date) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION audit.maintain(date) TO edu_app;

-- 5) الصلاحية: لمسؤول المدرسة، ولأي دور تصنعه المدرسة -----------------------
INSERT INTO identity.permission (code, product, description, audience, section, sort_order, campus_scoped, requires) VALUES
    ('core.audit.read', 'core', '{"ar": "البحث في سجل التدقيق وتصديره", "en": "Search and export the audit log"}', 'staff', 'school', 84, false, '{core.users.read}');
INSERT INTO identity.role_permission (role_id, permission_code) VALUES ('7a000000-0000-7000-8000-000000000001', 'core.audit.read');
