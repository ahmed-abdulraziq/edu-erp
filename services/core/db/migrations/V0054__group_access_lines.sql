-- ما فتحته المجموعة عند المدرسة: سطر واحد لكل مرة، كما كتبه باب المجموعة. وفتح الملف نفسه صار له سطره في سجل التدقيق،
-- فلا يتكرر هنا.
CREATE OR REPLACE FUNCTION audit.group_access(p_before timestamptz, p_limit int)
RETURNS TABLE (occurred_at timestamptz, actor_name jsonb, group_name jsonb, action text, outcome text, resource_type text, resource_id text)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT e.occurred_at, pe.display_name, o.name, e.action, e.outcome, e.resource_type, e.resource_id
    FROM audit.event e JOIN org.tenant t ON t.id = e.acting_tenant_id JOIN org.organization o ON o.id = t.organization_id AND o.kind = 'education_group'
    LEFT JOIN identity.person pe ON pe.id = e.actor_person_id
    WHERE e.data_tenant_id = platform.current_tenant() AND e.acting_tenant_id IS DISTINCT FROM e.data_tenant_id AND e.action IN ('group.viewed', 'family_index.asked')
      AND (p_before IS NULL OR e.occurred_at < p_before)
    ORDER BY e.occurred_at DESC, e.id LIMIT least(p_limit, 200)
$$;
