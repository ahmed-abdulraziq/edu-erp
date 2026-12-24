-- الشريحة 1ب، المرحلة 4: بوابة الطالب. الحساب نفسه عند النواة، وهنا موافقة ولي الأمر ومن أوقفه، والصف الذي تبدأ منه.
CREATE TABLE student.portal_settings (
    tenant_id      uuid PRIMARY KEY,
    from_grade_id  uuid,                            -- فارغ، أو لا صف: البوابة مغلقة
    updated_by     uuid NOT NULL,
    updated_at     timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (tenant_id, from_grade_id) REFERENCES academic.grade (tenant_id, id)
);

CREATE TABLE student.portal_account (
    student_id           uuid NOT NULL,
    tenant_id            uuid NOT NULL,
    status               text NOT NULL CHECK (status IN ('active', 'stopped')),
    username             text NOT NULL,
    consented_by         uuid NOT NULL,             -- ملف ولي الأمر الذي وافق
    consented_at         timestamptz NOT NULL,
    consent_version      smallint NOT NULL,         -- أي نص وافق عليه
    stopped_by_school    boolean NOT NULL DEFAULT false,    -- لا يعيده ولي الأمر حتى تسمح المدرسة
    stopped_by           uuid,
    stopped_at           timestamptz,
    PRIMARY KEY (tenant_id, student_id),
    FOREIGN KEY (tenant_id, student_id) REFERENCES student.student (tenant_id, id),
    CHECK ((status = 'stopped') = (stopped_at IS NOT NULL)),
    CHECK (status = 'stopped' OR NOT stopped_by_school)
);
ALTER TABLE student.portal_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE student.portal_account ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON student.portal_settings USING (tenant_id = platform.current_tenant());
CREATE POLICY tenant_isolation ON student.portal_account USING (tenant_id = platform.current_tenant());
GRANT SELECT, INSERT, UPDATE ON student.portal_settings, student.portal_account TO edu_app;
