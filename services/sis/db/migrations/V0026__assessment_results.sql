-- الشريحة 1ب، المرحلة 1: التقييم والنتائج، بقواعد docs/assessment-rules-ar.md.
-- جداول الأساس الثلاثة لم يستخدمها كود، وليس فيها بيانات. وتُستبدل بنموذج القواعد المعتمدة.
DROP TABLE assessment.score, assessment.component, assessment.results_release;

-- قواعد الصف في عام: على ماذا يُحكم، والنهاية الصغرى، وسلم التقديرات، ووزن المواظبة والسلوك في المعدل.
CREATE TABLE assessment.policy (
    tenant_id          uuid NOT NULL,
    academic_year_id   uuid NOT NULL,
    grade_id           uuid NOT NULL,
    basis              text NOT NULL CHECK (basis IN ('year', 'term')),       -- متوسط الفصول، أو كل فصل وحده (الثانوي)
    scale              text NOT NULL CHECK (scale IN ('basic', 'secondary')),
    has_average        boolean NOT NULL DEFAULT true,                         -- لا معدل للأول والثاني
    pass_mark          smallint NOT NULL DEFAULT 50 CHECK (pass_mark BETWEEN 1 AND 100),
    final_min_percent  smallint NOT NULL DEFAULT 20 CHECK (final_min_percent BETWEEN 0 AND 100),
    attendance_periods smallint NOT NULL DEFAULT 5 CHECK (attendance_periods BETWEEN 0 AND 40),
    conduct_periods    smallint NOT NULL DEFAULT 5 CHECK (conduct_periods BETWEEN 0 AND 40),
    PRIMARY KEY (tenant_id, academic_year_id, grade_id),
    FOREIGN KEY (tenant_id, academic_year_id) REFERENCES academic.academic_year(tenant_id, id),
    FOREIGN KEY (tenant_id, grade_id) REFERENCES academic.grade(tenant_id, id)
);

-- مادة في صف في فصل: نوعها وتوزيع المئة. تُقفل بأول رصد فيها.
CREATE TABLE assessment.plan (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid NOT NULL,
    term_id          uuid NOT NULL,
    grade_id         uuid NOT NULL,
    subject_id       uuid NOT NULL,
    position         smallint NOT NULL,
    model            text NOT NULL CHECK (model IN ('final', 'formative', 'levels')),
    tasks_max        smallint NOT NULL,
    tests_max        smallint NOT NULL,
    final_max        smallint NOT NULL,
    weekly_periods   smallint CHECK (weekly_periods BETWEEN 1 AND 40),        -- فارغ: لم تدخله المدرسة، فلا معدل
    in_average       boolean NOT NULL DEFAULT true,                           -- خارج خطة الوزارة: تظهر ولا تدخل المعدل
    is_extended      boolean NOT NULL DEFAULT false,                          -- ممتدة على الفصول (الثانوي): ينجح بمتوسطها إن كان أصلح له
    UNIQUE (tenant_id, term_id, grade_id, subject_id),
    UNIQUE (tenant_id, id),
    CHECK (tasks_max >= 0 AND tests_max >= 0 AND final_max >= 0),
    CHECK (CASE model WHEN 'levels' THEN tasks_max + tests_max + final_max = 0
                      WHEN 'final' THEN tasks_max + tests_max + final_max = 100 AND final_max > 0
                      ELSE tasks_max + tests_max = 100 AND final_max = 0 END),
    FOREIGN KEY (tenant_id, term_id) REFERENCES academic.term(tenant_id, id),
    FOREIGN KEY (tenant_id, grade_id) REFERENCES academic.grade(tenant_id, id),
    FOREIGN KEY (tenant_id, subject_id) REFERENCES academic.subject(tenant_id, id)
);

-- خانة رصد. درجة المكوّن = مجموع ما حصل عليه ÷ مجموع خاناته × درجته: فخانتان من 20 في مكوّن من 20 متوسط، وخانتان من 30 في 60 مجموع.
CREATE TABLE assessment.item (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid NOT NULL,
    plan_id          uuid NOT NULL,
    part             text NOT NULL CHECK (part IN ('mid', 'end')),            -- أعمال الفصل، أو نهاية الفصل
    component        text NOT NULL CHECK (component IN ('tasks', 'tests', 'final', 'level')),
    position         smallint NOT NULL,
    name             jsonb NOT NULL,
    max_score        numeric(5,2) CHECK (max_score > 0),
    UNIQUE (tenant_id, id),
    CHECK ((component = 'level') = (max_score IS NULL)),
    CHECK (component <> 'final' OR part = 'end'),
    FOREIGN KEY (tenant_id, plan_id) REFERENCES assessment.plan(tenant_id, id) ON DELETE CASCADE
);
CREATE INDEX item_plan ON assessment.item (tenant_id, plan_id, part, position);
CREATE UNIQUE INDEX item_one_final ON assessment.item (tenant_id, plan_id) WHERE component = 'final';

-- كشف شعبة في مادة: المعلم يرصد ويرفع، والوكيل يعتمد أو يعيد بملاحظة.
CREATE TABLE assessment.sheet (
    id               uuid PRIMARY KEY,
    tenant_id        uuid NOT NULL,
    section_id       uuid NOT NULL,
    plan_id          uuid NOT NULL,
    part             text NOT NULL CHECK (part IN ('mid', 'end')),
    status           text NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'submitted', 'approved')),
    version          integer NOT NULL DEFAULT 1,
    saved_by         uuid NOT NULL,
    saved_at         timestamptz NOT NULL DEFAULT now(),
    submitted_by     uuid,
    submitted_at     timestamptz,
    return_note      text,                                                    -- آخر إعادة، تبقى ظاهرة حتى يُرفع ثانية
    returned_by      uuid,
    returned_at      timestamptz,
    approved_by      uuid,
    approved_at      timestamptz,
    UNIQUE (tenant_id, section_id, plan_id, part),
    UNIQUE (tenant_id, id),
    CHECK ((status = 'approved') = (approved_at IS NOT NULL)),
    CHECK (status = 'open' OR submitted_at IS NOT NULL),
    FOREIGN KEY (tenant_id, section_id) REFERENCES academic.section(tenant_id, id),
    FOREIGN KEY (tenant_id, plan_id) REFERENCES assessment.plan(tenant_id, id)
);
CREATE INDEX sheet_plan ON assessment.sheet (tenant_id, plan_id);

-- لا صف: لم تُرصد. absence: غائب بلا عذر (صفر في أعمال الفصل، ومكمل في النهائي) أو بعذر (لا تُحسب الخانة عليه).
CREATE TABLE assessment.score (
    tenant_id        uuid NOT NULL,
    item_id          uuid NOT NULL,
    student_id       uuid NOT NULL,
    sheet_id         uuid NOT NULL,
    score            numeric(5,2) CHECK (score >= 0),
    absence          text CHECK (absence IN ('absent', 'excused')),
    level            text CHECK (level IN ('distinguished', 'advanced', 'proficient', 'not_met')),
    note             text,
    PRIMARY KEY (tenant_id, student_id, item_id),
    CHECK (num_nonnulls(score, absence, level) = 1),
    FOREIGN KEY (tenant_id, item_id) REFERENCES assessment.item(tenant_id, id),
    FOREIGN KEY (tenant_id, sheet_id) REFERENCES assessment.sheet(tenant_id, id),
    FOREIGN KEY (tenant_id, student_id) REFERENCES student.student(tenant_id, id)
);
CREATE INDEX score_sheet ON assessment.score (tenant_id, sheet_id);

-- الدور الثاني والتعثر. kept ما يحتفظ به الطالب من درجته، وscore ما حصل عليه من out_of.
CREATE TABLE assessment.retake (
    id               uuid PRIMARY KEY,
    tenant_id        uuid NOT NULL,
    student_id       uuid NOT NULL,
    plan_id          uuid NOT NULL,
    section_id       uuid NOT NULL,
    release_term_id  uuid NOT NULL,                                           -- الفصل الذي نُشرت نتيجته فأوجبته، وتُنشر نتيجته معه
    round            text NOT NULL CHECK (round IN ('second', 'carry')),
    reason           text NOT NULL CHECK (reason IN ('failed', 'absent', 'excused', 'term_missed')),
    out_of           smallint NOT NULL CHECK (out_of BETWEEN 1 AND 100),
    kept             numeric(6,3) NOT NULL CHECK (kept >= 0),
    score            numeric(5,2) CHECK (score >= 0),
    is_absent        boolean NOT NULL DEFAULT false,
    status           text NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'entered', 'approved')),
    entered_by       uuid,
    entered_at       timestamptz,
    approved_by      uuid,
    approved_at      timestamptz,
    return_note      text,                                                    -- أعاده الوكيل قبل النشر بملاحظة
    UNIQUE (tenant_id, student_id, plan_id, round),
    UNIQUE (tenant_id, id),
    CHECK (score IS NULL OR score <= out_of),
    CHECK ((status = 'open') = (score IS NULL AND NOT is_absent)),
    CHECK (NOT (is_absent AND score IS NOT NULL)),
    CHECK ((status = 'approved') = (approved_at IS NOT NULL)),
    FOREIGN KEY (tenant_id, student_id) REFERENCES student.student(tenant_id, id),
    FOREIGN KEY (tenant_id, plan_id) REFERENCES assessment.plan(tenant_id, id),
    FOREIGN KEY (tenant_id, section_id) REFERENCES academic.section(tenant_id, id),
    FOREIGN KEY (tenant_id, release_term_id) REFERENCES academic.term(tenant_id, id)
);
CREATE INDEX retake_section ON assessment.retake (tenant_id, section_id, release_term_id, round);

-- تغيير درجة معتمدة: بسبب مكتوب، ومن غيّرها، والقيمتان. لا يُعدَّل ولا يُحذف.
CREATE TABLE assessment.correction (
    id               uuid PRIMARY KEY,
    tenant_id        uuid NOT NULL,
    item_id          uuid,                                                    -- خانة في كشف، أو اختبار دور ثانٍ
    retake_id        uuid,
    student_id       uuid NOT NULL,
    old_value        jsonb,                                                   -- فارغ: لم تكن مرصودة
    new_value        jsonb NOT NULL,
    reason           text NOT NULL CHECK (length(btrim(reason)) >= 5),
    after_publish    boolean NOT NULL,
    corrected_by     uuid NOT NULL,
    corrected_at     timestamptz NOT NULL DEFAULT now(),
    transaction_id   xid8 NOT NULL DEFAULT pg_current_xact_id(),
    CHECK (num_nonnulls(item_id, retake_id) = 1),
    FOREIGN KEY (tenant_id, retake_id) REFERENCES assessment.retake(tenant_id, id),
    FOREIGN KEY (tenant_id, item_id) REFERENCES assessment.item(tenant_id, id),
    FOREIGN KEY (tenant_id, student_id) REFERENCES student.student(tenant_id, id)
);
CREATE INDEX correction_student ON assessment.correction (tenant_id, student_id, item_id);

-- القاعدة نفسها تمنع تغيير درجة في كشف معتمد إلا ومعه سطر تصحيح لها في المعاملة ذاتها، مهما كان الكود الذي يكتب.
CREATE FUNCTION assessment.guard_score() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE r assessment.score;
BEGIN
    FOREACH r IN ARRAY CASE TG_OP WHEN 'INSERT' THEN ARRAY[NEW] WHEN 'DELETE' THEN ARRAY[OLD] ELSE ARRAY[OLD, NEW] END LOOP
        IF EXISTS (SELECT 1 FROM assessment.sheet s WHERE s.tenant_id = r.tenant_id AND s.id = r.sheet_id AND s.status = 'approved')
           AND NOT EXISTS (SELECT 1 FROM assessment.correction c WHERE c.tenant_id = r.tenant_id AND c.student_id = r.student_id AND c.item_id = r.item_id
                           AND c.transaction_id = pg_current_xact_id()) THEN
            RAISE EXCEPTION 'an approved score changes only with a recorded reason' USING ERRCODE = '23514', CONSTRAINT = 'score_approved';
        END IF;
    END LOOP;
    RETURN CASE TG_OP WHEN 'DELETE' THEN OLD ELSE NEW END;
END $$;
CREATE TRIGGER guard_score BEFORE INSERT OR UPDATE OR DELETE ON assessment.score FOR EACH ROW EXECUTE FUNCTION assessment.guard_score();

-- درجة السلوك: 80 إيجابي تبدأ كاملة، و20 متميز تُكتسب. لا صف: 80 بلا إضافة.
CREATE TABLE assessment.conduct (
    tenant_id        uuid NOT NULL,
    term_id          uuid NOT NULL,
    student_id       uuid NOT NULL,
    positive         smallint NOT NULL CHECK (positive BETWEEN 0 AND 80),
    distinguished    smallint NOT NULL CHECK (distinguished BETWEEN 0 AND 20),
    note             text,
    saved_by         uuid NOT NULL,
    saved_at         timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (tenant_id, term_id, student_id),
    FOREIGN KEY (tenant_id, term_id) REFERENCES academic.term(tenant_id, id),
    FOREIGN KEY (tenant_id, student_id) REFERENCES student.student(tenant_id, id)
);

-- نشر شعبة. يُنتج ResultsPublished.
CREATE TABLE assessment.release (
    id               uuid PRIMARY KEY,
    tenant_id        uuid NOT NULL,
    term_id          uuid NOT NULL,
    section_id       uuid NOT NULL,
    kind             text NOT NULL CHECK (kind IN ('mid', 'end', 'second', 'carry')),
    student_count    integer NOT NULL CHECK (student_count > 0),
    published_at     timestamptz NOT NULL DEFAULT now(),
    published_by     uuid NOT NULL,
    UNIQUE (tenant_id, term_id, section_id, kind),
    UNIQUE (tenant_id, id),
    FOREIGN KEY (tenant_id, term_id) REFERENCES academic.term(tenant_id, id),
    FOREIGN KEY (tenant_id, section_id) REFERENCES academic.section(tenant_id, id)
);

-- ما يراه ولي الأمر: نسخة ثابتة وقت النشر. التصحيح بعده يضيف نسخة أحدث، ولا يمس القديمة.
CREATE TABLE assessment.result (
    tenant_id        uuid NOT NULL,
    release_id       uuid NOT NULL,
    student_id       uuid NOT NULL,
    version          smallint NOT NULL DEFAULT 1,
    outcome          text NOT NULL CHECK (outcome IN ('in_progress', 'passed', 'retake', 'carry', 'promoted', 'repeat')),
    average          numeric(5,2),
    detail           jsonb NOT NULL,
    published_at     timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (tenant_id, release_id, student_id, version),
    FOREIGN KEY (tenant_id, release_id) REFERENCES assessment.release(tenant_id, id),
    FOREIGN KEY (tenant_id, student_id) REFERENCES student.student(tenant_id, id)
);
CREATE INDEX result_student ON assessment.result (tenant_id, student_id);

CREATE TABLE assessment.notice (
    id                  uuid PRIMARY KEY,
    tenant_id           uuid NOT NULL,
    release_id          uuid NOT NULL,
    student_id          uuid NOT NULL,
    result_version      smallint NOT NULL,
    guardian_profile_id uuid NOT NULL,
    template_code       text NOT NULL CHECK (template_code IN ('results.coursework', 'results.term', 'results.second_round', 'results.corrected')),
    created_at          timestamptz NOT NULL DEFAULT now(),
    status              text NOT NULL DEFAULT 'waiting' CHECK (status IN ('waiting', 'sent', 'failed')),
    attempts            smallint NOT NULL DEFAULT 0,
    next_attempt_at     timestamptz NOT NULL DEFAULT now(),
    finished_at         timestamptz,
    error               text,
    UNIQUE (tenant_id, release_id, student_id, result_version),
    CHECK ((status = 'waiting') = (finished_at IS NULL)),
    FOREIGN KEY (tenant_id, release_id) REFERENCES assessment.release(tenant_id, id),
    FOREIGN KEY (tenant_id, student_id) REFERENCES student.student(tenant_id, id)
);
CREATE INDEX notice_waiting ON assessment.notice (next_attempt_at) WHERE status = 'waiting';

DO $$
DECLARE t text;
BEGIN
    FOREACH t IN ARRAY ARRAY['policy', 'plan', 'item', 'sheet', 'score', 'correction', 'retake', 'conduct', 'release', 'result', 'notice'] LOOP
        EXECUTE format('ALTER TABLE assessment.%I ENABLE ROW LEVEL SECURITY', t);
        EXECUTE format('CREATE POLICY tenant_isolation ON assessment.%I USING (tenant_id = platform.current_tenant())', t);
        -- التصحيح والنشر ونسخه سجل: لا تعديل ولا حذف
        EXECUTE format('GRANT SELECT, INSERT%s ON assessment.%I TO edu_app',
            CASE WHEN t IN ('correction', 'release', 'result') THEN '' ELSE ', UPDATE, DELETE' END, t);
        EXECUTE format('REVOKE %s ON assessment.%I FROM edu_app',
            CASE WHEN t IN ('correction', 'release', 'result') THEN 'UPDATE, DELETE, TRUNCATE' ELSE 'TRUNCATE' END, t);
        EXECUTE format('ALTER TABLE assessment.%I SET (autovacuum_analyze_scale_factor = 0.02, autovacuum_analyze_threshold = 500)', t);
    END LOOP;
END $$;

CREATE FUNCTION assessment.waiting_notices(p_now timestamptz) RETURNS TABLE (tenant_id uuid)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT n.tenant_id FROM assessment.notice n WHERE n.status = 'waiting' AND n.next_attempt_at <= p_now
    GROUP BY n.tenant_id ORDER BY min(n.next_attempt_at)
$$;
REVOKE ALL ON FUNCTION assessment.waiting_notices(timestamptz) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION assessment.waiting_notices(timestamptz) TO edu_app;
