-- الحضور اليومي: من عدّل ومتى، والقراءة بالطالب وبالشعبة في أي يوم، وإشعارات ولي الأمر.
ALTER TABLE attendance.session
    ADD COLUMN updated_by_profile_id uuid,
    ADD COLUMN updated_at            timestamptz;            -- فارغ: لم يُعدَّل بعد تسجيله
CREATE INDEX entry_student ON attendance.entry (tenant_id, student_id, session_id);
-- كشف يوم مضى يشمل من خرج من الشعبة بعده: الفهرس السابق للحاليين وحدهم، وهذا يغني عنه
CREATE INDEX placement_section_day ON student.placement (tenant_id, section_id, valid_from);
DROP INDEX student.placement_section;

-- إشعار ينتظر قبول النواة. يُكتب مع الجلسة في معاملتها، فلا إشعار عن حضور لم يُحفظ. وstatus_told ما سيعرفه ولي الأمر منه،
-- فلا يُرسل الإشعار مرتين عن الحالة نفسها، ويُرسل تصحيح إن تغيّرت بعد الإرسال.
CREATE TABLE attendance.notice (
    id                  uuid PRIMARY KEY,
    tenant_id           uuid NOT NULL,
    session_id          uuid NOT NULL,
    student_id          uuid NOT NULL,
    guardian_profile_id uuid NOT NULL,
    template_code       text NOT NULL CHECK (template_code IN ('attendance.absent', 'attendance.late', 'attendance.corrected')),
    status_told         text NOT NULL CHECK (status_told IN ('present', 'absent', 'late', 'excused')),
    minutes_late        smallint,
    session_version     integer NOT NULL,
    created_at          timestamptz NOT NULL DEFAULT now(),
    status              text NOT NULL DEFAULT 'waiting' CHECK (status IN ('waiting', 'sent', 'skipped', 'failed')),
    attempts            smallint NOT NULL DEFAULT 0,
    next_attempt_at     timestamptz NOT NULL DEFAULT now(),
    finished_at         timestamptz,
    error               text,
    UNIQUE (tenant_id, session_id, student_id, session_version),
    CHECK ((status = 'waiting') = (finished_at IS NULL)),
    CHECK ((status_told = 'late') = (minutes_late IS NOT NULL)),
    FOREIGN KEY (tenant_id, session_id) REFERENCES attendance.session(tenant_id, id),
    FOREIGN KEY (tenant_id, student_id) REFERENCES student.student(tenant_id, id)
);
CREATE INDEX notice_waiting ON attendance.notice (next_attempt_at) WHERE status = 'waiting';

ALTER TABLE attendance.notice ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON attendance.notice USING (tenant_id = platform.current_tenant());
GRANT SELECT, INSERT, UPDATE, DELETE ON attendance.notice TO edu_app;

ALTER TABLE attendance.session SET (autovacuum_analyze_scale_factor = 0, autovacuum_analyze_threshold = 200);
ALTER TABLE attendance.entry SET (autovacuum_analyze_scale_factor = 0, autovacuum_analyze_threshold = 5000);

CREATE FUNCTION attendance.waiting_notices(p_now timestamptz) RETURNS TABLE (tenant_id uuid)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT n.tenant_id FROM attendance.notice n WHERE n.status = 'waiting' AND n.next_attempt_at <= p_now
    GROUP BY n.tenant_id ORDER BY min(n.next_attempt_at)
$$;
REVOKE ALL ON FUNCTION attendance.waiting_notices(timestamptz) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION attendance.waiting_notices(timestamptz) TO edu_app;
