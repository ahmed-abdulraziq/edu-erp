-- المرحلة 8 من 1ب: نقل طالب بين مدرستين من مجموعة واحدة.
-- تطلبه مدرسته، وتقبله الأخرى بصف وشعبة، ثم يخرج من الأولى ويُسجَّل في الثانية في معاملة واحدة: لا يبقى في الاثنتين، ولا يضيع بينهما.
-- الصف ملك المدرسة التي طلبت (tenant_id). والأخرى تقرؤه بالدالة أدناه وحدها، ما دام ينتظرها أو قبلته.
CREATE TABLE student.move (
    id                uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id         uuid        NOT NULL,
    student_id        uuid        NOT NULL,
    to_tenant_id      uuid        NOT NULL,
    to_name           jsonb       NOT NULL,
    guardian_name     jsonb       NOT NULL,
    fee_policy        text        CHECK (fee_policy IN ('cancel_unissued', 'prorate_credit')),
    note              text        CHECK (length(note) <= 300),
    status            text        NOT NULL DEFAULT 'waiting' CHECK (status IN ('waiting', 'accepted', 'declined', 'canceled')),
    requested_by      uuid        NOT NULL,
    requested_person  uuid        NOT NULL,
    requested_at      timestamptz NOT NULL DEFAULT now(),
    closed_at         timestamptz,
    decline_reason    text        CHECK (length(decline_reason) <= 300),
    first_day         date,
    new_student_id    uuid,
    version           int         NOT NULL DEFAULT 1,
    FOREIGN KEY (tenant_id, student_id) REFERENCES student.student (tenant_id, id),
    CHECK (to_tenant_id <> tenant_id),
    CHECK ((status = 'waiting') = (closed_at IS NULL)),
    CHECK ((status = 'accepted') = (new_student_id IS NOT NULL AND first_day IS NOT NULL)),
    CHECK ((status = 'declined') = (decline_reason IS NOT NULL))
);
CREATE UNIQUE INDEX move_one_waiting ON student.move (tenant_id, student_id) WHERE status = 'waiting';
CREATE INDEX move_of_student ON student.move (tenant_id, student_id);
CREATE INDEX move_incoming ON student.move (to_tenant_id, status);
ALTER TABLE student.move ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON student.move USING (tenant_id = platform.current_tenant()) WITH CHECK (tenant_id = platform.current_tenant());
CREATE POLICY campus_scope ON student.move AS RESTRICTIVE TO edu_campus USING (false);
GRANT SELECT, INSERT, UPDATE, DELETE ON student.move TO edu_app;

COMMENT ON COLUMN student.move.requested_by IS 'من طلب النقل، وباسمه تُسوّى رسوم مدرسته حين تقبله الأخرى';
COMMENT ON COLUMN student.move.fee_policy IS 'فارغ: سياسة المدرسة. وغيرها فُحص إذنه عند الطلب';

-- مدارس مجموعتي التي يصح النقل إليها الآن: رابطانا ساريان، ولا إحدانا في التجربة، وتقبل الكتابة.
CREATE FUNCTION student.move_schools() RETURNS TABLE (school_tenant_id uuid, name jsonb)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    WITH live AS (
        SELECT l.school_tenant_id, l.group_tenant_id FROM ref.group_link l
        WHERE l.valid_from <= (now() AT TIME ZONE 'Asia/Riyadh')::date AND (l.valid_to IS NULL OR l.valid_to > (now() AT TIME ZONE 'Asia/Riyadh')::date) AND NOT lifecycle.on_trial(l.school_tenant_id))
    SELECT o.school_tenant_id, n.name FROM live me JOIN live o ON o.group_tenant_id = me.group_tenant_id AND o.school_tenant_id <> me.school_tenant_id JOIN ref.organization n ON n.tenant_id = o.school_tenant_id
    WHERE me.school_tenant_id = platform.current_tenant() AND ref.writable(o.school_tenant_id)
    ORDER BY n.name->>'ar'
$$;
REVOKE ALL ON FUNCTION student.move_schools() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION student.move_schools() TO edu_app;

-- ما ينتظر المدرسة الجارية من مدارس مجموعتها، وما قبلته. ما اعتذرت عنه أو أُلغي لا يبقى عندها منه شيء.
-- p_id: طلب واحد ببيانات تسجيله كاملة. وبلا تحديد: الأسماء والصف وحدها.
CREATE FUNCTION student.incoming_moves(p_id uuid)
RETURNS TABLE (id uuid, from_tenant_id uuid, from_name jsonb, status text, version int, requested_at timestamptz, guardian_name jsonb, note text, first_day date, new_student_id uuid,
               legal_name jsonb, grade_code text, grade_name jsonb, student jsonb, guardians jsonb)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT m.id, m.tenant_id, o.name, m.status, m.version, m.requested_at, m.guardian_name, m.note, m.first_day, m.new_student_id, s.legal_name, g.code, g.name,
           CASE WHEN p_id IS NOT NULL AND m.status = 'waiting' THEN jsonb_build_object('id', s.id, 'version', s.version, 'profile_id', s.profile_id, 'birth_date', s.birth_date, 'gender', s.gender,
               'nationality', s.nationality, 'id_type', s.id_type, 'id_number', s.id_number, 'address', s.home_address->>'text') END,
           CASE WHEN p_id IS NOT NULL AND m.status = 'waiting' THEN (
               SELECT coalesce(jsonb_agg(jsonb_build_object('profile_id', k.guardian_profile_id, 'name', coalesce(p.display_name, '{}'), 'relationship', k.relationship, 'payer', k.is_financially_responsible,
                                                            'pickup', k.is_authorized_pickup, 'primary', k.is_primary_contact) ORDER BY k.is_primary_contact DESC, k.valid_from, k.id), '[]')
               FROM student.guardian_link k LEFT JOIN ref.person p ON p.person_id = k.guardian_person_id WHERE k.tenant_id = m.tenant_id AND k.student_id = m.student_id AND k.valid_to IS NULL) END
    FROM student.move m JOIN student.student s ON s.tenant_id = m.tenant_id AND s.id = m.student_id JOIN ref.organization o ON o.tenant_id = m.tenant_id
    LEFT JOIN LATERAL (
        SELECT r.code, r.name FROM student.enrollment e JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id JOIN academic.grade r ON r.tenant_id = p.tenant_id AND r.id = p.grade_id
        WHERE e.tenant_id = m.tenant_id AND e.student_id = m.student_id ORDER BY e.enrolled_on DESC, p.valid_from DESC LIMIT 1) g ON true
    WHERE m.to_tenant_id = platform.current_tenant() AND (p_id IS NULL OR m.id = p_id)
      AND (m.status = 'accepted' OR (m.status = 'waiting' AND EXISTS (SELECT 1 FROM student.move_schools() x WHERE x.school_tenant_id = m.tenant_id)))
    ORDER BY m.status = 'accepted', m.requested_at DESC
$$;
REVOKE ALL ON FUNCTION student.incoming_moves(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION student.incoming_moves(uuid) TO edu_app;
