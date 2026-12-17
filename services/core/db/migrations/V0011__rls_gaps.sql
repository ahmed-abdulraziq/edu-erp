-- سدّ فجوات أمان مستوى الصفوف في نموذج النواة 0.4 (اكتُشفت في المرحلة 1 من الأساس)
-- كل جدول فيه tenant_id إما مقيّد بالمستأجر، أو مستثنى هنا بسبب مكتوب.
--
-- المستثناة عمدًا (لا يصل إليها دور التطبيق edu_app؛ يعمل عليها دور التشغيل وحده):
--   commerce.usage_snapshot, commerce.subscription_coverage, commerce.saas_invoice_line
--     فوترة المنصة نفسها، تُحسب لكل المستأجرين بمهمة تشغيل.

-- أدوار النظام (tenant_id NULL) يراها الجميع، والمخصصة يراها مستأجرها وحده، ولا يُنشئ التطبيق أدوار نظام.
ALTER TABLE identity.role ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON identity.role
    USING (tenant_id IS NULL OR tenant_id = platform.current_tenant())
    WITH CHECK (tenant_id = platform.current_tenant());

-- قوالب الإشعارات: قالب النظام (tenant_id NULL) للجميع، وقالب المستأجر له وحده.
ALTER TABLE notify.template ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON notify.template
    USING (tenant_id IS NULL OR tenant_id = platform.current_tenant())
    WITH CHECK (tenant_id = platform.current_tenant());

ALTER TABLE org.tenant_policy ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON org.tenant_policy
    USING (tenant_id = platform.current_tenant());

-- الـ Outbox: يكتب التطبيق أحداث مستأجره، وينشرها الناقل بدور تشغيل له BYPASSRLS.
-- أحداث المنصة بلا مستأجر (tenant_id NULL) لا يكتبها ولا يقرؤها إلا دور التشغيل.
ALTER TABLE platform.outbox ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON platform.outbox
    USING (tenant_id = platform.current_tenant());
