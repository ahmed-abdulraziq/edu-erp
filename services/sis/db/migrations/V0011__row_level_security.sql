-- sis-data-model.sql baseline, part 11: row_level_security
-- ---------------------------------------------------------------------
-- 9) أمان مستوى الصفوف على كل جدول فيه tenant_id
-- ---------------------------------------------------------------------
DO $$
DECLARE r record;
BEGIN
    FOR r IN
        SELECT c.table_schema, c.table_name
        FROM information_schema.columns c
        JOIN information_schema.tables t USING (table_schema, table_name)
        WHERE c.column_name = 'tenant_id' AND t.table_type = 'BASE TABLE'
          AND c.table_schema NOT IN ('ref', 'pg_catalog', 'information_schema')
    LOOP
        EXECUTE format('ALTER TABLE %I.%I ENABLE ROW LEVEL SECURITY', r.table_schema, r.table_name);
        EXECUTE format('CREATE POLICY tenant_isolation ON %I.%I USING (tenant_id = platform.current_tenant())',
                       r.table_schema, r.table_name);
    END LOOP;
END $$;
