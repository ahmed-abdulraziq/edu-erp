-- المرحلة 4 من الأساس: ما تحتاجه الواجهتان من النواة.

-- يغيّر المستخدم لغته من الواجهتين، فيُنشر PersonUpdated (بلا مستأجر) في معاملة التغيير نفسها.
-- التطبيق لا يكتب من أحداث المنصة إلا أحداث الشخص؛ غيرها لدور التشغيل كما كان.
CREATE POLICY person_events_insert ON platform.outbox FOR INSERT TO edu_app
    WITH CHECK (tenant_id IS NULL AND aggregate_type = 'Person');

-- قائمة المدارس في اللوحة الداخلية: ملخص لكل مدرسة يقرأ عبر المستأجرين (الفروع والاشتراك والمسؤول الأول)،
-- فهو دالة بصلاحية مالكها كـ identity.profiles_of_person. أعداد وحالات فقط، لا أسماء أشخاص ولا وسائل اتصال.
CREATE FUNCTION org.ops_school_overview()
RETURNS TABLE (tenant_id uuid, short_code text, name jsonb, status text, created_at timestamptz,
               campus_count integer, plan_code text, plan_name jsonb, subscription_state text, period_end date,
               admin_status text)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT t.id, o.short_code, o.name, t.status::text, t.created_at,
           (SELECT count(*)::integer FROM org.org_unit u WHERE u.tenant_id = t.id AND u.kind = 'campus'),
           s.code, s.name, s.state, s.period_end,
           (   SELECT CASE WHEN count(*) = 0 THEN 'none' WHEN bool_or(p.status = 'active') THEN 'active' ELSE 'invited' END
               FROM identity.profile p
               JOIN identity.role_assignment ra ON ra.tenant_id = p.tenant_id AND ra.profile_id = p.id
               JOIN identity.role r ON r.id = ra.role_id
               WHERE p.tenant_id = t.id AND r.code = 'school_admin' AND p.status IN ('invited', 'active'))
    FROM org.tenant t
    JOIN org.organization o ON o.id = t.organization_id
    LEFT JOIN LATERAL (
        SELECT pl.code, pl.name, sub.state::text AS state, sub.current_period_end AS period_end
        FROM commerce.subscription_coverage c
        JOIN commerce.subscription sub ON sub.id = c.subscription_id
        JOIN commerce.plan pl ON pl.id = sub.plan_id
        WHERE c.tenant_id = t.id AND c.product = 'sis'
          AND c.valid_from <= current_date AND (c.valid_to IS NULL OR c.valid_to > current_date)
        ORDER BY c.valid_from DESC LIMIT 1) s ON true
    WHERE o.kind = 'school'
    ORDER BY t.created_at DESC
    LIMIT 500
$$;
REVOKE ALL ON FUNCTION org.ops_school_overview() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION org.ops_school_overview() TO edu_ops;
