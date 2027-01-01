-- sis-data-model.sql baseline, part 8: assessment
-- ---------------------------------------------------------------------
-- 6) التقييم والنتائج  (assessment) — 1ب
-- ---------------------------------------------------------------------

-- مكوّنات التقييم وأوزانها لكل صف ومادة وفترة. نموذج مرن يستوعب المنهج الوطني وغيره.
CREATE TABLE assessment.component (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid NOT NULL,
    academic_year_id uuid NOT NULL,
    term_id          uuid NOT NULL,
    grade_id         uuid NOT NULL,
    subject_id       uuid NOT NULL,
    code             text NOT NULL,           -- coursework, midterm, final
    weight_percent   numeric(5,2) NOT NULL CHECK (weight_percent > 0 AND weight_percent <= 100),
    max_score        numeric(6,2) NOT NULL CHECK (max_score > 0),
    UNIQUE (tenant_id, term_id, grade_id, subject_id, code),
    UNIQUE (tenant_id, id),
    FOREIGN KEY (tenant_id, academic_year_id) REFERENCES academic.academic_year(tenant_id, id),
    FOREIGN KEY (tenant_id, term_id) REFERENCES academic.term(tenant_id, id),
    FOREIGN KEY (tenant_id, grade_id) REFERENCES academic.grade(tenant_id, id),
    FOREIGN KEY (tenant_id, subject_id) REFERENCES academic.subject(tenant_id, id)
);

CREATE TABLE assessment.score (
    tenant_id        uuid NOT NULL,
    component_id     uuid NOT NULL,
    student_id       uuid NOT NULL,
    score            numeric(6,2),            -- NULL = غائب عن التقييم
    status           text NOT NULL DEFAULT 'entered' CHECK (status IN ('entered', 'approved')),
    entered_by       uuid NOT NULL,
    approved_by      uuid,
    PRIMARY KEY (tenant_id, component_id, student_id),
    FOREIGN KEY (tenant_id, component_id) REFERENCES assessment.component(tenant_id, id),
    FOREIGN KEY (tenant_id, student_id) REFERENCES student.student(tenant_id, id),
    CHECK (score IS NULL OR score >= 0),
    CHECK ((status = 'approved') = (approved_by IS NOT NULL))
);

-- نشر النتائج لشعبة في فترة. يُنتج ResultsPublished.
CREATE TABLE assessment.results_release (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid NOT NULL,
    term_id          uuid NOT NULL,
    section_id       uuid NOT NULL,
    published_at     timestamptz NOT NULL DEFAULT now(),
    published_by     uuid NOT NULL,
    UNIQUE (tenant_id, term_id, section_id),
    FOREIGN KEY (tenant_id, term_id) REFERENCES academic.term(tenant_id, id),
    FOREIGN KEY (tenant_id, section_id) REFERENCES academic.section(tenant_id, id)
);
