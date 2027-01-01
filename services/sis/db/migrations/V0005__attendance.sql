-- sis-data-model.sql baseline, part 5: attendance
-- ---------------------------------------------------------------------
-- 3) الحضور  (attendance)
-- ---------------------------------------------------------------------

-- جلسة حضور لشعبة في يوم (period NULL) أو حصة. يُنتج AttendanceRecorded.
CREATE TABLE attendance.session (
    id                     uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id              uuid NOT NULL,
    section_id             uuid NOT NULL,
    session_date           date NOT NULL,
    period                 smallint CHECK (period >= 1),
    recorded_by_profile_id uuid NOT NULL,
    recorded_at            timestamptz NOT NULL DEFAULT now(),
    version                integer NOT NULL DEFAULT 1,
    UNIQUE (tenant_id, id),
    FOREIGN KEY (tenant_id, section_id) REFERENCES academic.section(tenant_id, id)
);
CREATE UNIQUE INDEX attendance_session_uq
    ON attendance.session (tenant_id, section_id, session_date, COALESCE(period, 0));

CREATE TABLE attendance.entry (
    tenant_id        uuid NOT NULL,
    session_id       uuid NOT NULL,
    student_id       uuid NOT NULL,
    status           text NOT NULL CHECK (status IN ('present', 'absent', 'late', 'excused')),
    minutes_late     smallint,
    note             text,
    PRIMARY KEY (tenant_id, session_id, student_id),
    FOREIGN KEY (tenant_id, session_id) REFERENCES attendance.session(tenant_id, id),
    FOREIGN KEY (tenant_id, student_id) REFERENCES student.student(tenant_id, id),
    CHECK ((status = 'late') = (minutes_late IS NOT NULL)),
    CHECK (minutes_late IS NULL OR minutes_late > 0)
);
