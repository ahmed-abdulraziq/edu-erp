-- الشريحة 1أ، المرحلة 1: التسجيل والهيكل الأكاديمي.

-- رقم الطالب الداخلي: سنة بداية عام تسجيله ثم تسلسل في المدرسة (2027-0418). التسلسل لا يتكرر،
-- والقفل على صف السلسلة يرتّب التسجيلات المتزامنة.
CREATE TABLE student.number_series (
    tenant_id        uuid NOT NULL,
    prefix           text NOT NULL CHECK (prefix ~ '^[0-9]{4}$'),
    last_value       integer NOT NULL DEFAULT 0 CHECK (last_value >= 0),
    PRIMARY KEY (tenant_id, prefix)
);
ALTER TABLE student.number_series ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON student.number_series USING (tenant_id = platform.current_tenant());
GRANT SELECT, INSERT, UPDATE ON student.number_series TO edu_app;

-- معلم واحد لكل مادة في الشعبة
CREATE UNIQUE INDEX teaching_one_per_subject ON academic.teaching_assignment (tenant_id, section_id, subject_id)
    WHERE subject_id IS NOT NULL;

-- القراءات الشائعة: التسكين الحالي، وأبناء ولي الأمر، والمعلمون في المدرسة
CREATE INDEX placement_current ON student.placement (tenant_id, enrollment_id) WHERE valid_to IS NULL;
CREATE INDEX placement_section ON student.placement (tenant_id, section_id) WHERE valid_to IS NULL;
CREATE INDEX guardian_link_guardian ON student.guardian_link (tenant_id, guardian_profile_id) WHERE valid_to IS NULL;
CREATE INDEX guardian_link_student ON student.guardian_link (tenant_id, student_id);
CREATE INDEX enrollment_year ON student.enrollment (tenant_id, academic_year_id);
CREATE INDEX ref_profile_kind ON ref.profile (tenant_id, kind);
