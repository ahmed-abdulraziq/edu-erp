-- المرحلة 9 من 1ب: طلبات أصحاب البيانات (اطلاع، وتصحيح، وحذف)، ومدة لما كان يبقى بلا مدة.
CREATE SCHEMA privacy;
GRANT USAGE ON SCHEMA privacy TO edu_app;

ALTER TABLE platform.document_series DROP CONSTRAINT document_series_code_check;
ALTER TABLE platform.document_series ADD CONSTRAINT document_series_code_check CHECK (code IN ('FEE', 'CN', 'RC', 'RF', 'DOC', 'ADM', 'DR'));

-- 1) الطلب --------------------------------------------------------------------
-- student_id وrequester_profile_id بلا مفتاح أجنبي: الطلب يبقى بمعرّفاته بعد أن يُحذف صاحبها. وfile_id كذلك: الطلبات لا تُستعاد مع المدرسة، وملفاتها تُستعاد.
CREATE TABLE privacy.request (
    id                   uuid        NOT NULL,
    tenant_id            uuid        NOT NULL,
    number               text        NOT NULL,
    kind                 text        NOT NULL CHECK (kind IN ('access', 'correction', 'erasure')),
    student_id           uuid,
    requester_profile_id uuid        NOT NULL,
    source               text        NOT NULL CHECK (source IN ('app', 'school')),
    identity_check       text        CHECK (length(identity_check) BETWEEN 5 AND 300),
    field                text        CHECK (field IN ('legal_name', 'birth_date', 'gender', 'nationality', 'id_number', 'contact', 'other')),
    proposed             text        CHECK (length(proposed) <= 200),
    proposed_en          text        CHECK (length(proposed_en) <= 200),
    note                 text        CHECK (length(note) <= 500),
    status               text        NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'erasing', 'done', 'refused', 'cancelled')),
    received_on          date        NOT NULL,
    due_on               date        NOT NULL,
    created_at           timestamptz NOT NULL DEFAULT now(),
    created_by           uuid        NOT NULL,
    extended_at          timestamptz,
    extension_reason     text        CHECK (length(extension_reason) BETWEEN 5 AND 300),
    refusal              text        CHECK (refusal IN ('repetitive', 'unfounded', 'legal_obligation')),
    answer               text        CHECK (length(answer) <= 500),
    handled_by           uuid,
    handled_at           timestamptz,
    file_id              uuid,
    file_until           timestamptz,
    reminded             smallint    NOT NULL DEFAULT 0,       -- 1 وصل للمدرسة، و2 بقيت خمسة أيام، و3 فات الموعد
    notice               text,                                 -- قالب الرسالة التالية لصاحب الطلب
    notice_attempts      smallint    NOT NULL DEFAULT 0,
    notice_next_at       timestamptz,
    PRIMARY KEY (id),
    UNIQUE (tenant_id, id),
    UNIQUE (tenant_id, number),
    CHECK ((source = 'school') = (identity_check IS NOT NULL)),
    CHECK ((kind = 'correction') = (field IS NOT NULL)),
    CHECK (status = 'open' OR status = 'cancelled' OR (handled_by IS NOT NULL AND handled_at IS NOT NULL)),
    CHECK ((status = 'refused') = (refusal IS NOT NULL)),
    CHECK ((extended_at IS NULL) = (extension_reason IS NULL)),
    CHECK (due_on BETWEEN received_on AND received_on + 30)
);
-- طلب واحد مفتوح من نوعه عن الشخص نفسه، وفي التصحيح عن البيان نفسه
CREATE UNIQUE INDEX request_one_open ON privacy.request (tenant_id, requester_profile_id, coalesce(student_id, requester_profile_id), kind, coalesce(field, '')) WHERE status = 'open';
CREATE INDEX request_open ON privacy.request (tenant_id, due_on) WHERE status = 'open';
CREATE INDEX request_requester ON privacy.request (tenant_id, requester_profile_id);
CREATE INDEX request_student ON privacy.request (tenant_id, student_id) WHERE student_id IS NOT NULL;
CREATE INDEX request_notice ON privacy.request (notice_next_at) WHERE notice IS NOT NULL;
CREATE INDEX request_erasing ON privacy.request (tenant_id) WHERE status = 'erasing';

-- 2) سجل الحذف بمعرّفات: به تُعاد كل عمليات الحذف بعد أي استعادة من نسخة أقدم -------
CREATE TABLE privacy.erasure (
    request_id  uuid        PRIMARY KEY,
    tenant_id   uuid        NOT NULL,
    student_id  uuid,
    guardian_id uuid,                                          -- ملف ولي الأمر إن حُذف حسابه
    academic    boolean     NOT NULL,
    erased_at   timestamptz NOT NULL DEFAULT now(),
    erased_by   uuid        NOT NULL,
    counts      jsonb       NOT NULL,
    CHECK (num_nonnulls(student_id, guardian_id) > 0)
);
CREATE INDEX erasure_tenant ON privacy.erasure (tenant_id, erased_at);

DO $$
DECLARE t text;
BEGIN
    FOREACH t IN ARRAY ARRAY['request', 'erasure'] LOOP
        EXECUTE format('ALTER TABLE privacy.%I ENABLE ROW LEVEL SECURITY', t);
        EXECUTE format('CREATE POLICY tenant_isolation ON privacy.%I USING (tenant_id = platform.current_tenant()) WITH CHECK (tenant_id = platform.current_tenant())', t);
    END LOOP;
END $$;
-- القائمة والرد لمن له المدرسة كلها. وموظف الفرع يرى في صفحة طالبه أن بيانًا فيها قيد المراجعة
CREATE POLICY campus_scope ON privacy.request AS RESTRICTIVE TO edu_campus USING (EXISTS (SELECT 1 FROM student.student s WHERE s.id = request.student_id)) WITH CHECK (false);
CREATE POLICY campus_scope ON privacy.erasure AS RESTRICTIVE TO edu_campus USING (false);
GRANT SELECT, INSERT, UPDATE ON privacy.request TO edu_app;
GRANT SELECT ON privacy.erasure TO edu_app;

-- ما ينتظر عملًا في الخلفية: رسالة، أو تذكير، أو خطوة النواة من الحذف
CREATE FUNCTION privacy.waiting(p_now timestamptz) RETURNS TABLE (tenant_id uuid)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT DISTINCT r.tenant_id FROM privacy.request r
    WHERE (r.notice IS NOT NULL AND r.notice_next_at <= p_now) OR r.status = 'erasing'
       OR (r.status = 'open' AND r.reminded < CASE WHEN (p_now AT TIME ZONE 'Asia/Riyadh')::date > r.due_on THEN 3 WHEN (p_now AT TIME ZONE 'Asia/Riyadh')::date >= r.due_on - 5 THEN 2 ELSE 1 END)
$$;
REVOKE ALL ON FUNCTION privacy.waiting(timestamptz) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION privacy.waiting(timestamptz) TO edu_app;

-- 3) ملف الاطلاع يُحفظ مشفّرًا كغيره وينتهي بعد 14 يومًا ---------------------------
ALTER TABLE files.file DROP CONSTRAINT file_content_type_check, DROP CONSTRAINT file_purpose_check, DROP CONSTRAINT file_export_check;
ALTER TABLE files.file
    ADD CONSTRAINT file_content_type_check CHECK (content_type IN ('application/pdf', 'image/png', 'image/jpeg', 'application/zip', 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet')),
    ADD CONSTRAINT file_purpose_check CHECK (purpose IN ('logo', 'document', 'batch', 'application', 'export', 'privacy')),
    ADD CONSTRAINT file_export_check CHECK (purpose NOT IN ('export', 'privacy') OR expires_at IS NOT NULL);

-- 4) الحذف --------------------------------------------------------------------
ALTER TABLE student.student ADD COLUMN erased_at timestamptz;
COMMENT ON COLUMN student.student.erased_at IS 'حُذف سجله الدراسي وبياناته، وبقي الصف بلا اسم ولا هوية لأن فواتيره تشير إليه';

-- يحذف ويعيد عدد ما حذفه من كل نوع. إعادته لا تضر: ما حُذف لا يوجد ثانية.
-- p_student: السجل الصحي والعنوان وحساب البوابة دائمًا، وما عدا السجل الدراسي إن غادر، ومعه السجل الدراسي إن طُلب (p_academic).
-- p_guardian: ولي أمر لم يبق له ابن ولا رصيد. والفواتير والإيصالات ومستندات الهيئة لا تُمس.
CREATE FUNCTION privacy.erase_people(p_tenant uuid, p_student uuid, p_guardian uuid, p_academic boolean) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
    v_student student.student;
    v_counts  jsonb := '{}';
    v_rows    bigint;
    v_apps    uuid[];
    v_files   uuid[];
    v_person  uuid;
BEGIN
    IF p_student IS NOT NULL THEN
        SELECT * INTO v_student FROM student.student s WHERE s.tenant_id = p_tenant AND s.id = p_student FOR UPDATE;
    END IF;
    IF v_student.id IS NOT NULL THEN
        IF v_student.status = 'enrolled' AND p_academic THEN
            RAISE EXCEPTION 'the academic record of an enrolled student stays' USING ERRCODE = 'check_violation', CONSTRAINT = 'student_enrolled';
        END IF;

        DELETE FROM student.health_record h WHERE h.tenant_id = p_tenant AND h.student_id = p_student;
        GET DIAGNOSTICS v_rows = ROW_COUNT; v_counts := v_counts || jsonb_build_object('health', v_rows);
        DELETE FROM student.portal_account a WHERE a.tenant_id = p_tenant AND a.student_id = p_student;
        GET DIAGNOSTICS v_rows = ROW_COUNT; v_counts := v_counts || jsonb_build_object('portal', v_rows);
        UPDATE student.student s SET home_address = NULL, version = s.version + 1 WHERE s.tenant_id = p_tenant AND s.id = p_student AND s.home_address IS NOT NULL;
        GET DIAGNOSTICS v_rows = ROW_COUNT; v_counts := v_counts || jsonb_build_object('address', v_rows);

        IF v_student.status <> 'enrolled' THEN
            DELETE FROM attendance.notice n WHERE n.tenant_id = p_tenant AND n.student_id = p_student;
            DELETE FROM attendance.entry e WHERE e.tenant_id = p_tenant AND e.student_id = p_student;
            GET DIAGNOSTICS v_rows = ROW_COUNT; v_counts := v_counts || jsonb_build_object('attendance', v_rows);
            DELETE FROM assessment.conduct c WHERE c.tenant_id = p_tenant AND c.student_id = p_student;
            GET DIAGNOSTICS v_rows = ROW_COUNT; v_counts := v_counts || jsonb_build_object('conduct', v_rows);
            DELETE FROM assessment.volunteer_work w WHERE w.tenant_id = p_tenant AND w.student_id = p_student;
            GET DIAGNOSTICS v_rows = ROW_COUNT; v_counts := v_counts || jsonb_build_object('volunteer', v_rows);
            DELETE FROM assessment.notice n WHERE n.tenant_id = p_tenant AND n.student_id = p_student;
            DELETE FROM fees.student_discount d USING student.enrollment e WHERE e.tenant_id = p_tenant AND e.student_id = p_student AND d.tenant_id = e.tenant_id AND d.enrollment_id = e.id;
            GET DIAGNOSTICS v_rows = ROW_COUNT; v_counts := v_counts || jsonb_build_object('discounts', v_rows);

            SELECT array_agg(a.id) INTO v_apps FROM admission.application a WHERE a.tenant_id = p_tenant AND a.student_id = p_student;
            SELECT array_agg(x.file_id) INTO v_files FROM admission.attachment x WHERE x.tenant_id = p_tenant AND x.application_id = ANY (v_apps);
            DELETE FROM admission.application a WHERE a.tenant_id = p_tenant AND a.id = ANY (v_apps);
            GET DIAGNOSTICS v_rows = ROW_COUNT; v_counts := v_counts || jsonb_build_object('application', v_rows, 'application_files', COALESCE(cardinality(v_files), 0));
            UPDATE files.file f SET deleted_at = COALESCE(f.deleted_at, now()), name = '-' WHERE f.tenant_id = p_tenant AND f.id = ANY (v_files);

            UPDATE documents.request q SET note = NULL, addressed_to = NULL WHERE q.tenant_id = p_tenant AND q.student_id = p_student AND (q.note IS NOT NULL OR q.addressed_to IS NOT NULL);
            UPDATE student.status_history h SET note = NULL, destination = NULL WHERE h.tenant_id = p_tenant AND h.student_id = p_student AND (h.note IS NOT NULL OR h.destination IS NOT NULL);
            DELETE FROM student.move m WHERE m.tenant_id = p_tenant AND m.student_id = p_student AND m.status <> 'waiting';
            -- نسخة من الصف كما رُفع في ملف الاستيراد، وفيها جوال ولي الأمر
            DELETE FROM student.import_row r WHERE r.tenant_id = p_tenant AND r.cells::text LIKE '%"' || v_student.id_number || '"%';
        END IF;

        IF p_academic THEN
            SELECT array_agg(d.file_id) INTO v_files FROM documents.document d WHERE d.tenant_id = p_tenant AND d.student_id = p_student;
            DELETE FROM documents.batch_item i WHERE i.tenant_id = p_tenant AND i.student_id = p_student;
            DELETE FROM documents.request q WHERE q.tenant_id = p_tenant AND q.student_id = p_student;
            DELETE FROM documents.check_count c USING documents.document d WHERE d.tenant_id = p_tenant AND d.student_id = p_student AND c.tenant_id = d.tenant_id AND c.document_id = d.id;
            DELETE FROM documents.document d WHERE d.tenant_id = p_tenant AND d.student_id = p_student;
            GET DIAGNOSTICS v_rows = ROW_COUNT; v_counts := v_counts || jsonb_build_object('documents', v_rows);
            UPDATE files.file f SET deleted_at = COALESCE(f.deleted_at, now()), name = '-' WHERE f.tenant_id = p_tenant AND f.id = ANY (v_files);
            DELETE FROM assessment.result r WHERE r.tenant_id = p_tenant AND r.student_id = p_student;
            GET DIAGNOSTICS v_rows = ROW_COUNT; v_counts := v_counts || jsonb_build_object('results', v_rows);
            DELETE FROM assessment.prior_year r WHERE r.tenant_id = p_tenant AND r.student_id = p_student;
            -- درجة معتمدة لا تُحذف إلا هنا، ومع حذف المدرسة كلها
            PERFORM set_config('app.purge_tenant', p_tenant::text, true);
            DELETE FROM assessment.score c WHERE c.tenant_id = p_tenant AND c.student_id = p_student;
            GET DIAGNOSTICS v_rows = ROW_COUNT; v_counts := v_counts || jsonb_build_object('scores', v_rows);
            DELETE FROM assessment.correction c WHERE c.tenant_id = p_tenant AND c.student_id = p_student;
            DELETE FROM assessment.retake r WHERE r.tenant_id = p_tenant AND r.student_id = p_student;
            PERFORM set_config('app.purge_tenant', '', true);
            DELETE FROM student.rollover_exception x WHERE x.tenant_id = p_tenant AND x.student_id = p_student;
            DELETE FROM student.guardian_link g WHERE g.tenant_id = p_tenant AND g.student_id = p_student;

            -- الصف وتسجيله في الأعوام يبقيان بلا اسم ولا هوية: الفواتير تشير إليهما، وأعداد الأعوام السابقة لا تنقص
            UPDATE student.student s SET legal_name = '{"ar": "طالب محذوف", "en": "Deleted student"}', birth_date = date_trunc('year', s.birth_date)::date, id_type = 'passport',
                   id_number = 'X' || upper(substr(replace(s.id::text, '-', ''), 21)), student_number = 'X-' || upper(substr(replace(s.id::text, '-', ''), 21)), erased_at = COALESCE(s.erased_at, now()), version = s.version + 1
                WHERE s.tenant_id = p_tenant AND s.id = p_student AND s.erased_at IS NULL;
            PERFORM privacy.forget_person(p_tenant, v_student.profile_id);
        END IF;
    END IF;

    IF p_guardian IS NOT NULL THEN
        IF EXISTS (SELECT 1 FROM student.guardian_link g JOIN student.student s ON s.tenant_id = g.tenant_id AND s.id = g.student_id
                   WHERE g.tenant_id = p_tenant AND g.guardian_profile_id = p_guardian AND s.status = 'enrolled' AND g.valid_to IS NULL) THEN
            RAISE EXCEPTION 'the guardian still has a child at the school' USING ERRCODE = 'check_violation', CONSTRAINT = 'guardian_has_children';
        END IF;
        DELETE FROM attendance.notice n WHERE n.tenant_id = p_tenant AND n.guardian_profile_id = p_guardian;
        DELETE FROM assessment.notice n WHERE n.tenant_id = p_tenant AND n.guardian_profile_id = p_guardian;
        DELETE FROM fees.guardian_message m WHERE m.tenant_id = p_tenant AND m.guardian_profile_id = p_guardian;
        DELETE FROM fees.invoice_link l USING fees.invoice i WHERE i.tenant_id = p_tenant AND i.guardian_profile_id = p_guardian AND l.tenant_id = i.tenant_id AND l.invoice_id = i.id;
        DELETE FROM comms.recipient r WHERE r.tenant_id = p_tenant AND r.guardian_profile_id = p_guardian;
        DELETE FROM documents.request q WHERE q.tenant_id = p_tenant AND q.guardian_profile_id = p_guardian;
        DELETE FROM student.guardian_link g WHERE g.tenant_id = p_tenant AND g.guardian_profile_id = p_guardian;
        GET DIAGNOSTICS v_rows = ROW_COUNT; v_counts := v_counts || jsonb_build_object('guardian', 1, 'guardian_links', v_rows);
        PERFORM privacy.forget_person(p_tenant, p_guardian);
    END IF;

    -- ما كتبه صاحب الطلب بيده في طلباته، ومنه القيمة التي طلب تصحيحها
    UPDATE privacy.request q SET note = NULL, proposed = NULL, proposed_en = NULL, identity_check = CASE WHEN q.identity_check IS NULL THEN NULL ELSE '-----' END
        WHERE q.tenant_id = p_tenant AND q.status <> 'open' AND ((p_academic AND q.student_id = p_student) OR (q.requester_profile_id = p_guardian));
    RETURN v_counts;
END $$;

-- الملف يبقى لأن فواتيره تشير إليه، ويصير لشخص بلا اسم. ورقم إصداره آخر ما يكون فلا يعيده حدث متأخر.
CREATE FUNCTION privacy.forget_person(p_tenant uuid, p_profile uuid) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE v_person uuid;
BEGIN
    SELECT f.person_id INTO v_person FROM ref.profile f WHERE f.tenant_id = p_tenant AND f.profile_id = p_profile FOR UPDATE;
    IF v_person IS NULL OR v_person = p_profile THEN
        RETURN;
    END IF;
    INSERT INTO ref.person (person_id, display_name, preferred_locale, status, version)
        SELECT p_profile, CASE f.kind WHEN 'student' THEN '{"ar": "طالب محذوف", "en": "Deleted student"}'::jsonb ELSE '{"ar": "ولي أمر محذوف", "en": "Deleted guardian"}'::jsonb END, 'ar', 'anonymized', 2147483647
        FROM ref.profile f WHERE f.tenant_id = p_tenant AND f.profile_id = p_profile ON CONFLICT DO NOTHING;
    UPDATE ref.profile f SET person_id = p_profile, status = 'erased', version = 2147483647 WHERE f.tenant_id = p_tenant AND f.profile_id = p_profile;
    DELETE FROM ref.person p WHERE (p.person_id = v_person OR p.merged_into_id = v_person) AND NOT EXISTS (SELECT 1 FROM ref.profile f WHERE f.person_id = v_person)
        AND NOT EXISTS (SELECT 1 FROM student.guardian_link g WHERE g.guardian_person_id = v_person);
END $$;
REVOKE ALL ON FUNCTION privacy.erase_people(uuid, uuid, uuid, boolean), privacy.forget_person(uuid, uuid) FROM PUBLIC;

-- باب التطبيق: طلب حذف مفتوح في المدرسة الجارية، وشروطه تُفحص هنا مرة ثانية. ما عداه لا يحذف.
CREATE FUNCTION privacy.erase(p_request uuid, p_guardian_too boolean, p_academic boolean, p_by uuid) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
    v_request  privacy.request;
    v_guardian uuid;
    v_counts   jsonb;
BEGIN
    SELECT * INTO v_request FROM privacy.request r WHERE r.id = p_request AND r.tenant_id = platform.current_tenant() FOR UPDATE;
    IF v_request.id IS NULL OR v_request.kind <> 'erasure' OR v_request.status <> 'open' THEN
        RAISE EXCEPTION 'no open erasure request %', p_request USING ERRCODE = 'check_violation', CONSTRAINT = 'request_closed';
    END IF;
    IF p_guardian_too THEN
        v_guardian := v_request.requester_profile_id;
        PERFORM 1 FROM fees.guardian_balance b WHERE b.tenant_id = v_request.tenant_id AND b.guardian_profile_id = v_guardian FOR UPDATE;
        IF EXISTS (SELECT 1 FROM fees.guardian_balance b WHERE b.tenant_id = v_request.tenant_id AND b.guardian_profile_id = v_guardian AND (b.outstanding <> 0 OR b.credit <> 0)) THEN
            RAISE EXCEPTION 'the guardian has a balance' USING ERRCODE = 'check_violation', CONSTRAINT = 'balance_open';
        END IF;
        IF NOT EXISTS (SELECT 1 FROM ref.profile f WHERE f.tenant_id = v_request.tenant_id AND f.profile_id = v_guardian AND f.kind = 'guardian') THEN
            RAISE EXCEPTION 'only a guardian account is deleted this way' USING ERRCODE = 'check_violation', CONSTRAINT = 'not_a_guardian';
        END IF;
    END IF;
    UPDATE privacy.request r SET status = 'erasing', handled_by = p_by, handled_at = now() WHERE r.id = v_request.id;
    v_counts := privacy.erase_people(v_request.tenant_id, v_request.student_id, v_guardian, p_academic);
    INSERT INTO privacy.erasure (request_id, tenant_id, student_id, guardian_id, academic, erased_by, counts)
        VALUES (v_request.id, v_request.tenant_id, v_request.student_id, v_guardian, p_academic, p_by, v_counts);
    RETURN v_counts;
END $$;
REVOKE ALL ON FUNCTION privacy.erase(uuid, boolean, boolean, uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION privacy.erase(uuid, boolean, boolean, uuid) TO edu_app;

-- بعد استعادة نسخة أقدم: كل حذف في السجل يُعاد. لأداة الاستعادة وحدها، لا للتطبيق.
CREATE FUNCTION privacy.reapply(p_tenant uuid) RETURNS integer
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
    v_row record;
    v_n   integer := 0;
BEGIN
    FOR v_row IN SELECT * FROM privacy.erasure e WHERE p_tenant IS NULL OR e.tenant_id = p_tenant ORDER BY e.erased_at LOOP
        PERFORM privacy.erase_people(v_row.tenant_id, v_row.student_id, v_row.guardian_id, v_row.academic);
        v_n := v_n + 1;
    END LOOP;
    RETURN v_n;
END $$;
REVOKE ALL ON FUNCTION privacy.reapply(uuid) FROM PUBLIC;

-- 5) مدة لما كان بلا مدة -----------------------------------------------------------
-- صفوف ملف الاستيراد كما كُتبت (أسماء وهويات وجوالات) تكفي 90 يومًا لمراجعة ما استُورد، والدفعة نفسها تبقى بأعدادها.
-- بعد استعادة المدرسة إلى لحظة أسبق: الطلبات وسجل الحذف باقيان كما هما، فيُعاد حذف من حُذف، ولا يعود عداد الطلبات إلى رقم استُعمل.
CREATE OR REPLACE FUNCTION platform.after_restore(p_tenant uuid) RETURNS void LANGUAGE sql SET search_path = pg_catalog, pg_temp AS $$
    UPDATE student.guardian_link g SET guardian_person_id = p.merged_into_id FROM ref.person p WHERE g.tenant_id = p_tenant AND p.person_id = g.guardian_person_id AND p.merged_into_id IS NOT NULL;
    UPDATE ref.profile f SET person_id = p.merged_into_id FROM ref.person p WHERE f.tenant_id = p_tenant AND p.person_id = f.person_id AND p.merged_into_id IS NOT NULL;
    INSERT INTO platform.document_series AS s (tenant_id, code, year, next_number)
        SELECT r.tenant_id, 'DR', split_part(r.number, '-', 2)::integer, max(split_part(r.number, '-', 3)::bigint) + 1 FROM privacy.request r WHERE r.tenant_id = p_tenant GROUP BY 1, 3
        ON CONFLICT (tenant_id, code, year) DO UPDATE SET next_number = greatest(s.next_number, excluded.next_number);
    SELECT privacy.reapply(p_tenant);
    SELECT family.sync(p_tenant, NULL);
$$;

CREATE OR REPLACE FUNCTION student.delete_abandoned_imports() RETURNS integer
LANGUAGE sql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    WITH gone AS (
        DELETE FROM student.import_batch WHERE status <> 'completed' AND created_at < now() - interval '30 days' RETURNING 1
    ), rows AS (
        DELETE FROM student.import_row r USING student.import_batch b WHERE b.tenant_id = r.tenant_id AND b.id = r.import_id AND b.status = 'completed' AND b.created_at < now() - interval '90 days'
    )
    SELECT count(*)::integer FROM gone
$$;

-- الأحداث المنشورة فيها أسماء، ولا تلزم بعد وصولها إلا لإعادة نشرها إن ضاعت الرسائل. ومعرّفات ما استُلم أطول منها، فلا يُعالج حدث مرتين.
CREATE INDEX outbox_published ON platform.outbox (published_at) WHERE published_at IS NOT NULL;
CREATE INDEX inbox_processed ON platform.inbox (processed_at);
CREATE FUNCTION platform.forget_old_messages(p_limit integer) RETURNS integer
LANGUAGE sql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    WITH events AS (
        DELETE FROM platform.outbox o WHERE o.id IN (SELECT x.id FROM platform.outbox x WHERE x.published_at < now() - interval '14 days' ORDER BY x.published_at LIMIT p_limit) RETURNING 1
    ), received AS (
        DELETE FROM platform.inbox i WHERE (i.event_id, i.consumer) IN (SELECT x.event_id, x.consumer FROM platform.inbox x WHERE x.processed_at < now() - interval '60 days' ORDER BY x.processed_at LIMIT p_limit) RETURNING 1
    )
    SELECT ((SELECT count(*) FROM events) + (SELECT count(*) FROM received))::integer
$$;
REVOKE ALL ON FUNCTION platform.forget_old_messages(integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION platform.forget_old_messages(integer) TO edu_app;

-- رقم الطلب في سجل التدقيق -----------------------------------------------------
CREATE OR REPLACE FUNCTION platform.audit_label(p_type text, p_id text)
 RETURNS text
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
DECLARE
    v_id uuid;
BEGIN
    IF p_id !~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' THEN
        RETURN NULL;
    END IF;
    v_id := p_id::uuid;
    RETURN CASE p_type
        WHEN 'student' THEN (SELECT s.student_number FROM student.student s WHERE s.id = v_id)
        WHEN 'student.student' THEN (SELECT s.student_number FROM student.student s WHERE s.id = v_id)
        WHEN 'students' THEN (SELECT s.student_number FROM student.student s WHERE s.id = v_id) -- باب الطلاب، فتحه موظف المجموعة على طالب بعينه
        WHEN 'invoice' THEN (SELECT i.number FROM fees.invoice i WHERE i.id = v_id)
        WHEN 'credit_note' THEN (SELECT n.number FROM fees.credit_note n WHERE n.id = v_id)
        WHEN 'payment' THEN (SELECT p.receipt_number FROM fees.payment p WHERE p.id = v_id)
        WHEN 'refund' THEN (SELECT r.number FROM fees.refund r WHERE r.id = v_id)
        WHEN 'document' THEN (SELECT d.number FROM documents.document d WHERE d.id = v_id)
        WHEN 'admission.application' THEN (SELECT a.number FROM admission.application a WHERE a.id = v_id)
        WHEN 'data_request' THEN (SELECT q.number FROM privacy.request q WHERE q.id = v_id)
        WHEN 'section' THEN (SELECT x.code FROM academic.section x WHERE x.id = v_id)
    END;
END $function$;
