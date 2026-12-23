-- الشريحة 1أ، المرحلة 2: الاستيراد من Excel، وإعادة التسجيل السنوي، والحالات، وقراءة الاستخدام اليومية.

-- ملاحظة قصيرة مع تغيير الحالة (اسم المدرسة المنقول إليها مثلًا). لا تدخل أي حدث.
ALTER TABLE student.status_history ADD COLUMN note text CHECK (length(note) <= 200);

-- ملف مرفوع: يُفحص ويُراجَع ثم يُستورد كله أو لا يُستورد منه شيء.
CREATE TABLE student.import_batch (
    id               uuid PRIMARY KEY,
    tenant_id        uuid NOT NULL,
    academic_year_id uuid NOT NULL,
    file_name        text NOT NULL,
    status           text NOT NULL DEFAULT 'checked' CHECK (status IN ('checked', 'completed')),
    header_row       integer NOT NULL,
    columns          jsonb NOT NULL,          -- رؤوس الأعمدة كما في الملف
    mapping          jsonb NOT NULL,          -- حقلنا ← ترتيب العمود
    total_rows       integer NOT NULL,
    ready_rows       integer NOT NULL DEFAULT 0,
    warning_rows     integer NOT NULL DEFAULT 0,
    error_rows       integer NOT NULL DEFAULT 0,
    skipped_rows     integer NOT NULL DEFAULT 0,
    created_by       uuid NOT NULL,
    created_at       timestamptz NOT NULL DEFAULT now(),
    completed_by     uuid,
    completed_at     timestamptz,
    UNIQUE (tenant_id, id),
    FOREIGN KEY (tenant_id, academic_year_id) REFERENCES academic.academic_year(tenant_id, id),
    CHECK ((status = 'completed') = (completed_at IS NOT NULL))
);
CREATE INDEX import_batch_recent ON student.import_batch (tenant_id, created_at DESC);

-- صفوف الملف حتى يُعتمد. فيها أسماء وهويات وجوالات، فتُحذف مع الاعتماد، وتُحذف الملفات المتروكة بعد 30 يومًا.
CREATE TABLE student.import_row (
    tenant_id        uuid NOT NULL,
    import_id        uuid NOT NULL,
    row_number       integer NOT NULL,        -- كما في Excel
    cells            jsonb NOT NULL,
    outcome          text NOT NULL CHECK (outcome IN ('ready', 'warning', 'error', 'skipped')),
    issues           jsonb NOT NULL DEFAULT '[]',
    PRIMARY KEY (tenant_id, import_id, row_number),
    FOREIGN KEY (tenant_id, import_id) REFERENCES student.import_batch(tenant_id, id) ON DELETE CASCADE
);

-- إعادة التسجيل السنوي: الافتراضي ترفيع كل طالب للصف التالي، وهنا من يُستثنى منه. تُحفظ أثناء المراجعة.
CREATE TABLE student.rollover_exception (
    tenant_id        uuid NOT NULL,
    to_year_id       uuid NOT NULL,
    student_id       uuid NOT NULL,
    action           text NOT NULL CHECK (action IN ('repeat', 'leave')),
    recorded_by      uuid NOT NULL,
    recorded_at      timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (tenant_id, to_year_id, student_id),
    FOREIGN KEY (tenant_id, to_year_id) REFERENCES academic.academic_year(tenant_id, id),
    FOREIGN KEY (tenant_id, student_id) REFERENCES student.student(tenant_id, id)
);

-- ما اعتُمد، ومن اعتمده. عام واحد يُنتقل إليه مرة واحدة.
CREATE TABLE student.rollover (
    tenant_id        uuid NOT NULL,
    to_year_id       uuid NOT NULL,
    from_year_id     uuid NOT NULL,
    promoted         integer NOT NULL,
    repeated         integer NOT NULL,
    graduated        integer NOT NULL,
    left_school      integer NOT NULL,
    placed           integer NOT NULL,
    approved_by      uuid NOT NULL,
    approved_at      timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (tenant_id, to_year_id),
    FOREIGN KEY (tenant_id, to_year_id) REFERENCES academic.academic_year(tenant_id, id),
    FOREIGN KEY (tenant_id, from_year_id) REFERENCES academic.academic_year(tenant_id, id)
);

-- آخر ما وصل النواة من عدد المسجلين في كل يوم.
CREATE TABLE student.usage_report (
    tenant_id        uuid NOT NULL,
    measured_on      date NOT NULL,
    value            integer NOT NULL,
    sent_at          timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (tenant_id, measured_on)
);

DO $$
DECLARE t text;
BEGIN
    FOREACH t IN ARRAY ARRAY['import_batch', 'import_row', 'rollover_exception', 'rollover', 'usage_report'] LOOP
        EXECUTE format('ALTER TABLE student.%I ENABLE ROW LEVEL SECURITY', t);
        EXECUTE format('CREATE POLICY tenant_isolation ON student.%I USING (tenant_id = platform.current_tenant())', t);
        EXECUTE format('GRANT SELECT, INSERT, UPDATE, DELETE ON student.%I TO edu_app', t);
    END LOOP;
END $$;

-- الانتقال من عام لعام: القديم يُغلق والجديد يُفتح في معاملة المستدعي. تنادي وحدة الطلاب هذه الدالة ولا تكتب في
-- schema «academic» بنفسها. تعيد false إن لم يكن الأول مفتوحًا والثاني مخططًا بعده.
CREATE FUNCTION academic.turn_year(p_from uuid, p_to uuid)
RETURNS boolean
LANGUAGE plpgsql AS $$
BEGIN
    PERFORM 1 FROM academic.academic_year WHERE id IN (p_from, p_to) ORDER BY id FOR UPDATE;
    IF NOT EXISTS (SELECT 1 FROM academic.academic_year f JOIN academic.academic_year t ON t.tenant_id = f.tenant_id
                   WHERE f.id = p_from AND t.id = p_to AND f.status = 'open' AND t.status = 'planned' AND t.starts_on > f.starts_on) THEN
        RETURN false;
    END IF;
    UPDATE academic.academic_year SET status = 'closed' WHERE id = p_from;
    UPDATE academic.academic_year SET status = 'open' WHERE id = p_to;
    RETURN true;
END $$;
GRANT EXECUTE ON FUNCTION academic.turn_year(uuid, uuid) TO edu_app;

-- المهام التي تعمل لكل المدارس (كما في V0015): كل دالة تكشف أقل ما تحتاجه مهمتها.
-- عدد المسجلين اليوم بتوقيت كل مدرسة، لمن لم تصل النواة قيمته الحالية بعد.
CREATE FUNCTION student.usage_to_report()
RETURNS TABLE (tenant_id uuid, measured_on date, value integer)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    WITH today AS (
        SELECT o.tenant_id, (now() AT TIME ZONE o.timezone)::date AS measured_on,
               (SELECT count(*) FROM student.student s WHERE s.tenant_id = o.tenant_id AND s.status = 'enrolled')::integer AS value
        FROM ref.organization o
    )
    SELECT t.tenant_id, t.measured_on, t.value FROM today t
    WHERE NOT EXISTS (SELECT 1 FROM student.usage_report r
                      WHERE r.tenant_id = t.tenant_id AND r.measured_on = t.measured_on AND r.value = t.value)
$$;
REVOKE ALL ON FUNCTION student.usage_to_report() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION student.usage_to_report() TO edu_app;

-- ملفات رُفعت ولم تُعتمد خلال 30 يومًا: تُحذف بصفوفها.
CREATE FUNCTION student.delete_abandoned_imports()
RETURNS integer
LANGUAGE sql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    WITH gone AS (
        DELETE FROM student.import_batch WHERE status <> 'completed' AND created_at < now() - interval '30 days' RETURNING 1
    )
    SELECT count(*)::integer FROM gone
$$;
REVOKE ALL ON FUNCTION student.delete_abandoned_imports() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION student.delete_abandoned_imports() TO edu_app;
