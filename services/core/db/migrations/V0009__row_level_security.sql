-- core-data-model.sql baseline, part 9: row_level_security
-- ---------------------------------------------------------------------
-- 8) أمان مستوى الصفوف (الحماية الثانية؛ القسم 11.1)
-- الجداول المرتبطة بمستأجر تُقيَّد بـ app.tenant_id الذي تضبطه طبقة الوصول
-- لكل طلب. أدوات الإدارة الداخلية تعمل بدور قاعدة بيانات منفصل له BYPASSRLS.
-- ---------------------------------------------------------------------

CREATE FUNCTION platform.current_tenant() RETURNS uuid LANGUAGE sql STABLE AS $$
    SELECT nullif(current_setting('app.tenant_id', true), '')::uuid
$$;

ALTER TABLE identity.profile         ENABLE ROW LEVEL SECURITY;
ALTER TABLE identity.role_assignment ENABLE ROW LEVEL SECURITY;
ALTER TABLE org.org_unit             ENABLE ROW LEVEL SECURITY;
ALTER TABLE org.function_setting     ENABLE ROW LEVEL SECURITY;
ALTER TABLE commerce.entitlement     ENABLE ROW LEVEL SECURITY;
ALTER TABLE notify.message           ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant_isolation ON identity.profile
    USING (tenant_id = platform.current_tenant());
CREATE POLICY tenant_isolation ON identity.role_assignment
    USING (tenant_id = platform.current_tenant());
CREATE POLICY tenant_isolation ON org.org_unit
    USING (tenant_id = platform.current_tenant());
CREATE POLICY tenant_isolation ON org.function_setting
    USING (tenant_id = platform.current_tenant());
CREATE POLICY tenant_isolation ON commerce.entitlement
    USING (tenant_id = platform.current_tenant());
CREATE POLICY tenant_isolation ON notify.message
    USING (tenant_id = platform.current_tenant());

-- علاقات الخدمة يراها الطرفان
ALTER TABLE sharing.service_relationship ENABLE ROW LEVEL SECURITY;
CREATE POLICY party_visibility ON sharing.service_relationship
    USING (platform.current_tenant() IN (client_tenant_id, provider_tenant_id));
