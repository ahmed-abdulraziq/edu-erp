-- sis-data-model.sql baseline, part 4: students
-- ---------------------------------------------------------------------
-- 2) الطلاب والتسجيل وأولياء الأمور  (student)
-- ---------------------------------------------------------------------

-- الطالب: سجل إدارة الطلاب. الهوية (الشخص والملف) في النواة.
CREATE TABLE student.student (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid NOT NULL,
    profile_id       uuid NOT NULL,           -- ملف student في النواة
    person_id        uuid NOT NULL,
    student_number   text NOT NULL,
    legal_name       jsonb NOT NULL,          -- الاسم الرباعي الرسمي للشهادات: {"ar": {...}, "en": {...}}
    birth_date       date NOT NULL,
    gender           text NOT NULL CHECK (gender IN ('male', 'female')),
    nationality      char(2) NOT NULL,        -- ISO 3166؛ يحدد المعاملة الضريبية (المرحلة الأولى 8.1)
    id_type          text NOT NULL CHECK (id_type IN ('national_id', 'iqama', 'passport', 'gcc_id')),
    id_number        text NOT NULL,
    home_address     jsonb,
    status           text NOT NULL DEFAULT 'enrolled'
                     CHECK (status IN ('enrolled', 'withdrawn', 'transferred_out', 'graduated')),
    version          integer NOT NULL DEFAULT 1,
    created_at       timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, student_number),
    UNIQUE (tenant_id, profile_id),
    UNIQUE (tenant_id, id_type, id_number),
    UNIQUE (tenant_id, id),
    -- رقم الهوية الوطنية السعودية 10 أرقام يبدأ بـ 1، والإقامة تبدأ بـ 2
    CHECK (id_type <> 'national_id' OR (nationality <> 'SA' OR id_number ~ '^1[0-9]{9}$')),
    CHECK (id_type <> 'iqama' OR id_number ~ '^2[0-9]{9}$')
);

-- البيانات الصحية في جدول منفصل: صلاحية خاصة، وكل قراءة تُسجَّل في تدقيق النواة.
-- الحقول الطبية مشفرة في التطبيق قبل الكتابة (أهداف الجودة، القسم 5): نسخة من القاعدة أو
-- النسخ الاحتياطية وحدها لا تكشفها. key_version يسمح بتدوير المفتاح.
CREATE TABLE student.health_record (
    tenant_id        uuid NOT NULL,
    student_id       uuid NOT NULL,
    allergies_enc    bytea,
    conditions_enc   bytea,
    medications_enc  bytea,
    key_version      smallint NOT NULL DEFAULT 1,
    transport_safety_notes text,              -- غير مشفر عمدًا: الجزء الوحيد الذي قد يدخل مجموعة حقول النقل
    updated_at       timestamptz NOT NULL DEFAULT now(),
    updated_by       uuid NOT NULL,
    PRIMARY KEY (tenant_id, student_id),
    FOREIGN KEY (tenant_id, student_id) REFERENCES student.student(tenant_id, id)
);

-- التسجيل: الطالب في عام دراسي. تسجيل واحد لكل طالب في كل عام.
CREATE TABLE student.enrollment (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid NOT NULL,
    student_id       uuid NOT NULL,
    academic_year_id uuid NOT NULL,
    enrolled_on      date NOT NULL,
    ended_on         date,
    end_reason       text CHECK (end_reason IN ('withdrawn', 'transferred_out', 'graduated', 'year_closed')),
    withdrawal_fee_policy text CHECK (withdrawal_fee_policy IN ('cancel_unissued', 'prorate_credit')),
    installment_plan_id uuid,                 -- fees.installment_plan
    UNIQUE (tenant_id, student_id, academic_year_id),
    UNIQUE (tenant_id, id),
    UNIQUE (tenant_id, id, academic_year_id),
    FOREIGN KEY (tenant_id, student_id) REFERENCES student.student(tenant_id, id),
    FOREIGN KEY (tenant_id, academic_year_id) REFERENCES academic.academic_year(tenant_id, id),
    CHECK ((ended_on IS NULL) = (end_reason IS NULL)),
    CHECK (end_reason IS DISTINCT FROM 'withdrawn' OR withdrawal_fee_policy IS NOT NULL)
);

-- التسكين: الصف والشعبة والفرع بفترات سريان. لا تداخل لنفس التسجيل.
-- يُنتج StudentPlacementChanged.
CREATE TABLE student.placement (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid NOT NULL,
    enrollment_id    uuid NOT NULL,
    academic_year_id uuid NOT NULL,
    grade_id         uuid NOT NULL,
    section_id       uuid,                    -- قد يُسجَّل الطالب قبل توزيعه على شعبة
    campus_unit_id   uuid,
    valid_from       date NOT NULL,
    valid_to         date,
    reason           text NOT NULL CHECK (reason IN ('initial', 'promotion', 'repeat', 'section_change', 'campus_change')),
    FOREIGN KEY (tenant_id, enrollment_id, academic_year_id) REFERENCES student.enrollment(tenant_id, id, academic_year_id),
    FOREIGN KEY (tenant_id, grade_id) REFERENCES academic.grade(tenant_id, id),
    -- الشعبة يجب أن تكون من العام نفسه والصف نفسه
    FOREIGN KEY (tenant_id, section_id, academic_year_id, grade_id)
        REFERENCES academic.section(tenant_id, id, academic_year_id, grade_id),
    CHECK (valid_to IS NULL OR valid_to > valid_from),
    EXCLUDE USING gist (tenant_id WITH =, enrollment_id WITH =, daterange(valid_from, valid_to, '[)') WITH &&)
);

CREATE TABLE student.status_history (
    id               bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    tenant_id        uuid NOT NULL,
    student_id       uuid NOT NULL,
    from_status      text,
    to_status        text NOT NULL,
    effective_date   date NOT NULL,
    reason_code      text,
    destination      text CHECK (destination IN ('group_school', 'external')),
    destination_tenant_id uuid,
    recorded_by      uuid NOT NULL,
    recorded_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (tenant_id, student_id) REFERENCES student.student(tenant_id, id)
);

-- ربط ولي الأمر بالطالب. ولي الأمر ملف guardian في النواة.
CREATE TABLE student.guardian_link (
    id                       uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id                uuid NOT NULL,
    student_id               uuid NOT NULL,
    guardian_profile_id      uuid NOT NULL,
    guardian_person_id       uuid NOT NULL,   -- مفتاح العائلة: يكتشف الإخوة عبر المدارس
    relationship             text NOT NULL CHECK (relationship IN ('father', 'mother', 'guardian', 'other')),
    is_financially_responsible boolean NOT NULL,
    is_authorized_pickup     boolean NOT NULL,
    is_primary_contact       boolean NOT NULL,
    valid_from               date NOT NULL DEFAULT current_date,
    valid_to                 date,
    version                  integer NOT NULL DEFAULT 1,
    FOREIGN KEY (tenant_id, student_id) REFERENCES student.student(tenant_id, id),
    CHECK (valid_to IS NULL OR valid_to > valid_from),
    EXCLUDE USING gist (tenant_id WITH =, student_id WITH =, guardian_profile_id WITH =,
                        daterange(valid_from, valid_to, '[)') WITH &&)
);
-- جهة اتصال أولى واحدة لكل طالب
CREATE UNIQUE INDEX guardian_one_primary ON student.guardian_link (tenant_id, student_id)
    WHERE is_primary_contact AND valid_to IS NULL;

-- الإخوة داخل المدرسة: طلاب يشتركون في ولي أمر مسؤول ماليًا. الترتيب بالصف من الأكبر.
CREATE VIEW student.v_sibling_rank AS
WITH fin AS (
    SELECT DISTINCT g.tenant_id, g.student_id, g.guardian_person_id
    FROM student.guardian_link g
    WHERE g.is_financially_responsible AND g.valid_to IS NULL
), cur AS (
    SELECT e.tenant_id, e.student_id, gr.grade_order, s.birth_date
    FROM student.enrollment e
    JOIN academic.academic_year y ON y.tenant_id = e.tenant_id AND y.id = e.academic_year_id AND y.status = 'open'
    JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id AND p.valid_to IS NULL
    JOIN academic.grade gr ON gr.tenant_id = p.tenant_id AND gr.id = p.grade_id
    JOIN student.student s ON s.tenant_id = e.tenant_id AND s.id = e.student_id
    WHERE e.ended_on IS NULL
)
SELECT f.tenant_id, f.guardian_person_id, c.student_id,
       rank() OVER (PARTITION BY f.tenant_id, f.guardian_person_id
                    ORDER BY c.grade_order DESC, c.birth_date, c.student_id) AS sibling_rank
FROM fin f JOIN cur c USING (tenant_id, student_id);
