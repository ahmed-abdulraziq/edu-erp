-- المرحلة 8 من 1ب: أدوار تصنعها المدرسة. الجداول مصممة لها من أول يوم (V0003)، وهذا ما ينقصها.

INSERT INTO identity.permission (code, product, description, audience, section, sort_order, campus_scoped, requires) VALUES
    ('core.roles.manage', 'core', '{"ar": "إنشاء الأدوار وتعديلها", "en": "Create and edit roles"}', 'staff', 'school', 83, false, '{core.users.read,core.roles.assign}');
INSERT INTO identity.role_permission (role_id, permission_code) VALUES ('7a000000-0000-7000-8000-000000000001', 'core.roles.manage');

-- دور حُذف يبقى صفه: إسنادات قديمة تشير إليه، وسجل التدقيق يذكره. لا يُسند ولا يظهر.
ALTER TABLE identity.role
    ADD COLUMN retired_at timestamptz,
    ADD COLUMN created_at timestamptz NOT NULL DEFAULT now(),
    ADD COLUMN updated_at timestamptz NOT NULL DEFAULT now(),
    ADD CHECK (retired_at IS NULL OR tenant_id IS NOT NULL);
CREATE INDEX role_assignment_role_idx ON identity.role_assignment (role_id, tenant_id);

-- أذونات الدور كالدور: يقرؤها من يراه، ويكتبها صاحبه وحده، فلا يغيّر كود المدرسة دورًا أساسيًا ولا دور مدرسة أخرى.
ALTER TABLE identity.role_permission ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON identity.role_permission
    USING (EXISTS (SELECT 1 FROM identity.role r WHERE r.id = role_id))
    WITH CHECK (EXISTS (SELECT 1 FROM identity.role r WHERE r.id = role_id AND r.tenant_id = platform.current_tenant()));
CREATE POLICY own_roles_only ON identity.role_permission AS RESTRICTIVE FOR DELETE
    USING (EXISTS (SELECT 1 FROM identity.role r WHERE r.id = role_id AND r.tenant_id = platform.current_tenant()));

-- الأذونات نفسها يعرّفها المنتج بالترحيلات، لا التطبيق
REVOKE INSERT, UPDATE, DELETE ON identity.permission FROM edu_app;
