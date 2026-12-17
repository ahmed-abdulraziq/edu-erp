-- النسخ المرجعية من النواة (ref) كانت بلا أمان صفوف في نموذج 0.3.
-- يكتبها مستهلك الأحداث داخل سياق مستأجر الحدث، ويقرؤها التطبيق لمستأجره وحده.
DO $$
DECLARE r record;
BEGIN
    FOR r IN
        SELECT c.table_schema, c.table_name
        FROM information_schema.columns c
        JOIN information_schema.tables t USING (table_schema, table_name)
        WHERE c.column_name = 'tenant_id' AND t.table_type = 'BASE TABLE' AND c.table_schema = 'ref'
    LOOP
        EXECUTE format('ALTER TABLE %I.%I ENABLE ROW LEVEL SECURITY', r.table_schema, r.table_name);
        EXECUTE format('CREATE POLICY tenant_isolation ON %I.%I USING (tenant_id = platform.current_tenant())',
                       r.table_schema, r.table_name);
    END LOOP;
END $$;
