-- =====================================================================
-- نموذج بيانات إدارة الطلاب (Student Management) — الإصدار 0.3
-- Student Management data model — PostgreSQL 16, its own database
--
-- مرجع: docs/phase1-ar.md (القواعد المعتمدة للرسوم في القسم 4.3)
--       docs/events-catalog-ar.md و docs/contracts/asyncapi.yaml (الأحداث التي يُنتجها)
--       docs/core-data-model.sql (النواة: الأشخاص، الملفات، الصلاحيات)
-- الشرح: docs/sis-data-model-ar.md
--
-- قواعد عامة (كما في نموذج النواة):
--   * كل جدول تشغيلي فيه tenant_id، والمفاتيح الأجنبية داخل المستأجر مركّبة (tenant_id, id).
--   * أمان مستوى الصفوف على كل جدول فيه tenant_id (القسم الأخير).
--   * لا مفاتيح أجنبية إلى قاعدة النواة: معرّفات النواة (person_id, profile_id) مراجع منطقية،
--     ونسخها المحلية في schema "ref" تُحدَّث من أحداث النواة فقط.
--   * المبالغ numeric(14,2)، والعملة عملة المدرسة الواحدة (fees.settings).
-- =====================================================================

CREATE EXTENSION IF NOT EXISTS btree_gist;

CREATE SCHEMA ref;         -- نسخ مرجعية من النواة (للقراءة فقط)
CREATE SCHEMA academic;    -- الهيكل الأكاديمي
CREATE SCHEMA student;     -- الطلاب والتسجيل وأولياء الأمور
CREATE SCHEMA attendance;  -- الحضور
CREATE SCHEMA fees;        -- الرسوم والفوترة والتحصيل
CREATE SCHEMA einvoice;    -- التكامل مع منظومة فاتورة (ZATCA)
CREATE SCHEMA assessment;  -- التقييم والنتائج (1ب)
CREATE SCHEMA family;      -- فهرس عائلات المجموعة (1ب)
CREATE SCHEMA platform;    -- Outbox / Inbox / الترقيم

CREATE FUNCTION platform.current_tenant() RETURNS uuid LANGUAGE sql STABLE AS $$
    SELECT nullif(current_setting('app.tenant_id', true), '')::uuid
$$;

-- ---------------------------------------------------------------------
-- 0) نسخ مرجعية من النواة  (ref)
-- كل صف يحمل version المالك؛ المستهلك لا يطبّق حدثًا أقدم (كتالوج الأحداث 1.3).
-- ---------------------------------------------------------------------

CREATE TABLE ref.person (
    person_id        uuid PRIMARY KEY,
    display_name     jsonb NOT NULL,
    preferred_locale text NOT NULL,
    status           text NOT NULL,           -- active, locked, merged, anonymized
    merged_into_id   uuid,
    version          integer NOT NULL
);

CREATE TABLE ref.profile (
    tenant_id        uuid NOT NULL,
    profile_id       uuid NOT NULL,
    person_id        uuid NOT NULL REFERENCES ref.person(person_id),
    kind             text NOT NULL,
    status           text NOT NULL,           -- active, suspended, ended
    version          integer NOT NULL,
    PRIMARY KEY (tenant_id, profile_id)
);

CREATE TABLE ref.entitlement (
    tenant_id        uuid NOT NULL,
    feature_code     text NOT NULL,
    lifecycle_state  text NOT NULL,
    enabled          boolean NOT NULL,
    limit_value      numeric,
    overage          text,
    set_version      integer NOT NULL,        -- aggregate.version للقطة EntitlementChanged
    PRIMARY KEY (tenant_id, feature_code)
);

CREATE TABLE ref.tenant_policy (
    tenant_id                uuid PRIMARY KEY,
    student_login_min_grade  smallint NOT NULL,
    version                  integer NOT NULL
);

CREATE TABLE ref.organization (
    tenant_id        uuid PRIMARY KEY,
    organization_id  uuid NOT NULL,
    name             jsonb NOT NULL,
    timezone         text NOT NULL,
    calendar         text NOT NULL,
    version          integer NOT NULL
);

CREATE TABLE ref.group_link (
    link_id                  uuid PRIMARY KEY,
    school_tenant_id         uuid NOT NULL,
    group_tenant_id          uuid,
    valid_from               date NOT NULL,
    valid_to                 date,
    student_data_visibility  text NOT NULL,
    family_index_opt_in      boolean NOT NULL,
    version                  integer NOT NULL
);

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

-- ---------------------------------------------------------------------
-- 4) الرسوم  (fees) — القواعد المعتمدة في المرحلة الأولى 4.3
-- ---------------------------------------------------------------------

-- إعدادات الرسوم للمدرسة
CREATE TABLE fees.settings (
    tenant_id            uuid PRIMARY KEY,
    currency             char(3) NOT NULL,
    vat_registration_no  text,                -- الرقم الضريبي للمدرسة إن كانت مسجلة
    discount_cap_percent numeric(5,2) NOT NULL DEFAULT 30 CHECK (discount_cap_percent BETWEEN 0 AND 100),  -- حد مجموع الخصومات المتراكمة
    invoice_lead_days    smallint NOT NULL DEFAULT 14 CHECK (invoice_lead_days BETWEEN 0 AND 60),     -- الإصدار قبل الاستحقاق
    default_withdrawal_policy text NOT NULL DEFAULT 'cancel_unissued'
                         CHECK (default_withdrawal_policy IN ('cancel_unissued', 'prorate_credit')),
    reminder_offsets_days integer[] NOT NULL DEFAULT '{-3,0,7}',  -- قبل الاستحقاق ويومه وبعده
    version              integer NOT NULL DEFAULT 1
);

CREATE TABLE fees.fee_item (                  -- دراسية، كتب، زي، أنشطة
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid NOT NULL,
    code             text NOT NULL,
    name             jsonb NOT NULL,
    discountable     boolean NOT NULL,
    tax_category     text NOT NULL CHECK (tax_category IN ('education', 'standard')),
    UNIQUE (tenant_id, code),
    UNIQUE (tenant_id, id)
);

-- هيكل الرسوم: لكل عام وصف، ببنود ومبالغ.
CREATE TABLE fees.fee_structure (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid NOT NULL,
    academic_year_id uuid NOT NULL,
    grade_id         uuid NOT NULL,
    status           text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'approved')),
    UNIQUE (tenant_id, academic_year_id, grade_id),
    UNIQUE (tenant_id, id),
    FOREIGN KEY (tenant_id, academic_year_id) REFERENCES academic.academic_year(tenant_id, id),
    FOREIGN KEY (tenant_id, grade_id) REFERENCES academic.grade(tenant_id, id)
);

CREATE TABLE fees.fee_structure_line (
    tenant_id        uuid NOT NULL,
    fee_structure_id uuid NOT NULL,
    fee_item_id      uuid NOT NULL,
    amount           numeric(14,2) NOT NULL CHECK (amount >= 0),
    PRIMARY KEY (tenant_id, fee_structure_id, fee_item_id),
    FOREIGN KEY (tenant_id, fee_structure_id) REFERENCES fees.fee_structure(tenant_id, id),
    FOREIGN KEY (tenant_id, fee_item_id) REFERENCES fees.fee_item(tenant_id, id)
);

-- خطط التقسيط: نسب تواريخ الاستحقاق، مجموعها 100% (يُتحقق عند الالتزام).
CREATE TABLE fees.installment_plan (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid NOT NULL,
    academic_year_id uuid NOT NULL,
    code             text NOT NULL,           -- single, termly, monthly
    name             jsonb NOT NULL,
    UNIQUE (tenant_id, academic_year_id, code),
    UNIQUE (tenant_id, id),
    FOREIGN KEY (tenant_id, academic_year_id) REFERENCES academic.academic_year(tenant_id, id)
);

CREATE TABLE fees.installment (
    tenant_id        uuid NOT NULL,
    plan_id          uuid NOT NULL,
    seq              smallint NOT NULL CHECK (seq >= 1),
    due_on           date NOT NULL,
    percent          numeric(5,2) NOT NULL CHECK (percent > 0 AND percent <= 100),
    PRIMARY KEY (tenant_id, plan_id, seq),
    UNIQUE (tenant_id, plan_id, due_on),
    FOREIGN KEY (tenant_id, plan_id) REFERENCES fees.installment_plan(tenant_id, id)
);

ALTER TABLE student.enrollment
    ADD FOREIGN KEY (tenant_id, installment_plan_id) REFERENCES fees.installment_plan(tenant_id, id);

-- أنواع الخصم. لا تتراكم افتراضيًا: يُطبَّق الأكبر؛ المتراكمة تُجمع حتى سقف المدرسة.
CREATE TABLE fees.discount_type (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid NOT NULL,
    code             text NOT NULL,
    kind             text NOT NULL CHECK (kind IN ('sibling', 'staff', 'merit', 'scholarship', 'other')),
    calc             text NOT NULL CHECK (calc IN ('percent', 'amount')),
    value            numeric(14,2) NOT NULL CHECK (value > 0),
    stackable        boolean NOT NULL DEFAULT false,
    min_sibling_rank smallint,                -- للإخوة فقط: يسري من هذا الترتيب (2 = الثاني فما بعده)
    max_sibling_rank smallint,
    applies_to_item_ids uuid[],               -- NULL = كل البنود القابلة للخصم
    name             jsonb NOT NULL,
    UNIQUE (tenant_id, code),
    UNIQUE (tenant_id, id),
    CHECK (calc <> 'percent' OR value <= 100),
    CHECK ((kind = 'sibling') = (min_sibling_rank IS NOT NULL)),
    CHECK (min_sibling_rank IS NULL OR min_sibling_rank >= 2),
    CHECK (max_sibling_rank IS NULL OR max_sibling_rank >= min_sibling_rank)
);

-- خصم ممنوح لطالب في عام (الإخوة يُحسب آليًا ولا يُمنح هنا).
CREATE TABLE fees.student_discount (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid NOT NULL,
    enrollment_id    uuid NOT NULL,
    discount_type_id uuid NOT NULL,
    approved_by      uuid NOT NULL,
    approved_at      timestamptz NOT NULL DEFAULT now(),
    revoked_at       timestamptz,
    FOREIGN KEY (tenant_id, enrollment_id) REFERENCES student.enrollment(tenant_id, id),
    FOREIGN KEY (tenant_id, discount_type_id) REFERENCES fees.discount_type(tenant_id, id)
);
CREATE UNIQUE INDEX student_discount_uq ON fees.student_discount (tenant_id, enrollment_id, discount_type_id)
    WHERE revoked_at IS NULL;

-- ترقيم متتالٍ بلا فجوات لكل سلسلة وعام ومستأجر (فواتير، إشعارات دائنة، إيصالات).
CREATE TABLE platform.document_series (
    tenant_id        uuid NOT NULL,
    code             text NOT NULL CHECK (code IN ('FEE', 'CN', 'RC')),
    year             integer NOT NULL,
    next_number      bigint NOT NULL DEFAULT 1 CHECK (next_number > 0),
    PRIMARY KEY (tenant_id, code, year)
);

CREATE FUNCTION platform.next_document_number(p_tenant uuid, p_code text, p_year integer)
RETURNS text LANGUAGE plpgsql AS $$
DECLARE n bigint;
BEGIN
    INSERT INTO platform.document_series (tenant_id, code, year) VALUES (p_tenant, p_code, p_year)
        ON CONFLICT DO NOTHING;
    UPDATE platform.document_series SET next_number = next_number + 1
        WHERE tenant_id = p_tenant AND code = p_code AND year = p_year
        RETURNING next_number - 1 INTO n;          -- يقفل الصف حتى نهاية المعاملة: لا فجوات ولا تكرار
    RETURN p_code || '-' || p_year || '-' || lpad(n::text, 6, '0');
END $$;

-- فاتورة الرسوم: لولي أمر مسؤول ماليًا، لقسط واحد، بسطر لكل طالب وبند.
-- المسودة تُراجع ثم تُصدر؛ الصادرة لا تُعدَّل أبدًا (التصحيح بإشعار دائن).
CREATE TABLE fees.invoice (
    id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id           uuid NOT NULL,
    number              text,                 -- يُحجز عند الإصدار
    status              text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'issued')),
    guardian_profile_id uuid NOT NULL,
    academic_year_id    uuid NOT NULL,
    installment_seq     smallint NOT NULL CHECK (installment_seq >= 0),   -- 0 = فاتورة افتتاحية مستوردة
    is_opening_balance  boolean NOT NULL DEFAULT false,
    issued_at           timestamptz,
    due_on              date NOT NULL,
    currency            char(3) NOT NULL,
    subtotal            numeric(14,2) NOT NULL DEFAULT 0,
    discount_total      numeric(14,2) NOT NULL DEFAULT 0,
    tax_total           numeric(14,2) NOT NULL DEFAULT 0,
    total               numeric(14,2) GENERATED ALWAYS AS (subtotal - discount_total + tax_total) STORED,
    version             integer NOT NULL DEFAULT 1,
    UNIQUE (tenant_id, number),
    UNIQUE (tenant_id, id),
    FOREIGN KEY (tenant_id, academic_year_id) REFERENCES academic.academic_year(tenant_id, id),
    CHECK ((status = 'draft') = (number IS NULL)),
    CHECK ((status = 'draft') = (issued_at IS NULL)),
    CHECK ((installment_seq = 0) = is_opening_balance),
    CHECK (subtotal >= 0 AND discount_total >= 0 AND tax_total >= 0 AND discount_total <= subtotal)
);
-- فاتورة واحدة لكل ولي أمر لكل قسط في العام (عدا الافتتاحية)
CREATE UNIQUE INDEX invoice_one_per_installment ON fees.invoice (tenant_id, guardian_profile_id, academic_year_id, installment_seq)
    WHERE NOT is_opening_balance;

CREATE TABLE fees.invoice_line (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid NOT NULL,
    invoice_id       uuid NOT NULL,
    student_id       uuid NOT NULL,
    fee_item_id      uuid NOT NULL,
    amount           numeric(14,2) NOT NULL CHECK (amount >= 0),
    discount         numeric(14,2) NOT NULL DEFAULT 0 CHECK (discount >= 0),
    discount_type_ids uuid[],                 -- الخصومات التي طُبّقت، للتفسير لولي الأمر
    tax_code         text NOT NULL,           -- مثل VAT_STANDARD أو VAT_EDU_CITIZEN
    tax_rate         numeric(5,2) NOT NULL CHECK (tax_rate >= 0),
    tax_amount       numeric(14,2) NOT NULL CHECK (tax_amount >= 0),
    UNIQUE (tenant_id, invoice_id, student_id, fee_item_id),
    FOREIGN KEY (tenant_id, invoice_id) REFERENCES fees.invoice(tenant_id, id),
    FOREIGN KEY (tenant_id, student_id) REFERENCES student.student(tenant_id, id),
    FOREIGN KEY (tenant_id, fee_item_id) REFERENCES fees.fee_item(tenant_id, id),
    CHECK (discount <= amount),
    -- الضريبة على الصافي بعد الخصم، مقرّبة لأقرب هللة لكل سطر
    CHECK (tax_amount = round((amount - discount) * tax_rate / 100, 2))
);

-- الإشعار الدائن: التصحيح الوحيد لفاتورة صادرة.
CREATE TABLE fees.credit_note (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid NOT NULL,
    number           text NOT NULL,
    invoice_id       uuid NOT NULL,
    issued_at        timestamptz NOT NULL DEFAULT now(),
    subtotal         numeric(14,2) NOT NULL CHECK (subtotal > 0),
    tax_total        numeric(14,2) NOT NULL DEFAULT 0 CHECK (tax_total >= 0),
    total            numeric(14,2) GENERATED ALWAYS AS (subtotal + tax_total) STORED,
    reason_code      text NOT NULL CHECK (reason_code IN ('withdrawal_prorate', 'correction', 'discount_granted', 'other')),
    issued_by        uuid NOT NULL,
    UNIQUE (tenant_id, number),
    UNIQUE (tenant_id, id),
    FOREIGN KEY (tenant_id, invoice_id) REFERENCES fees.invoice(tenant_id, id)
);

-- خزينة التحصيل النقدي: جلسة لكل محصّل، وإقفال يومي يطابق المعدود بالإيصالات.
CREATE TABLE fees.cash_session (
    id                 uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id          uuid NOT NULL,
    cashier_profile_id uuid NOT NULL,
    opened_at          timestamptz NOT NULL DEFAULT now(),
    opening_float      numeric(14,2) NOT NULL DEFAULT 0 CHECK (opening_float >= 0),
    closed_at          timestamptz,
    counted_amount     numeric(14,2),
    UNIQUE (tenant_id, id),
    CHECK ((closed_at IS NULL) = (counted_amount IS NULL))
);
CREATE UNIQUE INDEX cash_session_one_open ON fees.cash_session (tenant_id, cashier_profile_id) WHERE closed_at IS NULL;

-- الدفعة وإيصالها. يُنتج FeePaymentReceived.
CREATE TABLE fees.payment (
    id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id           uuid NOT NULL,
    receipt_number      text,                 -- يصدر لحظة نجاح الدفعة
    guardian_profile_id uuid NOT NULL,
    amount              numeric(14,2) NOT NULL CHECK (amount > 0),
    currency            char(3) NOT NULL,
    method              text NOT NULL CHECK (method IN ('cash', 'card', 'mada', 'apple_pay', 'sadad', 'bank_transfer')),
    status              text NOT NULL CHECK (status IN ('pending', 'succeeded', 'failed')),
    received_at         timestamptz,
    cash_session_id     uuid,
    gateway             text,
    gateway_ref         text,
    recorded_by         uuid,                 -- الموظف للنقدي والتحويل
    UNIQUE (tenant_id, receipt_number),
    UNIQUE (tenant_id, id),
    UNIQUE (gateway, gateway_ref),            -- إشعار البوابة المكرر لا يُسجَّل مرتين
    FOREIGN KEY (tenant_id, cash_session_id) REFERENCES fees.cash_session(tenant_id, id),
    CHECK ((method = 'cash') = (cash_session_id IS NOT NULL)),
    CHECK (method IN ('cash', 'bank_transfer') OR (gateway IS NOT NULL AND gateway_ref IS NOT NULL)),
    CHECK ((status = 'succeeded') = (receipt_number IS NOT NULL)),
    CHECK ((status = 'succeeded') = (received_at IS NOT NULL))
);

-- توزيع الدفعة على الفواتير. صفوف إلحاق فقط: إلغاء توزيع = صف سالب يشير للأصل.
CREATE TABLE fees.allocation (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid NOT NULL,
    payment_id       uuid NOT NULL,
    invoice_id       uuid NOT NULL,
    amount           numeric(14,2) NOT NULL CHECK (amount <> 0),
    reverses_id      uuid REFERENCES fees.allocation(id),
    reason           text NOT NULL CHECK (reason IN ('auto_oldest_first', 'cashier_choice', 'credit_balance_applied', 'reversal')),
    created_at       timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (tenant_id, payment_id) REFERENCES fees.payment(tenant_id, id),
    FOREIGN KEY (tenant_id, invoice_id) REFERENCES fees.invoice(tenant_id, id),
    CHECK ((amount < 0) = (reverses_id IS NOT NULL)),
    CHECK ((reason = 'reversal') = (reverses_id IS NOT NULL))
);

-- أرصدة: المستحق على كل فاتورة، والرصيد الدائن غير الموزّع لكل ولي أمر.
CREATE VIEW fees.v_invoice_balance AS
SELECT i.tenant_id, i.id AS invoice_id, i.guardian_profile_id, i.due_on, i.total,
       COALESCE((SELECT sum(c.total) FROM fees.credit_note c WHERE c.tenant_id = i.tenant_id AND c.invoice_id = i.id), 0) AS credited,
       COALESCE((SELECT sum(a.amount) FROM fees.allocation a WHERE a.tenant_id = i.tenant_id AND a.invoice_id = i.id), 0) AS paid,
       i.total
         - COALESCE((SELECT sum(c.total) FROM fees.credit_note c WHERE c.tenant_id = i.tenant_id AND c.invoice_id = i.id), 0)
         - COALESCE((SELECT sum(a.amount) FROM fees.allocation a WHERE a.tenant_id = i.tenant_id AND a.invoice_id = i.id), 0) AS outstanding
FROM fees.invoice i WHERE i.status = 'issued';

CREATE VIEW fees.v_guardian_credit AS
SELECT p.tenant_id, p.guardian_profile_id,
       sum(p.amount - COALESCE((SELECT sum(a.amount) FROM fees.allocation a WHERE a.tenant_id = p.tenant_id AND a.payment_id = p.id), 0)) AS unallocated
FROM fees.payment p WHERE p.status = 'succeeded'
GROUP BY p.tenant_id, p.guardian_profile_id;

-- ---------------------------------------------------------------------
-- 4.1) قواعد الرسوم المطبقة في قاعدة البيانات
-- ---------------------------------------------------------------------

-- وضع الحذف النهائي: مهمة حذف مستأجر بعد نهاية الاحتفاظ تضبط app.purge_tenant على معرّفه،
-- فتسمح ضوابط عدم التعديل بالحذف لهذا المستأجر وحده، داخل معاملة المهمة وحدها.
CREATE FUNCTION platform.purging(p_tenant uuid) RETURNS boolean LANGUAGE sql STABLE AS $$
    SELECT current_setting('app.purge_tenant', true) = p_tenant::text
$$;

-- (أ) الفاتورة الصادرة وسطورها لا تُعدَّل ولا تُحذف.
CREATE FUNCTION fees.forbid_issued_invoice_change() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        IF platform.purging(OLD.tenant_id) THEN RETURN OLD; END IF;
        IF OLD.status = 'issued' THEN RAISE EXCEPTION 'issued invoice % cannot be deleted', OLD.number; END IF;
        RETURN OLD;
    END IF;
    IF OLD.status = 'issued' THEN
        RAISE EXCEPTION 'issued invoice % is immutable; issue a credit note', OLD.number;
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER invoice_immutable BEFORE UPDATE OR DELETE ON fees.invoice
    FOR EACH ROW EXECUTE FUNCTION fees.forbid_issued_invoice_change();

CREATE FUNCTION fees.forbid_issued_line_change() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE st text;
BEGIN
    SELECT status INTO st FROM fees.invoice
        WHERE tenant_id = COALESCE(NEW.tenant_id, OLD.tenant_id) AND id = COALESCE(NEW.invoice_id, OLD.invoice_id);
    IF st = 'issued' AND NOT (TG_OP = 'DELETE' AND platform.purging(OLD.tenant_id)) THEN
        RAISE EXCEPTION 'lines of an issued invoice are immutable';
    END IF;
    RETURN COALESCE(NEW, OLD);
END $$;
CREATE TRIGGER invoice_line_immutable BEFORE INSERT OR UPDATE OR DELETE ON fees.invoice_line
    FOR EACH ROW EXECUTE FUNCTION fees.forbid_issued_line_change();

-- (ب) إجماليات الفاتورة = مجموع سطورها، ويُتحقق عند الالتزام (بعد كتابة الرأس والسطور معًا).
CREATE FUNCTION fees.check_invoice_totals() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE inv fees.invoice; v_tenant uuid; v_id uuid; s numeric; d numeric; t numeric; n int;
BEGIN
    IF TG_TABLE_NAME = 'invoice' THEN
        v_tenant := NEW.tenant_id; v_id := NEW.id;
    ELSIF TG_OP = 'DELETE' THEN
        v_tenant := OLD.tenant_id; v_id := OLD.invoice_id;
    ELSE
        v_tenant := NEW.tenant_id; v_id := NEW.invoice_id;
    END IF;
    IF platform.purging(v_tenant) THEN RETURN NULL; END IF;
    SELECT * INTO inv FROM fees.invoice WHERE tenant_id = v_tenant AND id = v_id;
    IF NOT FOUND THEN RETURN NULL; END IF;
    SELECT COALESCE(sum(amount), 0), COALESCE(sum(discount), 0), COALESCE(sum(tax_amount), 0), count(*)
        INTO s, d, t, n FROM fees.invoice_line WHERE tenant_id = inv.tenant_id AND invoice_id = inv.id;
    IF (inv.subtotal, inv.discount_total, inv.tax_total) IS DISTINCT FROM (s, d, t) THEN
        RAISE EXCEPTION 'invoice % totals (%, %, %) do not match its lines (%, %, %)',
            inv.id, inv.subtotal, inv.discount_total, inv.tax_total, s, d, t;
    END IF;
    IF inv.status = 'issued' AND n = 0 THEN RAISE EXCEPTION 'issued invoice % has no lines', inv.number; END IF;
    RETURN NULL;
END $$;
CREATE CONSTRAINT TRIGGER invoice_totals_hdr AFTER INSERT OR UPDATE ON fees.invoice
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION fees.check_invoice_totals();
CREATE CONSTRAINT TRIGGER invoice_totals_lines AFTER INSERT OR UPDATE OR DELETE ON fees.invoice_line
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION fees.check_invoice_totals();

-- (ج) الأرصدة: لا تُوزَّع دفعة بأكثر من قيمتها، ولا تُدفع فاتورة بأكثر من صافيها بعد الإشعارات
--     الدائنة، ولا تتجاوز الإشعارات الدائنة الفاتورة. يُتحقق عند الالتزام.
CREATE FUNCTION fees.check_balances() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE b record; p record;
BEGIN
    IF platform.purging(COALESCE(NEW.tenant_id, OLD.tenant_id)) THEN RETURN NULL; END IF;
    FOR b IN
        SELECT i.id, i.number, i.status, i.total,
               COALESCE((SELECT sum(c.total) FROM fees.credit_note c WHERE c.tenant_id = i.tenant_id AND c.invoice_id = i.id), 0) AS credited,
               COALESCE((SELECT sum(a.amount) FROM fees.allocation a WHERE a.tenant_id = i.tenant_id AND a.invoice_id = i.id), 0) AS paid
        FROM fees.invoice i
        WHERE i.tenant_id = COALESCE(NEW.tenant_id, OLD.tenant_id) AND i.id = COALESCE(NEW.invoice_id, OLD.invoice_id)
    LOOP
        IF b.status <> 'issued' THEN RAISE EXCEPTION 'invoice % is not issued', b.id; END IF;
        IF b.credited > b.total THEN RAISE EXCEPTION 'credit notes exceed invoice %', b.number; END IF;
        IF b.paid < 0 OR b.paid > b.total - b.credited THEN
            RAISE EXCEPTION 'invoice % over-allocated: paid % of net %', b.number, b.paid, b.total - b.credited;
        END IF;
    END LOOP;
    IF TG_TABLE_NAME = 'allocation' THEN
        SELECT pm.amount, pm.status, COALESCE(sum(a.amount), 0) AS used INTO p
            FROM fees.payment pm LEFT JOIN fees.allocation a ON a.tenant_id = pm.tenant_id AND a.payment_id = pm.id
            WHERE pm.tenant_id = COALESCE(NEW.tenant_id, OLD.tenant_id) AND pm.id = COALESCE(NEW.payment_id, OLD.payment_id)
            GROUP BY pm.amount, pm.status;
        IF p.status <> 'succeeded' THEN RAISE EXCEPTION 'only succeeded payments can be allocated'; END IF;
        IF p.used < 0 OR p.used > p.amount THEN RAISE EXCEPTION 'payment over-allocated: % of %', p.used, p.amount; END IF;
    END IF;
    RETURN NULL;
END $$;
CREATE CONSTRAINT TRIGGER allocation_balances AFTER INSERT OR UPDATE OR DELETE ON fees.allocation
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION fees.check_balances();
CREATE CONSTRAINT TRIGGER credit_note_balances AFTER INSERT OR UPDATE OR DELETE ON fees.credit_note
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION fees.check_balances();

-- صفوف التوزيع والإشعارات الدائنة والدفعات الناجحة لا تُعدَّل ولا تُحذف.
CREATE FUNCTION fees.append_only() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP = 'DELETE' AND platform.purging(OLD.tenant_id) THEN RETURN OLD; END IF;
    RAISE EXCEPTION '% is append-only', TG_TABLE_NAME;
END $$;
CREATE TRIGGER allocation_append_only BEFORE UPDATE OR DELETE ON fees.allocation
    FOR EACH ROW EXECUTE FUNCTION fees.append_only();
CREATE TRIGGER credit_note_append_only BEFORE UPDATE OR DELETE ON fees.credit_note
    FOR EACH ROW EXECUTE FUNCTION fees.append_only();
CREATE FUNCTION fees.forbid_succeeded_payment_change() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF OLD.status = 'succeeded' AND NOT (TG_OP = 'DELETE' AND platform.purging(OLD.tenant_id)) THEN
        RAISE EXCEPTION 'succeeded payment % is immutable', OLD.receipt_number;
    END IF;
    RETURN COALESCE(NEW, OLD);
END $$;
CREATE TRIGGER payment_immutable BEFORE UPDATE OR DELETE ON fees.payment
    FOR EACH ROW EXECUTE FUNCTION fees.forbid_succeeded_payment_change();

-- (د) نسب أقساط الخطة مجموعها 100%.
CREATE FUNCTION fees.check_installments() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE s numeric;
BEGIN
    SELECT COALESCE(sum(percent), 0) INTO s FROM fees.installment
        WHERE tenant_id = COALESCE(NEW.tenant_id, OLD.tenant_id) AND plan_id = COALESCE(NEW.plan_id, OLD.plan_id);
    IF s <> 100 AND EXISTS (SELECT 1 FROM fees.installment_plan
                            WHERE tenant_id = COALESCE(NEW.tenant_id, OLD.tenant_id) AND id = COALESCE(NEW.plan_id, OLD.plan_id)) THEN
        RAISE EXCEPTION 'installment percents sum to %, not 100', s;
    END IF;
    RETURN NULL;
END $$;
CREATE CONSTRAINT TRIGGER installments_sum AFTER INSERT OR UPDATE OR DELETE ON fees.installment
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION fees.check_installments();

-- ---------------------------------------------------------------------
-- 5) فاتورة (ZATCA)  (einvoice) — المرحلة الثانية من الفوترة الإلكترونية
-- كل مستند (فاتورة أو إشعار دائن) له عدّاد متتالٍ (ICV) لكل مستأجر، وتجزئة،
-- ويشير لتجزئة المستند السابق. السلسلة مفروضة بمفتاح أجنبي على السابق مباشرة.
-- ---------------------------------------------------------------------

CREATE TABLE einvoice.zatca_document (
    tenant_id        uuid NOT NULL,
    icv              bigint NOT NULL CHECK (icv >= 1),          -- Invoice Counter Value
    prev_icv         bigint GENERATED ALWAYS AS (CASE WHEN icv > 1 THEN icv - 1 END) STORED,
    document_type    text NOT NULL CHECK (document_type IN ('invoice', 'credit_note')),
    invoice_id       uuid,
    credit_note_id   uuid,
    uuid             uuid NOT NULL UNIQUE,
    issued_on        date NOT NULL,           -- بتوقيت الرياض؛ يحدد مدة الحفظ
    xml_ref          text NOT NULL,           -- مسار ملف XML الأصلي (UBL 2.1) في تخزين داخل المملكة
    invoice_hash     text NOT NULL,           -- SHA-256 بصيغة base64
    previous_hash    text NOT NULL,           -- للمستند الأول: القيمة الابتدائية التي تحددها الهيئة
    profile          text NOT NULL CHECK (profile IN ('simplified', 'standard')),  -- مبسطة: إبلاغ؛ ضريبية: اعتماد مسبق
    qr_payload       text NOT NULL,
    status           text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'reported', 'cleared', 'rejected')),
    submitted_at     timestamptz,
    response         jsonb,
    PRIMARY KEY (tenant_id, icv),
    UNIQUE (tenant_id, icv, invoice_hash),
    FOREIGN KEY (tenant_id, invoice_id) REFERENCES fees.invoice(tenant_id, id),
    FOREIGN KEY (tenant_id, credit_note_id) REFERENCES fees.credit_note(tenant_id, id),
    -- السلسلة: previous_hash يساوي تجزئة المستند ICV-1 في المستأجر نفسه
    FOREIGN KEY (tenant_id, prev_icv, previous_hash) REFERENCES einvoice.zatca_document(tenant_id, icv, invoice_hash),
    CHECK ((document_type = 'invoice') = (invoice_id IS NOT NULL)),
    CHECK ((document_type = 'credit_note') = (credit_note_id IS NOT NULL)),
    CHECK (status = 'pending' OR submitted_at IS NOT NULL)
);
CREATE UNIQUE INDEX zatca_one_per_invoice ON einvoice.zatca_document (tenant_id, invoice_id) WHERE invoice_id IS NOT NULL;
CREATE UNIQUE INDEX zatca_one_per_credit_note ON einvoice.zatca_document (tenant_id, credit_note_id) WHERE credit_note_id IS NOT NULL;

-- أرشيف فاتورة المحفوظ بعد إنهاء الاشتراك (أهداف الجودة، القسم 6؛ قرار معتمد).
-- حذف بيانات المدرسة عند نهاية الاحتفاظ يستثني هذا الجدول وملفاته فقط.
-- بلا مفاتيح أجنبية عمدًا: يبقى بعد حذف الفواتير والطلاب. لا أسماء ولا بيانات صحية ولا درجات.
-- مدة الحفظ: 6 سنوات من نهاية الفترة الضريبية؛ نهاية السنة الميلادية حد أعلى لأي فترة.
CREATE TABLE einvoice.retained_document (
    tenant_id        uuid NOT NULL,
    icv              bigint NOT NULL,
    document_type    text NOT NULL,
    document_number  text NOT NULL,           -- رقم الفاتورة أو الإشعار الدائن
    uuid             uuid NOT NULL,
    issued_on        date NOT NULL,
    seller_vat_no    text,
    total            numeric(14,2) NOT NULL,
    invoice_hash     text NOT NULL,
    previous_hash    text NOT NULL,
    xml_ref          text NOT NULL,
    retain_until     date GENERATED ALWAYS AS (make_date(extract(year FROM issued_on)::int + 7, 1, 1)) STORED,
    archived_at      timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (tenant_id, icv)
);

-- مستند فاتورة لا يُحذف إلا في وضع الحذف النهائي، وبعد نسخه إلى الأرشيف.
CREATE FUNCTION einvoice.guard_document_delete() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF NOT platform.purging(OLD.tenant_id) THEN
        RAISE EXCEPTION 'ZATCA document % cannot be deleted', OLD.icv;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM einvoice.retained_document r
                   WHERE r.tenant_id = OLD.tenant_id AND r.icv = OLD.icv AND r.invoice_hash = OLD.invoice_hash) THEN
        RAISE EXCEPTION 'ZATCA document % is not archived; run einvoice.archive_tenant first', OLD.icv;
    END IF;
    RETURN OLD;
END $$;
CREATE TRIGGER zatca_document_delete_guard BEFORE DELETE ON einvoice.zatca_document
    FOR EACH ROW EXECUTE FUNCTION einvoice.guard_document_delete();

-- الأرشيف إلحاق فقط، ولا يُحذف منه إلا ما انتهت مدة حفظه.
CREATE FUNCTION einvoice.guard_retained() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP = 'DELETE' AND OLD.retain_until <= current_date THEN RETURN OLD; END IF;
    RAISE EXCEPTION 'retained ZATCA document % is kept until %', OLD.document_number, OLD.retain_until;
END $$;
CREATE TRIGGER retained_document_guard BEFORE UPDATE OR DELETE ON einvoice.retained_document
    FOR EACH ROW EXECUTE FUNCTION einvoice.guard_retained();

-- تُستدعى في بداية مهمة الحذف لمستأجر: تنسخ كل مستنداته إلى الأرشيف، ثم يُحذف الباقي.
CREATE FUNCTION einvoice.archive_tenant(p_tenant uuid) RETURNS integer LANGUAGE sql AS $$
    WITH ins AS (
        INSERT INTO einvoice.retained_document
            (tenant_id, icv, document_type, document_number, uuid, issued_on, seller_vat_no, total,
             invoice_hash, previous_hash, xml_ref)
        SELECT z.tenant_id, z.icv, z.document_type, COALESCE(i.number, c.number), z.uuid, z.issued_on,
               s.vat_registration_no, COALESCE(i.total, c.total), z.invoice_hash, z.previous_hash, z.xml_ref
        FROM einvoice.zatca_document z
        LEFT JOIN fees.invoice i ON i.tenant_id = z.tenant_id AND i.id = z.invoice_id
        LEFT JOIN fees.credit_note c ON c.tenant_id = z.tenant_id AND c.id = z.credit_note_id
        LEFT JOIN fees.settings s ON s.tenant_id = z.tenant_id
        WHERE z.tenant_id = p_tenant
        ON CONFLICT DO NOTHING
        RETURNING 1)
    SELECT count(*)::int FROM ins
$$;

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

-- ---------------------------------------------------------------------
-- 7) فهرس عائلات المجموعة  (family) — 1ب، المرحلة الأولى 5.1
-- يُخزَّن تحت مستأجر المجموعة. بلا أسماء ولا درجات ولا مبالغ.
-- تكتبه وحدة الطلاب نفسها في معاملة التسجيل والتسكين والانسحاب وربط ولي الأمر،
-- للمدارس الموافقة فقط (family_index_opt_in في ref.group_link). لا يُغذّى من الأحداث
-- لأن شهر الميلاد بيانات شخصية لا تحملها الأحداث.
-- تقرؤه المدرسة عبر دالة خدمة تسجّل كل سؤال في التدقيق كوصول عبر المستأجرين.
-- ---------------------------------------------------------------------

CREATE TABLE family.member (
    tenant_id          uuid NOT NULL,         -- مستأجر المجموعة
    school_tenant_id   uuid NOT NULL,
    student_id         uuid NOT NULL,
    guardian_person_id uuid NOT NULL,         -- ولي أمر مسؤول ماليًا
    grade_order        smallint NOT NULL CHECK (grade_order BETWEEN 0 AND 12),
    birth_month        date NOT NULL,         -- أول الشهر فقط: لكسر التعادل بين التوائم والصف الواحد
    active             boolean NOT NULL,
    updated_at         timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (tenant_id, school_tenant_id, student_id, guardian_person_id),
    CHECK (extract(day FROM birth_month) = 1)
);

-- ترتيب الإخوة عبر مدارس المجموعة: بالصف من الأكبر، ثم الأكبر سنًا بالشهر.
CREATE VIEW family.v_sibling_rank AS
SELECT tenant_id AS group_tenant_id, guardian_person_id, school_tenant_id, student_id,
       rank() OVER (PARTITION BY tenant_id, guardian_person_id
                    ORDER BY grade_order DESC, birth_month, student_id) AS sibling_rank
FROM family.member WHERE active;

-- ---------------------------------------------------------------------
-- 8) Outbox / Inbox  (platform)
-- ---------------------------------------------------------------------

CREATE TABLE platform.outbox (
    id               uuid PRIMARY KEY,        -- event_id (UUIDv7)
    event_type       text NOT NULL,
    schema_version   integer NOT NULL,
    aggregate_type   text NOT NULL,
    aggregate_id     text NOT NULL,
    aggregate_version integer NOT NULL,
    tenant_id        uuid NOT NULL,
    correlation_id   uuid NOT NULL,
    traceparent      text NOT NULL,
    payload          jsonb NOT NULL,          -- data
    occurred_at      timestamptz NOT NULL DEFAULT now(),
    published_at     timestamptz
);
CREATE INDEX outbox_unpublished ON platform.outbox (occurred_at) WHERE published_at IS NULL;

CREATE TABLE platform.inbox (
    event_id         uuid NOT NULL,
    consumer         text NOT NULL,
    processed_at     timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (event_id, consumer)
);

-- ---------------------------------------------------------------------
-- 9) أمان مستوى الصفوف على كل جدول فيه tenant_id
-- ---------------------------------------------------------------------
DO $$
DECLARE r record;
BEGIN
    FOR r IN
        SELECT c.table_schema, c.table_name
        FROM information_schema.columns c
        JOIN information_schema.tables t USING (table_schema, table_name)
        WHERE c.column_name = 'tenant_id' AND t.table_type = 'BASE TABLE'
          AND c.table_schema NOT IN ('ref', 'pg_catalog', 'information_schema')
    LOOP
        EXECUTE format('ALTER TABLE %I.%I ENABLE ROW LEVEL SECURITY', r.table_schema, r.table_name);
        EXECUTE format('CREATE POLICY tenant_isolation ON %I.%I USING (tenant_id = platform.current_tenant())',
                       r.table_schema, r.table_name);
    END LOOP;
END $$;
