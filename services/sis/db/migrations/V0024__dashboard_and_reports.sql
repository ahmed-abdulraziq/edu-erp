-- الشريحة 1أ، المرحلة 6: لوحة المدرسة وتذكير المعلمين.

-- متى يُفترض أن تكون الشعب سجّلت حضورها. بعده تظهر الشعبة «متأخرة» في اللوحة.
CREATE TABLE attendance.settings (
    tenant_id   uuid PRIMARY KEY,
    record_by   time NOT NULL,
    updated_by  uuid NOT NULL,
    updated_at  timestamptz NOT NULL DEFAULT now()
);

-- تذكير طلبته الإدارة لمعلم شعبة لم تسجّل، وقبلته النواة. منه يُعرف متى ذُكِّر فلا يُغرق بالرسائل.
CREATE TABLE attendance.reminder (
    id                 uuid PRIMARY KEY,
    tenant_id          uuid NOT NULL,
    section_id         uuid NOT NULL,
    reminder_date      date NOT NULL,
    teacher_profile_id uuid NOT NULL,
    requested_by       uuid NOT NULL,
    requested_at       timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (tenant_id, section_id) REFERENCES academic.section(tenant_id, id)
);
CREATE INDEX reminder_day ON attendance.reminder (tenant_id, section_id, reminder_date, requested_at DESC);

ALTER TABLE attendance.settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE attendance.reminder ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON attendance.settings USING (tenant_id = platform.current_tenant());
CREATE POLICY tenant_isolation ON attendance.reminder USING (tenant_id = platform.current_tenant());
GRANT SELECT, INSERT, UPDATE, DELETE ON attendance.settings, attendance.reminder TO edu_app;
