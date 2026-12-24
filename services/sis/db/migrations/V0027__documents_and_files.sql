-- الشريحة 1ب، المرحلة 2: مخزن الملفات، والوثائق، والانتقال من النتائج.

-- ---------------------------------------------------------------------
-- 1) الملفات  (files)
-- ---------------------------------------------------------------------
-- المحتوى في مخزن الكائنات مشفّرًا بمفتاح لكل ملف، والمفتاح هنا مغلَّفًا بمفتاح التطبيق: فتدوير مفتاح التطبيق يغيّر الصف ولا يمس الملف،
-- ونسخة من المخزن وحده أو القاعدة وحدها لا تكشف شيئًا.
CREATE SCHEMA files;
GRANT USAGE ON SCHEMA files TO edu_app;

CREATE TABLE files.file (
    id               uuid PRIMARY KEY,
    tenant_id        uuid NOT NULL,
    purpose          text NOT NULL CHECK (purpose IN ('logo', 'document', 'batch')),
    name             text NOT NULL,                                           -- اسم التنزيل، لا مسار
    content_type     text NOT NULL CHECK (content_type IN ('application/pdf', 'image/png')),
    size_bytes       integer NOT NULL CHECK (size_bytes > 0),
    sha256           bytea NOT NULL CHECK (length(sha256) = 32),              -- المحتوى
    stored_sha256    bytea NOT NULL CHECK (length(stored_sha256) = 32),       -- ما في المخزن (مشفّرًا): تتحقق منه الاستعادة بلا مفاتيح
    wrapped_key      bytea NOT NULL,
    key_version      smallint NOT NULL,
    created_by       uuid,                                                    -- فارغ: صنعته الخدمة لولي أمر أو لدفعة
    created_at       timestamptz NOT NULL DEFAULT now(),
    expires_at       timestamptz,                                             -- ملف يعاد صنعه (دفعة للطباعة): لا يُفتح بعدها
    deleted_at       timestamptz,
    purged_at        timestamptz,                                             -- حُذف من المخزن، بعد مدة الاستعادة إلى لحظة
    UNIQUE (tenant_id, id),
    CHECK (purged_at IS NULL OR deleted_at IS NOT NULL OR expires_at IS NOT NULL)
);
CREATE INDEX file_gone ON files.file (coalesce(deleted_at, expires_at)) WHERE purged_at IS NULL AND (deleted_at IS NOT NULL OR expires_at IS NOT NULL);
CREATE INDEX file_key ON files.file (key_version) WHERE purged_at IS NULL;

ALTER TABLE files.file ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON files.file USING (tenant_id = platform.current_tenant());
-- الملف لا يُستبدل ولا يُحذف صفه: يُغلق بتاريخ
REVOKE ALL ON files.file FROM edu_app;
GRANT SELECT, INSERT, UPDATE (wrapped_key, key_version, deleted_at, purged_at) ON files.file TO edu_app;

CREATE FUNCTION files.to_purge(p_before timestamptz, p_limit integer) RETURNS TABLE (tenant_id uuid, id uuid)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT f.tenant_id, f.id FROM files.file f
    WHERE f.purged_at IS NULL AND (f.deleted_at IS NOT NULL OR f.expires_at IS NOT NULL) AND coalesce(f.deleted_at, f.expires_at) < p_before
    ORDER BY coalesce(f.deleted_at, f.expires_at) LIMIT p_limit
$$;
CREATE FUNCTION files.to_rotate(p_version smallint, p_limit integer) RETURNS TABLE (tenant_id uuid, id uuid)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT f.tenant_id, f.id FROM files.file f WHERE f.key_version <> p_version AND f.purged_at IS NULL LIMIT p_limit
$$;
REVOKE ALL ON FUNCTION files.to_purge(timestamptz, integer), files.to_rotate(smallint, integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION files.to_purge(timestamptz, integer), files.to_rotate(smallint, integer) TO edu_app;

-- ---------------------------------------------------------------------
-- 2) الوثائق  (documents)
-- ---------------------------------------------------------------------
ALTER TABLE platform.document_series DROP CONSTRAINT document_series_code_check;
ALTER TABLE platform.document_series ADD CONSTRAINT document_series_code_check CHECK (code IN ('FEE', 'CN', 'RC', 'DOC'));

CREATE SCHEMA documents;
GRANT USAGE ON SCHEMA documents TO edu_app;

CREATE TABLE documents.settings (
    tenant_id        uuid PRIMARY KEY,
    logo_file_id     uuid,
    updated_by       uuid NOT NULL,
    updated_at       timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (tenant_id, logo_file_id) REFERENCES files.file(tenant_id, id)
);

-- من يوقّع: للمدرسة كلها (بلا فرع)، أو لفرع بعينه، فمدير البنين غير مديرة البنات.
CREATE TABLE documents.signatory (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid NOT NULL,
    campus_unit_id   uuid,
    name             jsonb NOT NULL,
    title            jsonb NOT NULL,
    UNIQUE NULLS NOT DISTINCT (tenant_id, campus_unit_id)
);

-- إصدار لشعبة أو صف كامل، في الخلفية.
CREATE TABLE documents.batch (
    id               uuid PRIMARY KEY,
    tenant_id        uuid NOT NULL,
    kind             text NOT NULL CHECK (kind IN ('result_notice', 'transcript', 'enrollment', 'conduct')),
    grade_id         uuid NOT NULL,
    section_id       uuid,                                                    -- فارغ: الصف كله
    term_id          uuid,
    coursework       boolean NOT NULL DEFAULT false,                          -- إشعار أعمال الفصل لا نتيجته
    status           text NOT NULL DEFAULT 'waiting' CHECK (status IN ('waiting', 'ready', 'failed')),
    total            integer NOT NULL CHECK (total > 0),
    done             integer NOT NULL DEFAULT 0,
    skipped          integer NOT NULL DEFAULT 0,
    attempts         smallint NOT NULL DEFAULT 0,
    lease_until      timestamptz,                                             -- نسخة من الخدمة تعمل عليه الآن
    file_id          uuid,                                                    -- كل الوثائق في ملف واحد للطباعة
    created_by       uuid NOT NULL,
    created_at       timestamptz NOT NULL DEFAULT now(),
    finished_at      timestamptz,
    UNIQUE (tenant_id, id),
    CHECK ((kind = 'result_notice') = (term_id IS NOT NULL)),
    CHECK ((status = 'waiting') = (finished_at IS NULL)),
    CHECK (done + skipped <= total),
    FOREIGN KEY (tenant_id, grade_id) REFERENCES academic.grade(tenant_id, id),
    FOREIGN KEY (tenant_id, section_id) REFERENCES academic.section(tenant_id, id),
    FOREIGN KEY (tenant_id, term_id) REFERENCES academic.term(tenant_id, id),
    FOREIGN KEY (tenant_id, file_id) REFERENCES files.file(tenant_id, id)
);
CREATE INDEX batch_recent ON documents.batch (tenant_id, created_at DESC);
CREATE INDEX batch_waiting ON documents.batch (created_at) WHERE status = 'waiting';

-- وثيقة صدرت. ما طُبع منها محفوظ ملفًا ولقطةً، ولا يُعدَّل: الخطأ يُلغى وتصدر غيرها.
CREATE TABLE documents.document (
    id                  uuid PRIMARY KEY,
    tenant_id           uuid NOT NULL,
    number              text NOT NULL,                                        -- DOC-2026-000001
    kind                text NOT NULL CHECK (kind IN ('result_notice', 'transcript', 'enrollment', 'conduct', 'statement')),
    student_id          uuid NOT NULL,
    release_id          uuid,                                                 -- النتيجة المنشورة ونسختها، لإشعار النتيجة
    result_version      smallint,
    snapshot            jsonb NOT NULL,
    checks              jsonb NOT NULL,                                       -- ما تطابقه صفحة التحقق: مجموع، ومعدل، وآخر أرقام الهوية
    verify_code         text NOT NULL UNIQUE CHECK (verify_code ~ '^[0-9A-HJKMNP-TV-Z]{20}$'),   -- 100 بت عشوائية
    file_id             uuid NOT NULL,
    sha256              bytea NOT NULL CHECK (length(sha256) = 32),
    visible_to_guardian boolean NOT NULL,
    batch_id            uuid,
    issued_by           uuid,                                                 -- فارغ: نزّلها ولي الأمر من نتيجة منشورة
    issued_at           timestamptz NOT NULL DEFAULT now(),
    revoked_by          uuid,
    revoked_at          timestamptz,
    revoke_reason       text CHECK (length(btrim(revoke_reason)) >= 5),
    UNIQUE (tenant_id, number),
    UNIQUE (tenant_id, id),
    CHECK ((kind = 'result_notice') = (release_id IS NOT NULL AND result_version IS NOT NULL)),
    CHECK (num_nonnulls(revoked_by, revoked_at, revoke_reason) IN (0, 3)),
    FOREIGN KEY (tenant_id, student_id) REFERENCES student.student(tenant_id, id),
    FOREIGN KEY (tenant_id, release_id, student_id, result_version) REFERENCES assessment.result(tenant_id, release_id, student_id, version),
    FOREIGN KEY (tenant_id, file_id) REFERENCES files.file(tenant_id, id),
    FOREIGN KEY (tenant_id, batch_id) REFERENCES documents.batch(tenant_id, id)
);
-- إشعار واحد لكل نسخة نتيجة: من يطلبه ثانية يأخذ نفسه
CREATE UNIQUE INDEX document_result_once ON documents.document (tenant_id, release_id, student_id, result_version) WHERE kind = 'result_notice' AND revoked_at IS NULL;
CREATE INDEX document_student ON documents.document (tenant_id, student_id, issued_at DESC);
CREATE INDEX document_recent ON documents.document (tenant_id, issued_at DESC, id DESC);

CREATE TABLE documents.batch_item (
    tenant_id        uuid NOT NULL,
    batch_id         uuid NOT NULL,
    position         integer NOT NULL,
    student_id       uuid NOT NULL,
    document_id      uuid,
    skipped          text CHECK (skipped IN ('no_result', 'left')),
    PRIMARY KEY (tenant_id, batch_id, position),
    UNIQUE (tenant_id, batch_id, student_id),
    CHECK (num_nonnulls(document_id, skipped) <= 1),
    FOREIGN KEY (tenant_id, batch_id) REFERENCES documents.batch(tenant_id, id),
    FOREIGN KEY (tenant_id, student_id) REFERENCES student.student(tenant_id, id),
    FOREIGN KEY (tenant_id, document_id) REFERENCES documents.document(tenant_id, id)
);

-- طلب ولي الأمر من التطبيق. الرد (صدرت أو اعتُذر عنها) يصله إشعارًا.
CREATE TABLE documents.request (
    id                  uuid PRIMARY KEY,
    tenant_id           uuid NOT NULL,
    student_id          uuid NOT NULL,
    guardian_profile_id uuid NOT NULL,
    kind                text NOT NULL CHECK (kind IN ('transcript', 'enrollment', 'conduct', 'statement')),
    addressed_to        text CHECK (length(addressed_to) <= 120),
    note                text CHECK (length(note) <= 500),
    status              text NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'issued', 'declined', 'cancelled')),
    created_at          timestamptz NOT NULL DEFAULT now(),
    document_id         uuid,
    decline_reason      text CHECK (length(btrim(decline_reason)) >= 5),
    handled_by          uuid,
    handled_at          timestamptz,
    notice_status       text CHECK (notice_status IN ('waiting', 'sent', 'failed')),
    notice_attempts     smallint NOT NULL DEFAULT 0,
    notice_next_at      timestamptz,
    notice_error        text,
    UNIQUE (tenant_id, id),
    CHECK ((status = 'issued') = (document_id IS NOT NULL)),
    CHECK ((status = 'declined') = (decline_reason IS NOT NULL)),
    CHECK ((status = 'open') = (handled_at IS NULL)),
    CHECK ((status IN ('issued', 'declined')) = (notice_status IS NOT NULL)),
    FOREIGN KEY (tenant_id, student_id) REFERENCES student.student(tenant_id, id),
    FOREIGN KEY (tenant_id, document_id) REFERENCES documents.document(tenant_id, id)
);
-- كم مرة قورن ما على الورقة بالأصل في اليوم: الصفحة عامة، والعدّ للوثيقة نفسها ولكل نسخ الخدمة، فلا يُخمَّن معدل ولا رقم هوية.
CREATE TABLE documents.check_count (
    tenant_id    uuid NOT NULL,
    document_id  uuid NOT NULL,
    day          date NOT NULL,
    tries        smallint NOT NULL,
    PRIMARY KEY (tenant_id, document_id, day),
    FOREIGN KEY (tenant_id, document_id) REFERENCES documents.document(tenant_id, id)
);

CREATE UNIQUE INDEX request_open_once ON documents.request (tenant_id, student_id, guardian_profile_id, kind) WHERE status = 'open';
CREATE INDEX request_open ON documents.request (tenant_id, created_at) WHERE status = 'open';
CREATE INDEX request_notice ON documents.request (notice_next_at) WHERE notice_status = 'waiting';

DO $$
DECLARE t text;
BEGIN
    FOREACH t IN ARRAY ARRAY['settings', 'signatory', 'batch', 'document', 'batch_item', 'request', 'check_count'] LOOP
        EXECUTE format('ALTER TABLE documents.%I ENABLE ROW LEVEL SECURITY', t);
        EXECUTE format('CREATE POLICY tenant_isolation ON documents.%I USING (tenant_id = platform.current_tenant())', t);
        EXECUTE format('REVOKE ALL ON documents.%I FROM edu_app', t);
        EXECUTE format('GRANT SELECT, INSERT ON documents.%I TO edu_app', t);
    END LOOP;
END $$;
GRANT UPDATE ON documents.settings, documents.batch, documents.batch_item, documents.request, documents.check_count TO edu_app;
GRANT UPDATE, DELETE ON documents.signatory TO edu_app;
GRANT UPDATE (revoked_by, revoked_at, revoke_reason) ON documents.document TO edu_app;

-- صفحة التحقق عامة: من يمسح الرمز لا مدرسة له. الدالة تعرف المدرسة من الرمز ولا تكشف غيرها، والقراءة بعدها بعزلها.
CREATE FUNCTION documents.tenant_of(p_code text) RETURNS uuid
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT d.tenant_id FROM documents.document d WHERE d.verify_code = p_code
$$;
CREATE FUNCTION documents.waiting_batches(p_now timestamptz) RETURNS TABLE (tenant_id uuid, id uuid)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT b.tenant_id, b.id FROM documents.batch b WHERE b.status = 'waiting' AND (b.lease_until IS NULL OR b.lease_until < p_now) ORDER BY b.created_at LIMIT 20
$$;
CREATE FUNCTION documents.waiting_notices(p_now timestamptz) RETURNS TABLE (tenant_id uuid)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT DISTINCT r.tenant_id FROM documents.request r WHERE r.notice_status = 'waiting' AND r.notice_next_at <= p_now
$$;
REVOKE ALL ON FUNCTION documents.tenant_of(text), documents.waiting_batches(timestamptz), documents.waiting_notices(timestamptz) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION documents.tenant_of(text), documents.waiting_batches(timestamptz), documents.waiting_notices(timestamptz) TO edu_app;

-- ---------------------------------------------------------------------
-- 3) ما يلزم السجل الأكاديمي للثانوي  (assessment)
-- ---------------------------------------------------------------------
-- معدل سنة ثانوية لم تُنشر نتيجتها هنا: قبل استعمال النظام، أو في مدرسة أخرى. excluded: درسها خارج المملكة فلا تدخل التراكمي (4-29).
CREATE TABLE assessment.prior_year (
    tenant_id        uuid NOT NULL,
    student_id       uuid NOT NULL,
    grade_order      smallint NOT NULL CHECK (grade_order BETWEEN 10 AND 12),
    average          numeric(5,2) CHECK (average BETWEEN 0 AND 100),
    excluded         boolean NOT NULL DEFAULT false,
    school_name      text CHECK (length(school_name) <= 120),
    recorded_by      uuid NOT NULL,
    recorded_at      timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (tenant_id, student_id, grade_order),
    CHECK (excluded = (average IS NULL)),
    FOREIGN KEY (tenant_id, student_id) REFERENCES student.student(tenant_id, id)
);

-- العمل التطوعي في الثانوي: 40 ساعة بدرجتين ونصف لكل ساعة (4-22).
CREATE TABLE assessment.volunteer_work (
    id               uuid PRIMARY KEY,
    tenant_id        uuid NOT NULL,
    student_id       uuid NOT NULL,
    activity         text NOT NULL CHECK (length(btrim(activity)) BETWEEN 2 AND 200),
    done_on          date NOT NULL,
    hours            numeric(4,1) NOT NULL CHECK (hours > 0 AND hours <= 200),
    recorded_by      uuid NOT NULL,
    recorded_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (tenant_id, student_id) REFERENCES student.student(tenant_id, id)
);
CREATE INDEX volunteer_student ON assessment.volunteer_work (tenant_id, student_id, done_on);

DO $$
DECLARE t text;
BEGIN
    FOREACH t IN ARRAY ARRAY['prior_year', 'volunteer_work'] LOOP
        EXECUTE format('ALTER TABLE assessment.%I ENABLE ROW LEVEL SECURITY', t);
        EXECUTE format('CREATE POLICY tenant_isolation ON assessment.%I USING (tenant_id = platform.current_tenant())', t);
        EXECUTE format('GRANT SELECT, INSERT, UPDATE, DELETE ON assessment.%I TO edu_app', t);
    END LOOP;
END $$;

-- ---------------------------------------------------------------------
-- 4) الانتقال من النتائج  (student)
-- ---------------------------------------------------------------------
-- الترفيع صار قرارًا يُحفظ أيضًا: من اقترحت نتيجته الإعادة أو لم تُحسم قد تقرر المدرسة ترفيعه.
ALTER TABLE student.rollover_exception DROP CONSTRAINT rollover_exception_action_check;
ALTER TABLE student.rollover_exception ADD CONSTRAINT rollover_exception_action_check CHECK (action IN ('promote', 'repeat', 'leave'));
