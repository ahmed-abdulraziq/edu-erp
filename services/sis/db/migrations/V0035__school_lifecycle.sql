-- الشريحة 1ب، المرحلة 6: تصدير بيانات المدرسة كاملة، وحذفها بعد انتهاء الاحتفاظ، وأرشيف فواتيرها ست سنوات.
-- الحذف دالة واحدة في القاعدة: تتحقق من الشروط بنفسها، وتحذف كل جدول فيه tenant_id بترتيب روابطه، ثم تعدّ ما بقي. جدول جديد يدخل فيها من يومه.

CREATE SCHEMA lifecycle;
GRANT USAGE ON SCHEMA lifecycle TO edu_app;

-- ---------------------------------------------------------------------
-- 1) التصدير
-- ---------------------------------------------------------------------
CREATE TABLE lifecycle.export (
    id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id     uuid NOT NULL DEFAULT platform.current_tenant(),
    status        text NOT NULL DEFAULT 'waiting' CHECK (status IN ('waiting', 'done', 'failed')),
    requested_by  uuid NOT NULL,
    requested_at  timestamptz NOT NULL DEFAULT now(),
    attempts      smallint NOT NULL DEFAULT 0,
    lease_until   timestamptz,
    parts         jsonb NOT NULL DEFAULT '[]',  -- [{file_id, name, size}]
    rows          bigint,
    files         int,
    finished_at   timestamptz,
    expires_at    timestamptz,
    CHECK ((status = 'done') = (expires_at IS NOT NULL))
);
CREATE UNIQUE INDEX export_one_waiting ON lifecycle.export (tenant_id) WHERE status = 'waiting';
CREATE INDEX export_recent ON lifecycle.export (tenant_id, requested_at DESC);

-- ---------------------------------------------------------------------
-- 2) الحذف: سجله يبقى بعده، بأعداد لا بأسماء
-- ---------------------------------------------------------------------
CREATE TABLE lifecycle.deletion (
    request_id          uuid PRIMARY KEY,
    tenant_id           uuid NOT NULL UNIQUE,
    requested_by        uuid NOT NULL,
    approved_by         uuid NOT NULL,
    retention_ended_on  date NOT NULL,
    status              text NOT NULL DEFAULT 'approved' CHECK (status IN ('approved', 'purged', 'done')),
    counts              jsonb NOT NULL DEFAULT '{}',
    files               int NOT NULL DEFAULT 0,
    archived_documents  int NOT NULL DEFAULT 0,
    archive_until       date,
    received_at         timestamptz NOT NULL DEFAULT now(),
    purged_at           timestamptz,
    finished_at         timestamptz,
    CHECK (requested_by <> approved_by)
);

-- محتوى الملفات في المخزن: يُحذف بعد الصفوف، ومعرّف كل ملف يبقى حتى يُحذف محتواه، فانقطاع بينهما لا يترك ملفًا.
CREATE TABLE lifecycle.deletion_file (
    tenant_id uuid NOT NULL,
    file_id   uuid NOT NULL,
    PRIMARY KEY (tenant_id, file_id)
);

DO $$
DECLARE t text;
BEGIN
    FOREACH t IN ARRAY ARRAY['export', 'deletion', 'deletion_file'] LOOP
        EXECUTE format('ALTER TABLE lifecycle.%I ENABLE ROW LEVEL SECURITY', t);
        EXECUTE format('CREATE POLICY tenant_isolation ON lifecycle.%I USING (tenant_id = platform.current_tenant()) WITH CHECK (tenant_id = platform.current_tenant())', t);
    END LOOP;
END $$;
GRANT SELECT, INSERT, UPDATE ON lifecycle.export TO edu_app;
GRANT SELECT, INSERT, UPDATE ON lifecycle.deletion TO edu_app;
GRANT SELECT, DELETE ON lifecycle.deletion_file TO edu_app;

CREATE FUNCTION lifecycle.waiting_exports(p_now timestamptz) RETURNS TABLE (tenant_id uuid, id uuid)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT e.tenant_id, e.id FROM lifecycle.export e WHERE e.status = 'waiting' AND (e.lease_until IS NULL OR e.lease_until < p_now) ORDER BY e.requested_at
$$;
CREATE FUNCTION lifecycle.open_deletions() RETURNS TABLE (tenant_id uuid)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT d.tenant_id FROM lifecycle.deletion d WHERE d.status <> 'done' ORDER BY d.received_at
$$;

-- ---------------------------------------------------------------------
-- 3) أرشيف الفواتير الإلكترونية يحمل ملف كل مستند نفسه: ما يشير إليه يُحذف مع المدرسة
-- ---------------------------------------------------------------------
ALTER TABLE einvoice.retained_document
    ADD COLUMN xml_gzip bytea,
    ADD COLUMN seller_name text,
    ADD COLUMN environment text,
    ADD COLUMN status text;

CREATE OR REPLACE FUNCTION einvoice.archive_tenant(p_tenant uuid) RETURNS integer LANGUAGE sql AS $$
    WITH ins AS (
        INSERT INTO einvoice.retained_document
            (tenant_id, icv, document_type, document_number, uuid, issued_on, seller_vat_no, total, invoice_hash, previous_hash, xml_ref,
             xml_gzip, seller_name, environment, status)
        SELECT z.tenant_id, z.icv, z.document_type, COALESCE(i.number, c.number), z.uuid, z.issued_on,
               COALESCE(e.vat_number, s.vat_registration_no), COALESCE(i.total, c.total), z.invoice_hash, z.previous_hash, z.xml_ref,
               f.xml_gzip, e.registration_name, z.environment, z.status
        FROM einvoice.zatca_document z
        LEFT JOIN einvoice.document_file f ON f.tenant_id = z.tenant_id AND f.icv = z.icv
        LEFT JOIN fees.invoice i ON i.tenant_id = z.tenant_id AND i.id = z.invoice_id
        LEFT JOIN fees.credit_note c ON c.tenant_id = z.tenant_id AND c.id = z.credit_note_id
        LEFT JOIN fees.settings s ON s.tenant_id = z.tenant_id
        LEFT JOIN einvoice.seller e ON e.tenant_id = z.tenant_id
        WHERE z.tenant_id = p_tenant
        ON CONFLICT DO NOTHING
        RETURNING 1)
    SELECT count(*)::int FROM ins
$$;

-- الملف يُحذف مع المدرسة إن كانت نسخته في الأرشيف، لا قبل ذلك
CREATE OR REPLACE FUNCTION einvoice.guard_file() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP = 'DELETE' AND EXISTS (SELECT 1 FROM einvoice.retained_document r WHERE r.tenant_id = OLD.tenant_id AND r.icv = OLD.icv
            AND (r.retain_until <= current_date OR (platform.purging(OLD.tenant_id) AND r.xml_gzip = OLD.xml_gzip))) THEN
        RETURN OLD;
    END IF;
    RAISE EXCEPTION 'e-invoice file % is kept for the retention period', OLD.icv;
END $$;

CREATE OR REPLACE FUNCTION fees.check_installments() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE s numeric;
BEGIN
    IF platform.purging(COALESCE(NEW.tenant_id, OLD.tenant_id)) THEN RETURN NULL; END IF;
    SELECT COALESCE(sum(percent), 0) INTO s FROM fees.installment
        WHERE tenant_id = COALESCE(NEW.tenant_id, OLD.tenant_id) AND plan_id = COALESCE(NEW.plan_id, OLD.plan_id);
    IF s <> 100 AND EXISTS (SELECT 1 FROM fees.installment_plan
                            WHERE tenant_id = COALESCE(NEW.tenant_id, OLD.tenant_id) AND id = COALESCE(NEW.plan_id, OLD.plan_id)) THEN
        RAISE EXCEPTION 'installment percents sum to %, not 100', s;
    END IF;
    RETURN NULL;
END $$;

CREATE OR REPLACE FUNCTION assessment.guard_score() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE r assessment.score;
BEGIN
    IF TG_OP = 'DELETE' AND platform.purging(OLD.tenant_id) THEN RETURN OLD; END IF;
    FOREACH r IN ARRAY CASE TG_OP WHEN 'INSERT' THEN ARRAY[NEW] WHEN 'DELETE' THEN ARRAY[OLD] ELSE ARRAY[OLD, NEW] END LOOP
        IF EXISTS (SELECT 1 FROM assessment.sheet s WHERE s.tenant_id = r.tenant_id AND s.id = r.sheet_id AND s.status = 'approved')
           AND NOT EXISTS (SELECT 1 FROM assessment.correction c WHERE c.tenant_id = r.tenant_id AND c.student_id = r.student_id AND c.item_id = r.item_id
                           AND c.transaction_id = pg_current_xact_id()) THEN
            RAISE EXCEPTION 'an approved score changes only with a recorded reason' USING ERRCODE = '23514', CONSTRAINT = 'score_approved';
        END IF;
    END LOOP;
    RETURN CASE TG_OP WHEN 'DELETE' THEN OLD ELSE NEW END;
END $$;

-- ---------------------------------------------------------------------
-- 4) الحذف نفسه
-- ---------------------------------------------------------------------
-- ما يبقى بعد حذف مدرسة: أرشيف فواتيرها، وسجل حذفها، ومرحلة اشتراكها (تمنع كل كتابة باسمها). لا اسم شخص في أيها.
CREATE FUNCTION lifecycle.kept_tables() RETURNS text[] LANGUAGE sql IMMUTABLE AS $$
    SELECT ARRAY['einvoice.retained_document', 'lifecycle.deletion', 'lifecycle.deletion_file', 'ref.entitlement']
$$;

CREATE FUNCTION lifecycle.purge(p_tenant uuid, p_today date) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
    v_request lifecycle.deletion;
    v_left    oid[];
    v_next    oid;
    v_rows    bigint;
    v_counts  jsonb := '{}';
    v_until   date;
    v_table   oid;
    v_people  uuid[];
BEGIN
    SELECT * INTO v_request FROM lifecycle.deletion d WHERE d.tenant_id = p_tenant FOR UPDATE;
    IF v_request.status IS DISTINCT FROM 'approved' THEN
        RAISE EXCEPTION 'no approved deletion for tenant %', p_tenant;
    END IF;
    -- لا نأخذ كلام الطلب وحده: نسختنا من المرحلة، وتاريخ نهاية الاحتفاظ
    IF v_request.retention_ended_on > p_today OR EXISTS (SELECT 1 FROM ref.entitlement e WHERE e.tenant_id = p_tenant AND e.lifecycle_state NOT IN ('cancelled', 'terminated'))
       OR NOT EXISTS (SELECT 1 FROM ref.entitlement e WHERE e.tenant_id = p_tenant) THEN
        RAISE EXCEPTION 'tenant % is not ready for deletion', p_tenant USING ERRCODE = 'check_violation', CONSTRAINT = 'not_ready_for_deletion';
    END IF;

    PERFORM set_config('app.tenant_id', p_tenant::text, true), set_config('app.purge_tenant', p_tenant::text, true);
    PERFORM einvoice.archive_tenant(p_tenant);
    IF EXISTS (SELECT 1 FROM einvoice.zatca_document z LEFT JOIN einvoice.retained_document r ON r.tenant_id = z.tenant_id AND r.icv = z.icv AND r.xml_gzip IS NOT NULL
               WHERE z.tenant_id = p_tenant AND r.icv IS NULL) THEN
        RAISE EXCEPTION 'an e-invoice of tenant % did not reach the archive with its file', p_tenant;
    END IF;
    INSERT INTO lifecycle.deletion_file (tenant_id, file_id) SELECT f.tenant_id, f.id FROM files.file f WHERE f.tenant_id = p_tenant AND f.purged_at IS NULL ON CONFLICT DO NOTHING;

    SELECT array_agg(DISTINCT f.person_id) INTO v_people FROM ref.profile f WHERE f.tenant_id = p_tenant;
    SELECT array_agg(c.oid ORDER BY c.oid) INTO v_left
    FROM pg_class c JOIN pg_attribute a ON a.attrelid = c.oid AND a.attname = 'tenant_id' AND NOT a.attisdropped
    WHERE c.relkind IN ('r', 'p') AND NOT c.relispartition AND c.relnamespace::regnamespace::text || '.' || c.relname <> ALL (lifecycle.kept_tables() || ARRAY['platform.outbox']);

    -- الجدول الذي لا يشير إليه جدول باقٍ يُحذف أولًا
    WHILE cardinality(v_left) > 0 LOOP
        SELECT t INTO v_next FROM unnest(v_left) t
        WHERE NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.contype = 'f' AND k.confrelid = t AND k.conrelid <> t AND k.conrelid = ANY (v_left)) LIMIT 1;
        IF v_next IS NULL THEN
            RAISE EXCEPTION 'the tables of a tenant reference each other in a circle: %', (SELECT string_agg(t::regclass::text, ', ') FROM unnest(v_left) t);
        END IF;
        EXECUTE format('DELETE FROM %s WHERE tenant_id = $1', v_next::regclass) USING p_tenant;
        GET DIAGNOSTICS v_rows = ROW_COUNT;
        IF v_rows > 0 THEN
            v_counts := v_counts || jsonb_build_object((SELECT c.relnamespace::regnamespace::text || '.' || c.relname FROM pg_class c WHERE c.oid = v_next), v_rows);
        END IF;
        v_left := array_remove(v_left, v_next);
    END LOOP;

    -- ما يحمل المدرسة باسم عمود آخر، والأشخاص الذين لم يبق لهم ملف في مدرسة، والأحداث التي نُشرت بأسمائهم
    DELETE FROM family.member m WHERE m.school_tenant_id = p_tenant;
    DELETE FROM ref.group_link g WHERE g.school_tenant_id = p_tenant OR g.group_tenant_id = p_tenant;
    DELETE FROM ref.person p WHERE p.person_id = ANY (v_people) AND NOT EXISTS (SELECT 1 FROM ref.profile f WHERE f.person_id = p.person_id) AND NOT EXISTS (SELECT 1 FROM ref.person o WHERE o.merged_into_id = p.person_id);
    GET DIAGNOSTICS v_rows = ROW_COUNT;
    v_counts := v_counts || jsonb_build_object('ref.person', v_rows);
    DELETE FROM platform.outbox o WHERE o.tenant_id = p_tenant AND o.published_at IS NOT NULL;

    FOR v_table IN SELECT c.oid FROM pg_class c JOIN pg_attribute a ON a.attrelid = c.oid AND a.attname = 'tenant_id' AND NOT a.attisdropped
            WHERE c.relkind IN ('r', 'p') AND NOT c.relispartition AND c.relnamespace::regnamespace::text || '.' || c.relname <> ALL (lifecycle.kept_tables() || ARRAY['platform.outbox']) LOOP
        EXECUTE format('SELECT count(*) FROM %s WHERE tenant_id = $1', v_table::regclass) INTO v_rows USING p_tenant;
        IF v_rows > 0 THEN
            RAISE EXCEPTION '% rows of tenant % remain in %', v_rows, p_tenant, v_table::regclass;
        END IF;
    END LOOP;

    SELECT max(r.retain_until), count(*) INTO v_until, v_rows FROM einvoice.retained_document r WHERE r.tenant_id = p_tenant;
    UPDATE lifecycle.deletion SET status = 'purged', counts = v_counts, purged_at = now(), archived_documents = v_rows, archive_until = v_until,
           files = (SELECT count(*) FROM lifecycle.deletion_file f WHERE f.tenant_id = p_tenant)
        WHERE request_id = v_request.request_id;
    RETURN v_counts;
END $$;
REVOKE ALL ON FUNCTION lifecycle.purge(uuid, date) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION lifecycle.purge(uuid, date) TO edu_app;

-- مدة الأرشيف انتهت: يُحذف ما انتهت مدته من فواتير المدارس المحذوفة. الحارس يرفض ما قبلها.
CREATE FUNCTION lifecycle.expire_archives() RETURNS int LANGUAGE sql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    WITH gone AS (DELETE FROM einvoice.retained_document r WHERE r.retain_until <= current_date AND EXISTS (SELECT 1 FROM lifecycle.deletion d WHERE d.tenant_id = r.tenant_id AND d.status = 'done') RETURNING 1)
    SELECT count(*)::int FROM gone
$$;
REVOKE ALL ON FUNCTION lifecycle.expire_archives() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION lifecycle.expire_archives(), lifecycle.waiting_exports(timestamptz), lifecycle.open_deletions(), lifecycle.kept_tables() TO edu_app;

-- الأرشيف لا يكتبه ولا يحذفه إلا ما سبق
REVOKE INSERT, UPDATE, DELETE ON einvoice.retained_document FROM edu_app;

-- ملف التصدير يُحفظ كغيره: مشفّرًا بمفتاحه، وبمدة تنتهي
ALTER TABLE files.file DROP CONSTRAINT file_purpose_check, DROP CONSTRAINT file_content_type_check;
ALTER TABLE files.file ADD CONSTRAINT file_purpose_check CHECK (purpose IN ('logo', 'document', 'batch', 'application', 'export')),
    ADD CONSTRAINT file_content_type_check CHECK (content_type IN ('application/pdf', 'image/png', 'image/jpeg', 'application/zip')),
    ADD CONSTRAINT file_export_check CHECK (purpose <> 'export' OR expires_at IS NOT NULL);

-- مفاتيح إلى الأشخاص والطلاب بلا فهارس: كل صف يُحذف كان يقرأ هذه الجداول كلها (حذف 5,000 شخص أخذ 74 ثانية، وصار أقل من ثانية)
CREATE INDEX ref_profile_person ON ref.profile (person_id);
CREATE INDEX conduct_student ON assessment.conduct (tenant_id, student_id);
CREATE INDEX result_notice_student ON assessment.notice (tenant_id, student_id);
CREATE INDEX absence_notice_student ON attendance.notice (tenant_id, student_id);
CREATE INDEX batch_item_student ON documents.batch_item (tenant_id, student_id);
CREATE INDEX request_student ON documents.request (tenant_id, student_id);
CREATE INDEX billed_installment_enrollment ON fees.billed_installment (tenant_id, enrollment_id);
CREATE INDEX student_discount_enrollment ON fees.student_discount (tenant_id, enrollment_id);
CREATE INDEX rollover_exception_student ON student.rollover_exception (tenant_id, student_id);
