-- المرحلة 8 من 1ب: مجموعة المدارس. مؤسسة ومستأجر كالمدرسة، بلا فروع ولا طلاب. الربط تصنعه وتنهيه منصتنا بوثيقة، وما تراه
-- المجموعة من المدرسة بيد المدرسة وحدها، وأصله المجاميع.

-- 1) الرابط --------------------------------------------------------------
ALTER TABLE org.group_school_link
    ADD COLUMN document_ref     text,               -- الوثيقة التي انضمت بها، ثم التي غادرت بها
    ADD COLUMN end_document_ref text,
    ADD COLUMN linked_by        uuid REFERENCES identity.person(id) ON DELETE SET NULL,
    ADD COLUMN ended_by         uuid REFERENCES identity.person(id) ON DELETE SET NULL,
    ADD COLUMN sharing_changed_by uuid REFERENCES identity.person(id) ON DELETE SET NULL,
    -- مدرسة رُبطت خطأً تُفك في يومها: مدة فارغة لا يومٌ زائد
    DROP CONSTRAINT group_school_link_check1,
    ADD CONSTRAINT group_school_link_ends CHECK (valid_to IS NULL OR valid_to >= valid_from);
CREATE INDEX group_school_link_group_idx ON org.group_school_link (group_org_id);
CREATE INDEX group_school_link_people_idx ON org.group_school_link (linked_by);
CREATE INDEX group_school_link_ended_by_idx ON org.group_school_link (ended_by);
CREATE INDEX group_school_link_sharing_idx ON org.group_school_link (sharing_changed_by);

-- يراه طرفاه، وتغيّر المدرسة ما تشاركه، ولا يصنعه ولا ينهيه إلا دور التشغيل
REVOKE INSERT, UPDATE, DELETE ON org.group_school_link FROM edu_app;
GRANT UPDATE (student_data_visibility, approved_by_school_at, family_index_opt_in, sharing_changed_by, version) ON org.group_school_link TO edu_app;
GRANT INSERT, UPDATE ON org.group_school_link TO edu_ops;
ALTER TABLE org.group_school_link ENABLE ROW LEVEL SECURITY;
CREATE POLICY parties ON org.group_school_link FOR SELECT
    USING (EXISTS (SELECT 1 FROM org.tenant t WHERE t.id = platform.current_tenant() AND t.organization_id IN (group_org_id, school_org_id)));
CREATE POLICY school_decides ON org.group_school_link FOR UPDATE
    USING (EXISTS (SELECT 1 FROM org.tenant t WHERE t.id = platform.current_tenant() AND t.organization_id = school_org_id));
CREATE POLICY operations ON org.group_school_link TO edu_ops USING (true) WITH CHECK (true);

-- الروابط السارية بمستأجريها. بصلاحية من يقرأ: كلٌّ يرى روابطه.
CREATE VIEW org.v_group_school WITH (security_invoker = true) AS
SELECT l.id AS link_id, gt.id AS group_tenant_id, st.id AS school_tenant_id, l.group_org_id, l.school_org_id, l.link_type, l.valid_from, l.student_data_visibility, l.family_index_opt_in
FROM org.group_school_link l JOIN org.tenant gt ON gt.organization_id = l.group_org_id JOIN org.tenant st ON st.organization_id = l.school_org_id
WHERE l.valid_from <= (now() AT TIME ZONE 'Asia/Riyadh')::date AND (l.valid_to IS NULL OR l.valid_to > (now() AT TIME ZONE 'Asia/Riyadh')::date);
GRANT SELECT ON org.v_group_school TO edu_app;

-- 2) لوحتنا --------------------------------------------------------------
CREATE FUNCTION org.ops_groups(p_group uuid)
RETURNS TABLE (tenant_id uuid, short_code text, name jsonb, status text, created_at timestamptz, admins jsonb, schools jsonb)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT t.id, o.short_code, o.name, t.status::text, t.created_at,
           coalesce((SELECT jsonb_agg(jsonb_build_object('name', pe.display_name, 'status', p.status,
                            'email', (SELECT i.value_normalized FROM identity.person_identifier i WHERE i.person_id = p.person_id AND i.kind = 'email' ORDER BY i.is_primary DESC, i.created_at LIMIT 1))
                            ORDER BY p.created_at, p.id)
                     FROM identity.profile p JOIN identity.person pe ON pe.id = p.person_id
                     WHERE p.tenant_id = t.id AND p.status IN ('invited', 'active')
                       AND EXISTS (SELECT 1 FROM identity.role_assignment a JOIN identity.role r ON r.id = a.role_id AND r.code = 'group_admin' AND r.tenant_id IS NULL
                                   WHERE a.tenant_id = t.id AND a.profile_id = p.id AND (a.valid_to IS NULL OR a.valid_to > now()))), '[]'),
           coalesce((SELECT jsonb_agg(jsonb_build_object('link_id', l.id, 'tenant_id', st.id, 'short_code', so.short_code, 'name', so.name, 'link_type', l.link_type, 'valid_from', l.valid_from, 'valid_to', l.valid_to,
                            'detailed', l.student_data_visibility = 'detailed', 'family_index', l.family_index_opt_in, 'document_ref', l.document_ref, 'end_document_ref', l.end_document_ref)
                            ORDER BY l.valid_to IS NOT NULL, l.created_at, l.id)
                     FROM org.group_school_link l JOIN org.organization so ON so.id = l.school_org_id JOIN org.tenant st ON st.organization_id = so.id WHERE l.group_org_id = o.id), '[]')
    FROM org.tenant t JOIN org.organization o ON o.id = t.organization_id
    WHERE o.kind = 'education_group' AND (p_group IS NULL OR t.id = p_group)
    ORDER BY t.created_at DESC, t.id LIMIT 500
$$;
REVOKE ALL ON FUNCTION org.ops_groups(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION org.ops_groups(uuid) TO edu_ops;

-- 3) أدوار موظفي المجموعة -------------------------------------------------
INSERT INTO identity.permission (code, product, description, audience, section, sort_order) VALUES
    ('core.group.read',      'core', '{"ar": "مدارس المجموعة وما تشاركه كل مدرسة", "en": "The group''s schools and what each shares"}', 'group', 'group', 90),
    ('sis.group.read',       'sis',  '{"ar": "لوحة المجموعة وتقاريرها: مجاميع بلا أسماء", "en": "Group dashboard and reports: totals, no names"}', 'group', 'group', 91),
    ('sis.group.details',    'sis',  '{"ar": "تفاصيل الطلاب في المدارس التي وافقت", "en": "Student details in the schools that agreed"}', 'group', 'group', 92),
    ('core.group.templates', 'core', '{"ar": "قوالب الأدوار لمدارس المجموعة", "en": "Role templates for the group''s schools"}', 'group', 'group', 93);
INSERT INTO identity.role (id, tenant_id, product, code, name, allowed_profile_kinds) VALUES
    ('7a000000-0000-7000-8000-00000000000a', NULL, 'core', 'group_admin',      '{"ar": "مدير المجموعة", "en": "Group administrator"}', '{group_staff}'),
    ('7a000000-0000-7000-8000-00000000000b', NULL, 'core', 'group_supervisor', '{"ar": "مشرف المجموعة", "en": "Group supervisor"}', '{group_staff}'),
    ('7a000000-0000-7000-8000-00000000000c', NULL, 'core', 'group_viewer',     '{"ar": "مطّلع على تقارير المجموعة", "en": "Group report viewer"}', '{group_staff}'),
    ('7a000000-0000-7000-8000-00000000000d', NULL, 'core', 'group_accountant', '{"ar": "محاسب المجموعة", "en": "Group accountant"}', '{group_staff}');
INSERT INTO identity.role_permission (role_id, permission_code)
SELECT r.id, p.code FROM (VALUES
    ('group_admin',      ARRAY['core.group.read', 'sis.group.read', 'sis.group.details', 'core.group.templates', 'core.users.read', 'core.users.invite', 'core.roles.assign', 'core.billing.read', 'core.billing.manage']),
    ('group_supervisor', ARRAY['core.group.read', 'sis.group.read', 'sis.group.details']),
    ('group_viewer',     ARRAY['core.group.read', 'sis.group.read']),
    ('group_accountant', ARRAY['core.group.read', 'sis.group.read', 'core.billing.read', 'core.billing.manage'])) AS v (role, codes)
JOIN identity.role r ON r.code = v.role AND r.tenant_id IS NULL CROSS JOIN LATERAL unnest(v.codes) AS p (code);

-- تطبيق المصادقة لموظفي المجموعة كلهم: ما يفتحه حسابهم أوسع من مدرسة
CREATE OR REPLACE FUNCTION identity.requires_authenticator(p_person uuid)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT EXISTS (SELECT 1 FROM identity.platform_operator o WHERE o.person_id = p_person AND o.revoked_at IS NULL)
        OR EXISTS (SELECT 1 FROM identity.profile p
                   WHERE p.person_id = p_person AND p.kind IN ('customer_admin', 'group_staff') AND p.status IN ('invited', 'active'))
        OR EXISTS (SELECT 1 FROM identity.profile p
                   JOIN identity.role_assignment ra ON ra.profile_id = p.id AND ra.tenant_id = p.tenant_id
                   JOIN identity.role r ON r.id = ra.role_id
                   WHERE p.person_id = p_person AND p.status IN ('invited', 'active')
                     AND r.code = 'school_admin' AND (ra.valid_to IS NULL OR ra.valid_to > now()))
$$;

-- 4) قوالب الأدوار -------------------------------------------------------
-- نسخة لكل مدرسة مرتبطة، تتبع القالب حتى تعدّلها المدرسة أو تغادر. تعمل من طرفي الرابط: حين يُحفظ قالب، وحين تنضم مدرسة.
-- دالة لا سياسة: مستأجر المجموعة لا يكتب في مدرسة إلا من هنا، وبأذونات إدارة الطلاب وحدها.
CREATE FUNCTION identity.sync_role_templates()
RETURNS TABLE (school_id uuid, copy_id uuid, change text)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
    pair record;
    live boolean;
BEGIN
    FOR pair IN
        SELECT l.school_tenant_id AS school, t.id AS template, t.product, t.name, t.allowed_profile_kinds AS kinds, t.version, t.retired_at, c.id AS copy, c.version AS copy_version
        FROM org.v_group_school l
        JOIN identity.role t ON t.tenant_id = l.group_tenant_id AND t.is_template
        LEFT JOIN identity.role c ON c.tenant_id = l.school_tenant_id AND c.template_role_id = t.id
        WHERE platform.current_tenant() IN (l.group_tenant_id, l.school_tenant_id)
          AND CASE WHEN c.id IS NULL THEN t.retired_at IS NULL ELSE c.detached_at IS NULL AND c.retired_at IS NULL AND c.template_version < t.version END
        ORDER BY l.school_tenant_id, t.id
        FOR UPDATE OF t
    LOOP
        school_id := pair.school;
        IF pair.copy IS NULL THEN
            copy_id := gen_random_uuid();
            change := 'added';
            INSERT INTO identity.role (id, tenant_id, product, code, name, allowed_profile_kinds, template_role_id, template_version)
            VALUES (copy_id, pair.school, pair.product, 'group-' || replace(pair.template::text, '-', ''), pair.name, pair.kinds, pair.template, pair.version);
        ELSE
            copy_id := pair.copy;
            IF pair.retired_at IS NOT NULL THEN
                -- قالب حُذف: من يحمله يبقى عليه دورًا لمدرسته، وإن لم يحمله أحد ذهب معه
                live := EXISTS (SELECT 1 FROM identity.role_assignment a JOIN identity.profile p ON p.id = a.profile_id
                                WHERE a.role_id = pair.copy AND p.status <> 'ended' AND (a.valid_to IS NULL OR a.valid_to > now()));
                change := CASE WHEN live THEN 'kept' ELSE 'removed' END;
                UPDATE identity.role SET detached_at = CASE WHEN live THEN now() END, retired_at = CASE WHEN live THEN NULL ELSE now() END, template_version = pair.version, version = version + 1, updated_at = now()
                WHERE id = pair.copy;
                RETURN NEXT;
                CONTINUE;
            END IF;

            change := 'updated';
            UPDATE identity.role SET name = pair.name, allowed_profile_kinds = pair.kinds, template_version = pair.version, version = version + 1, updated_at = now() WHERE id = pair.copy;
        END IF;

        DELETE FROM identity.role_permission rp WHERE rp.role_id = copy_id AND NOT EXISTS (SELECT 1 FROM identity.role_permission tp WHERE tp.role_id = pair.template AND tp.permission_code = rp.permission_code);
        INSERT INTO identity.role_permission (role_id, permission_code)
        SELECT copy_id, tp.permission_code FROM identity.role_permission tp JOIN identity.permission p ON p.code = tp.permission_code AND p.audience = 'staff' AND p.product = 'sis'
        WHERE tp.role_id = pair.template ON CONFLICT DO NOTHING;
        RETURN NEXT;
    END LOOP;
END $$;
REVOKE ALL ON FUNCTION identity.sync_role_templates() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION identity.sync_role_templates() TO edu_app;

-- كم مدرسة تتبع القالب الآن، وكم عدّلت نسختها: عدد بلا أسماء أدوارها
CREATE FUNCTION identity.template_use(p_template uuid)
RETURNS TABLE (following integer, detached integer)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT count(*) FILTER (WHERE c.detached_at IS NULL AND c.retired_at IS NULL)::integer, count(*) FILTER (WHERE c.detached_at IS NOT NULL OR c.retired_at IS NOT NULL)::integer
    FROM org.v_group_school l JOIN identity.role t ON t.id = p_template AND t.is_template AND t.tenant_id = platform.current_tenant() JOIN identity.role c ON c.template_role_id = t.id AND c.tenant_id = l.school_tenant_id
    WHERE l.group_tenant_id = platform.current_tenant()
$$;
REVOKE ALL ON FUNCTION identity.template_use(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION identity.template_use(uuid) TO edu_app;

-- القالب ليس دورًا يُسند في مستأجر المجموعة، والمدرسة لا تراه: ترى نسختها
ALTER TABLE identity.role ADD CHECK (NOT is_template OR allowed_profile_kinds <@ '{staff,teacher}'::identity.profile_kind[]);

-- 5) سجل ما فتحته المجموعة، للمدرسة ----------------------------------------
CREATE INDEX audit_event_group_access_idx ON audit.event (data_tenant_id, occurred_at DESC) WHERE acting_tenant_id IS DISTINCT FROM data_tenant_id;
CREATE FUNCTION audit.group_access(p_before timestamptz, p_limit integer)
RETURNS TABLE (occurred_at timestamptz, actor_name jsonb, group_name jsonb, action text, outcome text, resource_type text, resource_id text)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT e.occurred_at, pe.display_name, o.name, e.action, e.outcome, e.resource_type, e.resource_id
    FROM audit.event e JOIN org.tenant t ON t.id = e.acting_tenant_id JOIN org.organization o ON o.id = t.organization_id AND o.kind = 'education_group'
    LEFT JOIN identity.person pe ON pe.id = e.actor_person_id
    WHERE e.data_tenant_id = platform.current_tenant() AND e.acting_tenant_id IS DISTINCT FROM e.data_tenant_id AND (p_before IS NULL OR e.occurred_at < p_before)
    ORDER BY e.occurred_at DESC, e.id LIMIT least(p_limit, 200)
$$;
REVOKE ALL ON FUNCTION audit.group_access(timestamptz, integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION audit.group_access(timestamptz, integer) TO edu_app;

-- 6) موظف تشغيل ثانٍ ------------------------------------------------------
-- دعوة بلا مستأجر. الصلاحية تبدأ بقبولها لا بإرسالها. لحذف مدرسة شخصان، فلا تبقى المنصة بموظف واحد.
CREATE TABLE identity.operator_invitation (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    person_id        uuid NOT NULL REFERENCES identity.person(id),
    identifier_id    uuid NOT NULL REFERENCES identity.person_identifier(id),
    token_hash       bytea NOT NULL UNIQUE,
    expires_at       timestamptz NOT NULL,
    created_by       uuid NOT NULL REFERENCES identity.person(id),
    created_at       timestamptz NOT NULL DEFAULT now(),
    accepted_at      timestamptz,
    revoked_at       timestamptz
);
CREATE INDEX operator_invitation_person_idx ON identity.operator_invitation (person_id);
CREATE INDEX operator_invitation_by_idx ON identity.operator_invitation (created_by);
GRANT SELECT, INSERT, UPDATE ON identity.operator_invitation TO edu_app;
ALTER TABLE identity.platform_operator ADD COLUMN revoked_by uuid REFERENCES identity.person(id);

INSERT INTO notify.template (code, channel, locale, subject, body) VALUES
    ('auth.operator_invitation', 'email', 'ar', 'دعوة إلى فريق التشغيل', E'مرحبًا،\n\nدُعيت للانضمام إلى فريق تشغيل المنصة. لإكمال التسجيل افتح الرابط التالي خلال 3 أيام:\n{{link}}\n\nإن لم تتوقع هذه الدعوة فتجاهل الرسالة وأخبرنا.'),
    ('auth.operator_invitation', 'email', 'en', 'You are invited to the operations team', E'Hello,\n\nYou have been invited to join the platform operations team. To finish signing up, open this link within 3 days:\n{{link}}\n\nIf you did not expect this invitation, ignore this message and tell us.');
