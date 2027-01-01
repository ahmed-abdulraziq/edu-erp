-- sis-data-model.sql baseline, part 3: academic
-- ---------------------------------------------------------------------
-- 1) الهيكل الأكاديمي  (academic)
-- ---------------------------------------------------------------------

CREATE TABLE academic.academic_year (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid NOT NULL,
    code             text NOT NULL CHECK (code ~ '^[0-9]{4}-[0-9]{4}$'),   -- 2027-2028
    starts_on        date NOT NULL,
    ends_on          date NOT NULL,
    status           text NOT NULL DEFAULT 'planned' CHECK (status IN ('planned', 'open', 'closed')),
    UNIQUE (tenant_id, code),
    UNIQUE (tenant_id, id),
    CHECK (ends_on > starts_on)
);
-- عام دراسي واحد مفتوح لكل مدرسة
CREATE UNIQUE INDEX academic_year_one_open ON academic.academic_year (tenant_id) WHERE status = 'open';

CREATE TABLE academic.term (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid NOT NULL,
    academic_year_id uuid NOT NULL,
    code             text NOT NULL,           -- T1, T2, T3
    starts_on        date NOT NULL,
    ends_on          date NOT NULL,
    UNIQUE (tenant_id, academic_year_id, code),
    UNIQUE (tenant_id, id),
    FOREIGN KEY (tenant_id, academic_year_id) REFERENCES academic.academic_year(tenant_id, id),
    CHECK (ends_on > starts_on),
    EXCLUDE USING gist (tenant_id WITH =, academic_year_id WITH =, daterange(starts_on, ends_on, '[]') WITH &&)
);

CREATE TABLE academic.stage (                 -- رياض أطفال، ابتدائي، متوسط، ثانوي
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid NOT NULL,
    code             text NOT NULL,
    name             jsonb NOT NULL,
    UNIQUE (tenant_id, code),
    UNIQUE (tenant_id, id)
);

CREATE TABLE academic.grade (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid NOT NULL,
    stage_id         uuid NOT NULL,
    code             text NOT NULL,           -- G4
    grade_order      smallint NOT NULL CHECK (grade_order BETWEEN 0 AND 12),  -- يقارن بصف الدخول في النواة
    name             jsonb NOT NULL,
    UNIQUE (tenant_id, code),
    UNIQUE (tenant_id, grade_order),
    UNIQUE (tenant_id, id),
    FOREIGN KEY (tenant_id, stage_id) REFERENCES academic.stage(tenant_id, id)
);

CREATE TABLE academic.section (               -- الشعبة لعام دراسي
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid NOT NULL,
    academic_year_id uuid NOT NULL,
    grade_id         uuid NOT NULL,
    campus_unit_id   uuid,                    -- org_unit في النواة (مرجع منطقي)
    code             text NOT NULL,           -- 4A
    capacity         smallint CHECK (capacity > 0),
    gender           text CHECK (gender IN ('boys', 'girls', 'mixed')),
    UNIQUE (tenant_id, academic_year_id, code),
    UNIQUE (tenant_id, id),
    UNIQUE (tenant_id, id, academic_year_id, grade_id),
    FOREIGN KEY (tenant_id, academic_year_id) REFERENCES academic.academic_year(tenant_id, id),
    FOREIGN KEY (tenant_id, grade_id) REFERENCES academic.grade(tenant_id, id)
);

CREATE TABLE academic.subject (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid NOT NULL,
    code             text NOT NULL,
    name             jsonb NOT NULL,
    UNIQUE (tenant_id, code),
    UNIQUE (tenant_id, id)
);

-- إسناد المعلم لشعبة (ومادة اختياريًا). المعلم ملف تعريف في النواة.
CREATE TABLE academic.teaching_assignment (
    id                 uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id          uuid NOT NULL,
    section_id         uuid NOT NULL,
    subject_id         uuid,
    teacher_profile_id uuid NOT NULL,
    is_homeroom        boolean NOT NULL DEFAULT false,  -- رائد الفصل: يسجل الحضور اليومي
    FOREIGN KEY (tenant_id, section_id) REFERENCES academic.section(tenant_id, id),
    FOREIGN KEY (tenant_id, subject_id) REFERENCES academic.subject(tenant_id, id)
);
CREATE UNIQUE INDEX teaching_one_homeroom ON academic.teaching_assignment (tenant_id, section_id) WHERE is_homeroom;
