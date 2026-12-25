-- الشريحة 1ب، المرحلة 7: التجربة في إدارة الطلاب. ما يصدر فيها محاكاة، وعند الاشتراك يُحذف وتبقى البيانات.
-- الحذف دالة في القاعدة، لا تعمل إلا مرة واحدة لمدرسة علامتها قائمة، ومع لقطة «نشط» من النواة.

-- ---------------------------------------------------------------------
-- 1) علامة التجربة
-- ---------------------------------------------------------------------
CREATE TABLE lifecycle.trial (
    tenant_id   uuid PRIMARY KEY DEFAULT platform.current_tenant(),
    started_at  timestamptz NOT NULL DEFAULT now(),
    cleared_at  timestamptz,
    counts      jsonb NOT NULL DEFAULT '{}',    -- ما حُذف عند الاشتراك
    guide_closed_at timestamptz                 -- دليل ما بعد الاشتراك، حين يغلقه المدير
);
ALTER TABLE lifecycle.trial ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON lifecycle.trial USING (tenant_id = platform.current_tenant()) WITH CHECK (tenant_id = platform.current_tenant());
GRANT SELECT ON lifecycle.trial TO edu_app;
GRANT INSERT (tenant_id), UPDATE (guide_closed_at) ON lifecycle.trial TO edu_app;

INSERT INTO lifecycle.trial (tenant_id) SELECT DISTINCT e.tenant_id FROM ref.entitlement e WHERE e.lifecycle_state = 'trial';

-- تبقى حتى أول اشتراك: من انتهت تجربته ولم يشترك ما زالت مستنداته تجريبية
CREATE FUNCTION lifecycle.on_trial(p_tenant uuid) RETURNS boolean LANGUAGE sql STABLE AS $$
    SELECT EXISTS (SELECT 1 FROM lifecycle.trial t WHERE t.tenant_id = p_tenant AND t.cleared_at IS NULL)
$$;

-- رسالة حُجزت قبل حذف بيانات التجربة قد تُرسل بعده بلحظة وقد صارت المدرسة نشطة. تنتظر، وعند عودتها يكون صفها قد حُذف.
CREATE FUNCTION lifecycle.just_cleared(p_tenant uuid) RETURNS boolean LANGUAGE sql STABLE AS $$
    SELECT EXISTS (SELECT 1 FROM lifecycle.trial t WHERE t.tenant_id = p_tenant AND t.counts <> '{}' AND t.cleared_at > now() - interval '20 seconds')
$$;

-- من يصدر مستندًا يمسك قفل الإصدار، ثم يسأل: لا يبدأ مستند في التجربة ويُحفظ بعد حذفها
CREATE FUNCTION lifecycle.hold_trial(p_tenant uuid) RETURNS boolean LANGUAGE plpgsql AS $$
BEGIN
    PERFORM pg_advisory_xact_lock_shared(hashtextextended('fees.issue:' || p_tenant::text, 0));
    RETURN lifecycle.on_trial(p_tenant);
END $$;

-- الحراس يسمحون بحذف مستند تجربة وحده: العلامة شرط، فلا تفتح هذه القيمة شيئًا لمدرسة مشتركة
CREATE FUNCTION lifecycle.clearing(p_tenant uuid) RETURNS boolean LANGUAGE sql STABLE AS $$
    SELECT current_setting('app.clear_trial', true) = p_tenant::text AND lifecycle.on_trial(p_tenant)
$$;

-- ---------------------------------------------------------------------
-- 2) حد الطلاب
-- ---------------------------------------------------------------------
-- يأتي مع صلاحيات المدرسة: block يمنع، وغيره يُحاسب عليه. هنا آخر من يمنع، لأي مسار يسجل طالبًا.
CREATE FUNCTION student.check_limit() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE v_tenant uuid; v_limit numeric; v_count bigint;
BEGIN
    FOR v_tenant IN SELECT DISTINCT a.tenant_id FROM added a LOOP
        SELECT e.limit_value INTO v_limit FROM ref.entitlement e WHERE e.tenant_id = v_tenant AND e.feature_code = 'sis.enrolled_students' AND e.overage = 'block';
        CONTINUE WHEN v_limit IS NULL;
        PERFORM pg_advisory_xact_lock(hashtextextended('student.limit:' || v_tenant::text, 0));
        SELECT count(DISTINCT n.student_id) INTO v_count FROM student.enrollment n JOIN student.student s ON s.tenant_id = n.tenant_id AND s.id = n.student_id
            WHERE n.tenant_id = v_tenant AND n.ended_on IS NULL AND s.status = 'enrolled';
        IF v_count > v_limit THEN
            RAISE EXCEPTION 'the school may have % students, not %', v_limit::int, v_count USING ERRCODE = 'check_violation', CONSTRAINT = 'student_limit';
        END IF;
    END LOOP;
    RETURN NULL;
END $$;
CREATE TRIGGER enrollment_limit AFTER INSERT ON student.enrollment REFERENCING NEW TABLE AS added FOR EACH STATEMENT EXECUTE FUNCTION student.check_limit();

-- ---------------------------------------------------------------------
-- 3) الحراس
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION einvoice.guard_document_delete() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF lifecycle.clearing(OLD.tenant_id) THEN RETURN OLD; END IF;
    IF NOT platform.purging(OLD.tenant_id) THEN
        RAISE EXCEPTION 'ZATCA document % cannot be deleted', OLD.icv;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM einvoice.retained_document r
                   WHERE r.tenant_id = OLD.tenant_id AND r.icv = OLD.icv AND r.invoice_hash = OLD.invoice_hash) THEN
        RAISE EXCEPTION 'ZATCA document % is not archived; run einvoice.archive_tenant first', OLD.icv;
    END IF;
    RETURN OLD;
END $$;

CREATE OR REPLACE FUNCTION einvoice.guard_file() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP = 'DELETE' AND lifecycle.clearing(OLD.tenant_id) THEN RETURN OLD; END IF;
    IF TG_OP = 'DELETE' AND EXISTS (SELECT 1 FROM einvoice.retained_document r WHERE r.tenant_id = OLD.tenant_id AND r.icv = OLD.icv
            AND (r.retain_until <= current_date OR (platform.purging(OLD.tenant_id) AND r.xml_gzip = OLD.xml_gzip))) THEN
        RETURN OLD;
    END IF;
    RAISE EXCEPTION 'e-invoice file % is kept for the retention period', OLD.icv;
END $$;

-- رصيد افتتاحي بقي بعد التجربة يأخذ رقمًا في سلسلة تبدأ من واحد: الرقم وحده يتغير، وقبل أول مستند حقيقي
CREATE OR REPLACE FUNCTION fees.forbid_issued_invoice_change() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        IF platform.purging(OLD.tenant_id) THEN RETURN OLD; END IF;
        IF OLD.status = 'issued' THEN RAISE EXCEPTION 'issued invoice % cannot be deleted', OLD.number; END IF;
        RETURN OLD;
    END IF;
    IF OLD.status = 'issued' THEN
        -- total عمود محسوب، وقيمته الجديدة لا تُعرف قبل الكتابة
        IF (to_jsonb(NEW) - ARRAY['snapshot', 'total']) = (to_jsonb(OLD) - ARRAY['snapshot', 'total']) AND EXISTS (
                SELECT 1 FROM fees.document_correction c WHERE c.tenant_id = OLD.tenant_id AND c.invoice_id = OLD.id
                    AND c.previous_snapshot = OLD.snapshot AND c.snapshot = NEW.snapshot) THEN
            RETURN NEW;
        END IF;
        IF OLD.is_opening_balance AND (to_jsonb(NEW) - ARRAY['number', 'total']) = (to_jsonb(OLD) - ARRAY['number', 'total']) AND lifecycle.clearing(OLD.tenant_id) THEN
            RETURN NEW;
        END IF;
        RAISE EXCEPTION 'issued invoice % is immutable; issue a credit note', OLD.number;
    END IF;
    RETURN NEW;
END $$;

CREATE FUNCTION fees.guard_credit_note() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP = 'DELETE' AND platform.purging(OLD.tenant_id) THEN RETURN OLD; END IF;
    -- total عمود محسوب، وقيمته الجديدة لا تُعرف قبل الكتابة
    IF TG_OP = 'UPDATE' AND (to_jsonb(NEW) - ARRAY['number', 'total']) = (to_jsonb(OLD) - ARRAY['number', 'total']) AND lifecycle.clearing(OLD.tenant_id) THEN RETURN NEW; END IF;
    RAISE EXCEPTION 'credit note % cannot be changed', OLD.number;
END $$;
DROP TRIGGER credit_note_append_only ON fees.credit_note;
CREATE TRIGGER credit_note_guard BEFORE UPDATE OR DELETE ON fees.credit_note FOR EACH ROW EXECUTE FUNCTION fees.guard_credit_note();

ALTER TABLE comms.recipient DROP CONSTRAINT recipient_sms_status_check,
    ADD CONSTRAINT recipient_sms_status_check CHECK (sms_status IN ('sent', 'failed', 'muted', 'no_phone', 'trial'));

-- ---------------------------------------------------------------------
-- 4) بدأ الاشتراك
-- ---------------------------------------------------------------------
-- يُحذف: الفواتير والإشعارات والدفعات وما بُني عليها، ومستندات الفاتورة الإلكترونية ووحدة توقيعها، ومفتاح بوابة الاختبار، والوثائق الرسمية، والرسائل والإعلانات.
-- يبقى: الهيكل والطلاب وأولياء الأمور والرسوم والخصومات والحضور والدرجات والموظفون وطلبات القبول، والأرصدة الافتتاحية التي لم تُلغَ وما خُفض منها، وبيانات المدرسة للفوترة.
-- وما كان ينتظر الإرسال لا يُرسل بعد الاشتراك.
CREATE FUNCTION lifecycle.clear_trial(p_tenant uuid) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
    v_keep   uuid[];
    v_files  uuid[];
    v_rows   bigint;
    v_counts jsonb := '{}';
    v_next   record;
    v_step   record;
BEGIN
    IF p_tenant IS DISTINCT FROM platform.current_tenant() THEN
        RAISE EXCEPTION 'tenant % is not the current one', p_tenant;
    END IF;
    PERFORM pg_advisory_xact_lock(hashtextextended('fees.issue:' || p_tenant::text, 0)); -- ينتظر كل إصدار ودفعة جارية
    PERFORM 1 FROM lifecycle.trial t WHERE t.tenant_id = p_tenant AND t.cleared_at IS NULL FOR UPDATE;
    IF NOT FOUND THEN
        RETURN NULL;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM ref.entitlement e WHERE e.tenant_id = p_tenant AND e.lifecycle_state = 'active') THEN
        RAISE EXCEPTION 'tenant % has not subscribed', p_tenant USING ERRCODE = 'check_violation', CONSTRAINT = 'trial_not_over';
    END IF;
    IF EXISTS (SELECT 1 FROM einvoice.zatca_document z WHERE z.tenant_id = p_tenant AND z.environment = 'production') THEN
        RAISE EXCEPTION 'tenant % has a real e-invoice', p_tenant;
    END IF;

    PERFORM set_config('app.purge_tenant', p_tenant::text, true), set_config('app.clear_trial', p_tenant::text, true);

    -- رصيد افتتاحي أُلغي كله بإشعار دائن: خطأ صُحح في التجربة، ويُحذف مع إشعاره
    SELECT coalesce(array_agg(i.id), '{}') INTO v_keep FROM fees.invoice i
        WHERE i.tenant_id = p_tenant AND i.is_opening_balance AND i.status = 'issued'
          AND i.total > coalesce((SELECT sum(c.total) FROM fees.credit_note c WHERE c.tenant_id = i.tenant_id AND c.invoice_id = i.id), 0);
    SELECT coalesce(array_agg(f.id), '{}') INTO v_files FROM (
        SELECT d.file_id AS id FROM documents.document d WHERE d.tenant_id = p_tenant
        UNION SELECT b.file_id FROM documents.batch b WHERE b.tenant_id = p_tenant AND b.file_id IS NOT NULL) f;

    FOR v_step IN SELECT * FROM (VALUES
        (1, 'einvoice.document_file', ''), (2, 'einvoice.zatca_document', ''), (3, 'einvoice.signing_unit', ''),
        (4, 'fees.guardian_message', ''), (5, 'fees.credit_refund', ''), (6, 'fees.allocation', ''), (7, 'fees.refund', ''), (8, 'fees.payment', ''), (9, 'fees.checkout', ''),
        (10, 'fees.gateway_day', ''), (11, 'fees.reconciliation_difference', ''), (12, 'fees.reconciliation', ''), (13, 'fees.document_correction', ''), (14, 'fees.billed_installment', ''),
        (15, 'fees.credit_note_line', 'AND NOT EXISTS (SELECT 1 FROM fees.credit_note c WHERE c.tenant_id = x.tenant_id AND c.id = x.credit_note_id AND c.invoice_id = ANY ($2))'),
        (16, 'fees.credit_note', 'AND x.invoice_id <> ALL ($2)'), (17, 'fees.invoice_link', 'AND x.invoice_id <> ALL ($2)'), (18, 'fees.invoice_line', 'AND x.invoice_id <> ALL ($2)'),
        (19, 'fees.invoice', 'AND x.id <> ALL ($2)'),
        (20, 'fees.issue_run', 'AND NOT EXISTS (SELECT 1 FROM fees.invoice i WHERE i.tenant_id = x.tenant_id AND i.issue_run_id = x.id)'),
        (21, 'fees.cash_session', ''), (22, 'fees.gateway_account', ''), (23, 'fees.guardian_balance', ''),
        (24, 'documents.check_count', ''), (25, 'documents.batch_item', ''), (26, 'documents.request', 'AND x.document_id IS NOT NULL'), (27, 'documents.document', ''), (28, 'documents.batch', ''),
        (29, 'comms.recipient', ''), (30, 'comms.broadcast', ''), (31, 'comms.announcement', ''),
        (32, 'platform.document_series', 'AND x.code IN (''FEE'', ''CN'', ''RC'', ''RF'', ''DOC'')')) AS s (n, name, extra) ORDER BY s.n
    LOOP
        EXECUTE format('DELETE FROM %s x WHERE x.tenant_id = $1 %s', v_step.name, v_step.extra) USING p_tenant, v_keep;
        GET DIAGNOSTICS v_rows = ROW_COUNT;
        IF v_rows > 0 THEN
            v_counts := v_counts || jsonb_build_object(v_step.name, v_rows);
        END IF;
    END LOOP;

    UPDATE files.file f SET deleted_at = now() WHERE f.tenant_id = p_tenant AND f.id = ANY (v_files) AND f.deleted_at IS NULL;

    -- ما بقي من الأرصدة الافتتاحية: أرقامها من واحد بلا فجوة، ورصيد كل ولي أمر منها وحدها
    FOR v_next IN SELECT i.id, y.prefix, row_number() OVER (PARTITION BY y.prefix ORDER BY y.n) AS n, length(split_part(i.number, '-', 3)) AS digits
        FROM fees.invoice i, LATERAL (SELECT substring(i.number FROM '^(.*-)\d+$') AS prefix, substring(i.number FROM '\d+$')::bigint AS n) y WHERE i.tenant_id = p_tenant ORDER BY y.prefix, y.n
    LOOP
        UPDATE fees.invoice i SET number = v_next.prefix || lpad(v_next.n::text, v_next.digits, '0') WHERE i.id = v_next.id AND i.number <> v_next.prefix || lpad(v_next.n::text, v_next.digits, '0');
    END LOOP;
    FOR v_next IN SELECT c.id, y.prefix, row_number() OVER (PARTITION BY y.prefix ORDER BY y.n) AS n, length(split_part(c.number, '-', 3)) AS digits
        FROM fees.credit_note c, LATERAL (SELECT substring(c.number FROM '^(.*-)\d+$') AS prefix, substring(c.number FROM '\d+$')::bigint AS n) y WHERE c.tenant_id = p_tenant ORDER BY y.prefix, y.n
    LOOP
        UPDATE fees.credit_note c SET number = v_next.prefix || lpad(v_next.n::text, v_next.digits, '0') WHERE c.id = v_next.id AND c.number <> v_next.prefix || lpad(v_next.n::text, v_next.digits, '0');
    END LOOP;
    INSERT INTO platform.document_series (tenant_id, code, year, next_number)
        SELECT p_tenant, split_part(u.number, '-', 1), split_part(u.number, '-', 2)::int, count(*) + 1
        FROM (SELECT i.number FROM fees.invoice i WHERE i.tenant_id = p_tenant UNION ALL SELECT c.number FROM fees.credit_note c WHERE c.tenant_id = p_tenant) u GROUP BY 2, 3;
    UPDATE fees.issue_run r SET invoice_count = k.n, total = k.total
        FROM (SELECT i.issue_run_id, count(*) AS n, sum(i.total) AS total FROM fees.invoice i WHERE i.tenant_id = p_tenant GROUP BY 1) k WHERE r.tenant_id = p_tenant AND r.id = k.issue_run_id;
    INSERT INTO fees.guardian_balance (tenant_id, guardian_profile_id, billed, credited)
        SELECT i.tenant_id, i.guardian_profile_id, sum(i.total), sum(coalesce((SELECT sum(c.total) FROM fees.credit_note c WHERE c.tenant_id = i.tenant_id AND c.invoice_id = i.id), 0))
        FROM fees.invoice i WHERE i.tenant_id = p_tenant GROUP BY 1, 2;

    -- رسائل عن بيانات بقيت، كانت تنتظر الإرسال
    UPDATE assessment.notice n SET status = 'failed', finished_at = now(), error = 'trial' WHERE n.tenant_id = p_tenant AND n.status = 'waiting';
    GET DIAGNOSTICS v_rows = ROW_COUNT;
    v_counts := v_counts || CASE WHEN v_rows > 0 THEN jsonb_build_object('assessment.notice', v_rows) ELSE '{}' END;
    UPDATE attendance.notice n SET status = 'skipped', finished_at = now(), error = 'trial' WHERE n.tenant_id = p_tenant AND n.status = 'waiting';
    GET DIAGNOSTICS v_rows = ROW_COUNT;
    v_counts := v_counts || CASE WHEN v_rows > 0 THEN jsonb_build_object('attendance.notice', v_rows) ELSE '{}' END;
    UPDATE admission.step n SET notice_status = 'failed' WHERE n.tenant_id = p_tenant AND n.notice_status = 'waiting';
    GET DIAGNOSTICS v_rows = ROW_COUNT;
    v_counts := v_counts || CASE WHEN v_rows > 0 THEN jsonb_build_object('admission.step', v_rows) ELSE '{}' END;
    UPDATE documents.request n SET notice_status = 'failed', notice_error = 'trial' WHERE n.tenant_id = p_tenant AND n.notice_status = 'waiting';

    -- القيمتان تبقيان حتى نهاية المعاملة: قيود مؤجلة تُفحص عندها، وبعد هذا السطر لا تفتح clear_trial شيئًا
    UPDATE lifecycle.trial t SET cleared_at = now(), counts = v_counts WHERE t.tenant_id = p_tenant;
    RETURN v_counts;
END $$;
REVOKE ALL ON FUNCTION lifecycle.clear_trial(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION lifecycle.clear_trial(uuid), lifecycle.on_trial(uuid), lifecycle.just_cleared(uuid), lifecycle.hold_trial(uuid), lifecycle.clearing(uuid) TO edu_app;
