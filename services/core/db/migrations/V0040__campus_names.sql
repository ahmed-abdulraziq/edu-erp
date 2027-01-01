-- المرحلة 8 من 1ب: الفروع تُدار من المدرسة، وتصل أسماؤها إلى المنتجات مع OrganizationUpdated.
-- المدارس القائمة: نسخة جديدة من الحدث لكل مدرسة، فتصل فروعها دون انتظار تعديل.
WITH next AS (
    UPDATE org.organization o SET version = o.version + 1, updated_at = now() FROM org.tenant t
    WHERE t.organization_id = o.id AND o.kind = 'school' RETURNING t.id AS tenant_id, o.*
)
INSERT INTO platform.outbox (event_type, schema_version, aggregate_type, aggregate_id, aggregate_version, tenant_id, correlation_id, traceparent, payload, routing_key)
SELECT 'OrganizationUpdated', 1, 'Organization', n.id::text, n.version, n.tenant_id, gen_random_uuid(),
       '00-' || replace(gen_random_uuid()::text, '-', '') || '-' || left(replace(gen_random_uuid()::text, '-', ''), 16) || '-01',
       jsonb_build_object('organization_id', n.id, 'kind', n.kind, 'name', n.name, 'country_code', n.country_code, 'timezone', n.timezone, 'default_locale', n.default_locale,
                          'calendar', n.calendar, 'status', n.status,
                          'campuses', coalesce((SELECT jsonb_agg(jsonb_build_object('id', u.id, 'code', u.code, 'name', u.name) ORDER BY u.created_at, u.id)
                                                FROM org.org_unit u WHERE u.tenant_id = n.tenant_id AND u.kind = 'campus' AND u.status = 'active'), '[]')),
       'organization.OrganizationUpdated.v1'
FROM next n;
