-- الشريحة 1ب، المرحلة 3: القبول الإلكتروني.

ALTER TABLE platform.document_series DROP CONSTRAINT document_series_code_check;
ALTER TABLE platform.document_series ADD CONSTRAINT document_series_code_check CHECK (code IN ('FEE', 'CN', 'RC', 'DOC', 'ADM'));

-- مستندات الطلبات: صور تُحفظ JPEG (صورة هوية من جوال بصيغة PNG تبلغ أضعافها)، وملفات PDF كما رُفعت بعد فحصها.
ALTER TABLE files.file DROP CONSTRAINT file_purpose_check, DROP CONSTRAINT file_content_type_check;
ALTER TABLE files.file ADD CONSTRAINT file_purpose_check CHECK (purpose IN ('logo', 'document', 'batch', 'application')),
    ADD CONSTRAINT file_content_type_check CHECK (content_type IN ('application/pdf', 'image/png', 'image/jpeg'));

CREATE SCHEMA admission;
GRANT USAGE ON SCHEMA admission TO edu_app;

-- ---------------------------------------------------------------------
-- 1) الإعداد
-- ---------------------------------------------------------------------
CREATE TABLE admission.settings (
    tenant_id        uuid PRIMARY KEY,
    slug             text NOT NULL UNIQUE CHECK (slug ~ '^[a-z0-9]([a-z0-9-]{1,38})[a-z0-9]$'),   -- عنوان صفحة المدرسة
    intro            jsonb NOT NULL DEFAULT '{}',
    retention_days   smallint NOT NULL DEFAULT 90 CHECK (retention_days BETWEEN 30 AND 365),
    confirm_days     smallint NOT NULL DEFAULT 14 CHECK (confirm_days BETWEEN 2 AND 60),
    updated_by       uuid NOT NULL,
    updated_at       timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE admission.required_document (
    id               uuid PRIMARY KEY,
    tenant_id        uuid NOT NULL,
    name             jsonb NOT NULL,
    from_order       smallint NOT NULL DEFAULT 0 CHECK (from_order BETWEEN 0 AND 12),
    to_order         smallint NOT NULL DEFAULT 12 CHECK (to_order BETWEEN 0 AND 12),
    is_required      boolean NOT NULL,
    sort_order       smallint NOT NULL,
    archived_at      timestamptz,                                             -- لا يُطلب بعدها، ويبقى اسمًا لما رُفع له
    UNIQUE (tenant_id, id),
    CHECK (from_order <= to_order)
);

-- فترة التقديم لعام، ومقاعدها. الصف بلا سطر هنا لا يُقبل فيه.
CREATE TABLE admission.round (
    tenant_id        uuid NOT NULL,
    academic_year_id uuid NOT NULL,
    opens_on         date NOT NULL,
    closes_on        date NOT NULL,
    PRIMARY KEY (tenant_id, academic_year_id),
    CHECK (opens_on <= closes_on),
    FOREIGN KEY (tenant_id, academic_year_id) REFERENCES academic.academic_year(tenant_id, id)
);
CREATE TABLE admission.seats (
    tenant_id        uuid NOT NULL,
    academic_year_id uuid NOT NULL,
    grade_id         uuid NOT NULL,
    gender           text NOT NULL CHECK (gender IN ('boys', 'girls', 'mixed')),
    seats            smallint NOT NULL CHECK (seats BETWEEN 0 AND 2000),
    needs_meeting    boolean NOT NULL DEFAULT false,
    PRIMARY KEY (tenant_id, academic_year_id, grade_id, gender),
    FOREIGN KEY (tenant_id, academic_year_id) REFERENCES admission.round(tenant_id, academic_year_id),
    FOREIGN KEY (tenant_id, grade_id) REFERENCES academic.grade(tenant_id, id)
);

-- ---------------------------------------------------------------------
-- 2) الدخول برمز على الجوال، بلا حساب: لا يصير المتقدم مستخدمًا في النواة قبل أن يُسجَّل ابنه
-- ---------------------------------------------------------------------
CREATE TABLE admission.phone_code (
    id               uuid PRIMARY KEY,
    tenant_id        uuid NOT NULL,
    phone            text NOT NULL,
    code_hash        bytea NOT NULL CHECK (length(code_hash) = 32),
    attempts         smallint NOT NULL DEFAULT 0,
    created_at       timestamptz NOT NULL DEFAULT now(),
    expires_at       timestamptz NOT NULL,
    consumed_at      timestamptz
);
CREATE INDEX phone_code_recent ON admission.phone_code (phone, created_at DESC);
CREATE INDEX phone_code_school ON admission.phone_code (tenant_id, created_at DESC);

CREATE TABLE admission.session (
    token_hash       bytea PRIMARY KEY CHECK (length(token_hash) = 32),
    tenant_id        uuid NOT NULL,
    phone            text NOT NULL,
    created_at       timestamptz NOT NULL DEFAULT now(),
    expires_at       timestamptz NOT NULL
);
CREATE INDEX session_expired ON admission.session (expires_at);

-- إثبات العمل يُصرف مرة: من حلّ واحدًا لا يرسل به رسالتين.
CREATE TABLE admission.spent_proof (
    signature        bytea PRIMARY KEY CHECK (length(signature) = 32),
    tenant_id        uuid NOT NULL,
    expires_at       timestamptz NOT NULL
);

-- ---------------------------------------------------------------------
-- 3) الطلب
-- ---------------------------------------------------------------------
CREATE TABLE admission.application (
    id                  uuid PRIMARY KEY,
    tenant_id           uuid NOT NULL,
    number              text,                                                 -- ADM-2028-000001 عند الإرسال
    status              text NOT NULL DEFAULT 'draft' CHECK (status IN
                        ('draft', 'submitted', 'returned', 'meeting', 'waitlisted', 'accepted', 'registered', 'declined', 'withdrawn')),
    academic_year_id    uuid NOT NULL,
    grade_id            uuid NOT NULL,
    phone               text NOT NULL,                                        -- موثّق برمز
    locale              text NOT NULL CHECK (locale IN ('ar', 'en')),
    legal_name          jsonb NOT NULL,
    birth_date          date NOT NULL,
    gender              text NOT NULL CHECK (gender IN ('male', 'female')),
    nationality         text NOT NULL CHECK (nationality ~ '^[A-Z]{2}$'),
    id_type             text NOT NULL CHECK (id_type IN ('national_id', 'iqama', 'passport', 'gcc_id')),
    id_number           text NOT NULL,
    address             text CHECK (length(address) <= 300),
    previous_school     text CHECK (length(previous_school) <= 120),
    guardian_name       jsonb NOT NULL,
    relationship        text NOT NULL CHECK (relationship IN ('father', 'mother', 'guardian', 'other')),
    email               text CHECK (length(email) <= 200),
    second_name         jsonb,
    second_relationship text CHECK (second_relationship IN ('father', 'mother', 'guardian', 'other')),
    second_phone        text,
    payer               text NOT NULL DEFAULT 'applicant' CHECK (payer IN ('applicant', 'second')),
    note                text CHECK (length(note) <= 500),
    created_at          timestamptz NOT NULL DEFAULT now(),
    updated_at          timestamptz NOT NULL DEFAULT now(),
    submitted_at        timestamptz,
    retention_days      smallint,                                             -- ما قيل لولي الأمر يوم أرسل: لا تطول بعده
    uploads             smallint NOT NULL DEFAULT 0,                          -- كل ما رُفع، وإن حُذف بعده: يُحد به ما يُخزَّن
    waitlisted_at       timestamptz,
    confirm_by          date,
    confirmed_at        timestamptz,
    decline_reason      text CHECK (decline_reason IN ('no_seats', 'age', 'assessment', 'documents', 'not_confirmed', 'other')),
    closed_at           timestamptz,                                          -- اعتُذر عنه أو سُحب: تبدأ منه مدة الحذف
    student_id          uuid,
    version             integer NOT NULL DEFAULT 0,
    UNIQUE (tenant_id, id),
    UNIQUE (tenant_id, number),
    CHECK ((status = 'draft') = (submitted_at IS NULL)),
    CHECK ((submitted_at IS NULL) = (number IS NULL)),
    CHECK ((submitted_at IS NULL) = (retention_days IS NULL)),
    CHECK ((status IN ('declined', 'withdrawn')) = (closed_at IS NOT NULL)),
    CHECK ((status = 'registered') = (student_id IS NOT NULL)),
    CHECK ((status = 'declined') = (decline_reason IS NOT NULL)),
    CHECK (status <> 'accepted' OR confirm_by IS NOT NULL),
    CHECK (status <> 'waitlisted' OR waitlisted_at IS NOT NULL),
    CHECK (num_nonnulls(second_name, second_relationship, second_phone) IN (0, 3)),
    CHECK (payer = 'applicant' OR second_name IS NOT NULL),
    FOREIGN KEY (tenant_id, academic_year_id) REFERENCES academic.academic_year(tenant_id, id),
    FOREIGN KEY (tenant_id, grade_id) REFERENCES academic.grade(tenant_id, id),
    FOREIGN KEY (tenant_id, student_id) REFERENCES student.student(tenant_id, id)
);
CREATE INDEX application_phone ON admission.application (tenant_id, phone);
CREATE INDEX application_list ON admission.application (tenant_id, status, submitted_at DESC);
CREATE INDEX application_place ON admission.application (tenant_id, academic_year_id, grade_id, status);
CREATE INDEX application_identity ON admission.application (tenant_id, id_type, id_number);
CREATE UNIQUE INDEX application_student ON admission.application (tenant_id, student_id) WHERE student_id IS NOT NULL;
-- ولي الأمر نفسه لا يقدّم للطفل نفسه في العام نفسه مرتين. وطلب من جوال آخر يُقبل ويُنبَّه إليه الموظف: رفضه يكشف لغريب أن للطفل طلبًا.
CREATE UNIQUE INDEX application_once ON admission.application (tenant_id, academic_year_id, phone, id_type, id_number)
    WHERE status NOT IN ('declined', 'withdrawn');

CREATE TABLE admission.attachment (
    id                   uuid PRIMARY KEY,
    tenant_id            uuid NOT NULL,
    application_id       uuid NOT NULL,
    required_document_id uuid NOT NULL,
    file_id              uuid NOT NULL,
    created_at           timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (tenant_id, application_id) REFERENCES admission.application(tenant_id, id) ON DELETE CASCADE,
    FOREIGN KEY (tenant_id, required_document_id) REFERENCES admission.required_document(tenant_id, id),
    FOREIGN KEY (tenant_id, file_id) REFERENCES files.file(tenant_id, id)
);
CREATE INDEX attachment_application ON admission.attachment (tenant_id, application_id);

CREATE TABLE admission.meeting (
    id               uuid PRIMARY KEY,
    tenant_id        uuid NOT NULL,
    application_id   uuid NOT NULL,
    kind             text NOT NULL CHECK (kind IN ('interview', 'test')),
    starts_at        timestamptz NOT NULL,
    place            text NOT NULL CHECK (length(btrim(place)) BETWEEN 2 AND 200),
    status           text NOT NULL DEFAULT 'scheduled' CHECK (status IN ('scheduled', 'attended', 'absent', 'cancelled')),
    result_note      text CHECK (length(result_note) <= 1000),                -- للمدرسة وحدها
    recorded_by      uuid NOT NULL,
    recorded_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (tenant_id, application_id) REFERENCES admission.application(tenant_id, id) ON DELETE CASCADE
);
CREATE UNIQUE INDEX meeting_one_scheduled ON admission.meeting (tenant_id, application_id) WHERE status = 'scheduled';
CREATE INDEX meeting_application ON admission.meeting (tenant_id, application_id, recorded_at DESC);

-- مسار الطلب. message يراها ولي الأمر في صفحته، وinternal_note للمدرسة وحدها.
CREATE TABLE admission.step (
    id               bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    tenant_id        uuid NOT NULL,
    application_id   uuid NOT NULL,
    kind             text NOT NULL CHECK (kind IN ('submitted', 'resubmitted', 'returned', 'meeting', 'attended', 'absent', 'waitlisted', 'accepted', 'confirmed', 'declined', 'withdrawn', 'registered')),
    message          text CHECK (length(message) <= 500),
    internal_note    text CHECK (length(internal_note) <= 1000),
    by_profile       uuid,                                                    -- فارغ: ولي الأمر
    at               timestamptz NOT NULL DEFAULT now(),
    notice_status    text CHECK (notice_status IN ('waiting', 'sent', 'failed')),
    notice_attempts  smallint NOT NULL DEFAULT 0,
    notice_next_at   timestamptz,
    FOREIGN KEY (tenant_id, application_id) REFERENCES admission.application(tenant_id, id) ON DELETE CASCADE
);
CREATE INDEX step_application ON admission.step (tenant_id, application_id, id);
CREATE INDEX step_notice ON admission.step (notice_next_at) WHERE notice_status = 'waiting';

-- ما حُذف: يثبت أن الحذف جرى ومتى، ولا يدل على صاحبه.
CREATE TABLE admission.deletion (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid NOT NULL,
    number           text,
    last_status      text NOT NULL,
    academic_year_id uuid NOT NULL,
    grade_id         uuid NOT NULL,
    submitted_at     timestamptz,
    files            smallint NOT NULL,
    reason           text NOT NULL CHECK (reason IN ('retention', 'draft_expired', 'draft_discarded')),
    deleted_at       timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX deletion_recent ON admission.deletion (tenant_id, deleted_at DESC);

DO $$
DECLARE t text;
BEGIN
    FOREACH t IN ARRAY ARRAY['settings', 'required_document', 'round', 'seats', 'phone_code', 'session', 'spent_proof', 'application', 'attachment', 'meeting', 'step', 'deletion'] LOOP
        EXECUTE format('ALTER TABLE admission.%I ENABLE ROW LEVEL SECURITY', t);
        EXECUTE format('CREATE POLICY tenant_isolation ON admission.%I USING (tenant_id = platform.current_tenant())', t);
        EXECUTE format('REVOKE ALL ON admission.%I FROM edu_app', t);
        EXECUTE format('GRANT SELECT, INSERT ON admission.%I TO edu_app', t);
    END LOOP;
    FOREACH t IN ARRAY ARRAY['settings', 'required_document', 'round', 'seats', 'phone_code', 'application', 'meeting', 'step'] LOOP
        EXECUTE format('GRANT UPDATE ON admission.%I TO edu_app', t);
    END LOOP;
    FOREACH t IN ARRAY ARRAY['seats', 'phone_code', 'session', 'spent_proof', 'application', 'attachment'] LOOP
        EXECUTE format('GRANT DELETE ON admission.%I TO edu_app', t);
    END LOOP;
END $$;

-- ---------------------------------------------------------------------
-- 4) ما يُقرأ بلا مدرسة: الصفحة العامة، والمهام. أقل ما يلزم من كل صف.
-- ---------------------------------------------------------------------
-- مدرسة بلا ميزة القبول لا صفحة لها، كأن العنوان غير موجود.
CREATE FUNCTION admission.tenant_of(p_slug text) RETURNS uuid
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT s.tenant_id FROM admission.settings s
    WHERE s.slug = p_slug AND EXISTS (SELECT 1 FROM ref.entitlement e WHERE e.tenant_id = s.tenant_id AND e.feature_code = 'sis.admissions' AND e.enabled
                                      AND e.lifecycle_state IN ('trial', 'active', 'grace'))
$$;
-- عدد الرموز لجوال في كل المدارس: من يتنقل بين صفحات المدارس لا يغرق جوالًا برسائلها.
CREATE FUNCTION admission.codes_sent(p_phone text, p_since timestamptz) RETURNS integer
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT count(*)::int FROM admission.phone_code c WHERE c.phone = p_phone AND c.created_at > p_since
$$;
CREATE FUNCTION admission.waiting_notices(p_now timestamptz) RETURNS TABLE (tenant_id uuid)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT DISTINCT s.tenant_id FROM admission.step s WHERE s.notice_status = 'waiting' AND s.notice_next_at <= p_now
$$;
-- من انتهت مدته: مسودة لم تُمس سبعة أيام، ومن اعتُذر عنه أو سحب بعد المدة، ومن بقي بلا تسجيل بعد المدة من بدء العام أو آخر حركة.
-- المدة أقصر ما قيل له يوم أرسل وما تقوله المدرسة الآن. ولا يتوقف الحذف بتوقف الميزة أو الاشتراك.
CREATE FUNCTION admission.to_delete(p_now timestamptz, p_limit integer) RETURNS TABLE (tenant_id uuid, id uuid, reason text)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT a.tenant_id, a.id, CASE a.status WHEN 'draft' THEN 'draft_expired' ELSE 'retention' END
    FROM admission.application a
    JOIN academic.academic_year y ON y.tenant_id = a.tenant_id AND y.id = a.academic_year_id
    JOIN admission.settings s ON s.tenant_id = a.tenant_id
    WHERE a.status <> 'registered' AND CASE
        WHEN a.status = 'draft' THEN a.updated_at + interval '7 days'
        WHEN a.closed_at IS NOT NULL THEN a.closed_at + least(a.retention_days, s.retention_days) * interval '1 day'
        ELSE greatest(a.updated_at, y.starts_on::timestamptz) + least(a.retention_days, s.retention_days) * interval '1 day' END <= p_now
    ORDER BY a.updated_at LIMIT p_limit
$$;
-- الرموز والجلسات والإثباتات المنتهية لا يُحتاج إليها بعد يومها.
CREATE FUNCTION admission.clear_expired(p_now timestamptz) RETURNS integer
LANGUAGE sql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    WITH c AS (DELETE FROM admission.phone_code WHERE created_at < p_now - interval '2 days' RETURNING 1),
         s AS (DELETE FROM admission.session WHERE expires_at < p_now RETURNING 1),
         p AS (DELETE FROM admission.spent_proof WHERE expires_at < p_now RETURNING 1)
    SELECT ((SELECT count(*) FROM c) + (SELECT count(*) FROM s) + (SELECT count(*) FROM p))::int
$$;
REVOKE ALL ON FUNCTION admission.tenant_of(text), admission.codes_sent(text, timestamptz), admission.waiting_notices(timestamptz),
    admission.to_delete(timestamptz, integer), admission.clear_expired(timestamptz) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION admission.tenant_of(text), admission.codes_sent(text, timestamptz), admission.waiting_notices(timestamptz),
    admission.to_delete(timestamptz, integer), admission.clear_expired(timestamptz) TO edu_app;
