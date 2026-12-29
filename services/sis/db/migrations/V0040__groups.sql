-- المرحلة 8 من 1ب: المجموعة كما تراها إدارة الطلاب. الرابط نسخة من النواة، وتفاصيل مدرسة لا تُفتح للمجموعة إلا بموافقتها.

-- المجموعة مستأجر كالمدرسة، بلا طلاب
ALTER TABLE ref.organization ADD COLUMN kind text NOT NULL DEFAULT 'school' CHECK (kind IN ('school', 'education_group', 'transport_company'));

-- الرابط يراه طرفاه، ويكتبه حدث المدرسة وحدها
ALTER TABLE ref.group_link ALTER COLUMN group_tenant_id SET NOT NULL, ADD CHECK (student_data_visibility IN ('aggregates_only', 'detailed'));
CREATE INDEX ref_group_link_group ON ref.group_link (group_tenant_id);
CREATE INDEX ref_group_link_school ON ref.group_link (school_tenant_id);
ALTER TABLE ref.group_link ENABLE ROW LEVEL SECURITY;
CREATE POLICY parties ON ref.group_link USING (platform.current_tenant() IN (school_tenant_id, group_tenant_id)) WITH CHECK (school_tenant_id = platform.current_tenant());
GRANT SELECT, INSERT, UPDATE ON ref.group_link TO edu_app;

-- مدارس المجموعة الآن بأسمائها. اسم المدرسة في مستأجرها، فتقرؤه الدالة، ولا تعيد إلا مدارس المستأجر الجاري.
CREATE FUNCTION ref.group_schools()
RETURNS TABLE (school_tenant_id uuid, name jsonb, valid_from date, detailed boolean, family_index boolean)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT l.school_tenant_id, o.name, l.valid_from, l.student_data_visibility = 'detailed', l.family_index_opt_in
    FROM ref.group_link l JOIN ref.organization o ON o.tenant_id = l.school_tenant_id
    WHERE l.group_tenant_id = platform.current_tenant() AND l.valid_from <= (now() AT TIME ZONE 'Asia/Riyadh')::date AND (l.valid_to IS NULL OR l.valid_to > (now() AT TIME ZONE 'Asia/Riyadh')::date)
    ORDER BY l.valid_from, o.name->>'ar', l.link_id
$$;
REVOKE ALL ON FUNCTION ref.group_schools() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION ref.group_schools() TO edu_app;
