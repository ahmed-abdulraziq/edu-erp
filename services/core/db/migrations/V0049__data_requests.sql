-- المرحلة 9 من 1ب: طلبات أصحاب البيانات في النواة: الإذن، والرسائل، وحذف حساب شخص، ومدة لما كان يبقى بلا مدة.

INSERT INTO identity.permission (code, product, description, audience, section, sort_order, campus_scoped, requires) VALUES
    ('sis.privacy.manage', 'sis', '{"ar": "طلبات أصحاب البيانات: اطلاع وتصحيح وحذف", "en": "Personal data requests: access, correction and deletion"}', 'staff', 'school', 85, false, '{sis.student.read}');
INSERT INTO identity.role_permission (role_id, permission_code) VALUES ('7a000000-0000-7000-8000-000000000001', 'sis.privacy.manage');

-- 1) الرسائل: بلا أي بيان من بيانات الطالب، فالتفاصيل في التطبيق -------------------------
INSERT INTO notify.template (tenant_id, code, channel, locale, subject, body)
SELECT NULL, t.code, c.channel::notify.channel, t.locale,
       CASE c.channel WHEN 'in_app' THEN t.subject WHEN 'push' THEN t.school END,
       CASE c.channel WHEN 'sms' THEN t.school || ': ' || t.body ELSE t.body END
FROM (VALUES
 ('privacy.received', 'ar', '{{school}}', 'وصل طلبك', 'وصل طلب البيانات {{number}}. ترد المدرسة قبل {{due}}.'),
 ('privacy.received', 'en', '{{school_en}}', 'Request received', 'Data request {{number}} received. The school replies by {{due}}.'),
 ('privacy.extended', 'ar', '{{school}}', 'موعد جديد لطلبك', 'مُدّد موعد طلب البيانات {{number}} إلى {{due}}. السبب في التطبيق.'),
 ('privacy.extended', 'en', '{{school_en}}', 'New date for your request', 'Data request {{number}} is extended to {{due}}. See the reason in the app.'),
 ('privacy.ready', 'ar', '{{school}}', 'نسخة بياناتك جاهزة', 'نسخة البيانات {{number}} جاهزة. نزّلها من التطبيق قبل {{until}}.'),
 ('privacy.ready', 'en', '{{school_en}}', 'Your data copy is ready', 'Data copy {{number}} is ready. Download it from the app by {{until}}.'),
 ('privacy.corrected', 'ar', '{{school}}', 'صُحّح البيان', 'نُفّذ طلب التصحيح {{number}}.'),
 ('privacy.corrected', 'en', '{{school_en}}', 'Correction made', 'Correction request {{number}} is done.'),
 ('privacy.refused', 'ar', '{{school}}', 'رد على طلبك', 'اعتذرت المدرسة عن طلب البيانات {{number}}. السبب في التطبيق.'),
 ('privacy.refused', 'en', '{{school_en}}', 'Reply to your request', 'The school declined data request {{number}}. See the reason in the app.'),
 ('privacy.erased', 'ar', '{{school}}', 'حُذفت البيانات', 'نُفّذ طلب الحذف {{number}}.'),
 ('privacy.erased', 'en', '{{school_en}}', 'Data deleted', 'Deletion request {{number}} is done.')
) AS t(code, locale, school, subject, body) CROSS JOIN (VALUES ('in_app'), ('push'), ('sms')) AS c(channel);

INSERT INTO notify.template (tenant_id, code, channel, locale, subject, body)
SELECT NULL, t.code, c.channel::notify.channel, t.locale, t.subject, CASE c.channel WHEN 'email' THEN t.body || CASE t.locale WHEN 'ar' THEN E'\n\nافتحه من «طلبات البيانات» في بوابة {{school}}.' ELSE E'\n\nOpen it from "Data requests" in the {{school_en}} portal.' END ELSE t.body END
FROM (VALUES
 ('privacy.staff_new', 'ar', 'طلب بيانات جديد', 'وصل طلب البيانات {{number}}. آخر موعد للرد {{due}}.'),
 ('privacy.staff_new', 'en', 'New data request', 'Data request {{number}} arrived. Reply by {{due}}.'),
 ('privacy.staff_due', 'ar', 'طلب بيانات يقترب موعده', 'طلب البيانات {{number}} ينتظر الرد، وآخر موعد {{due}}.'),
 ('privacy.staff_due', 'en', 'Data request due soon', 'Data request {{number}} is waiting. Reply by {{due}}.'),
 ('privacy.staff_overdue', 'ar', 'طلب بيانات فات موعده', 'فات موعد الرد على طلب البيانات {{number}}، وكان {{due}}.'),
 ('privacy.staff_overdue', 'en', 'Data request overdue', 'Data request {{number}} is overdue. It was due on {{due}}.')
) AS t(code, locale, subject, body) CROSS JOIN (VALUES ('in_app'), ('email')) AS c(channel);

-- 2) حذف حساب ولي أمر أو طالب بطلبه ---------------------------------------------------
-- السجل بمعرّفات وحدها، ومنه يُعاد الحذف بعد استعادة نسخة أقدم. وبلا tenant_id عمدًا: يبقى ولو حُذفت المدرسة.
CREATE TABLE identity.erasure (
    request_id       uuid        PRIMARY KEY,
    school_tenant_id uuid        NOT NULL,
    profile_ids      uuid[]      NOT NULL,
    student_id       uuid,
    academic         boolean     NOT NULL,
    erased_at        timestamptz NOT NULL DEFAULT now(),
    counts           jsonb       NOT NULL
);

-- من لا ملف له في غير هذه المدرسة يُحذف كله، ومن له ملف في غيرها يُحذف ملفه فيها ورسائلها إليه، ويبقى حسابه.
CREATE FUNCTION identity.erase_profiles(p_tenant uuid, p_profiles uuid[]) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
    v_people uuid[];
    v_phones text[];
    v_rows   bigint;
    v_counts jsonb := '{}';
BEGIN
    IF EXISTS (SELECT 1 FROM identity.profile p WHERE p.tenant_id = p_tenant AND p.id = ANY (p_profiles) AND p.kind NOT IN ('guardian', 'student')) THEN
        RAISE EXCEPTION 'only guardians and students are erased this way' USING ERRCODE = 'check_violation', CONSTRAINT = 'not_erasable';
    END IF;
    PERFORM set_config('app.tenant_id', p_tenant::text, true);
    SELECT array_agg(DISTINCT p.person_id) INTO v_people FROM identity.profile p
    WHERE p.tenant_id = p_tenant AND p.id = ANY (p_profiles) AND NOT EXISTS (SELECT 1 FROM identity.profile o WHERE o.person_id = p.person_id AND o.id <> ALL (p_profiles))
      AND NOT EXISTS (SELECT 1 FROM identity.platform_operator o WHERE o.person_id = p.person_id) AND NOT EXISTS (SELECT 1 FROM commerce.billing_contact b WHERE b.person_id = p.person_id);
    SELECT COALESCE(array_agg(DISTINCT x.id), '{}') INTO v_people FROM (SELECT unnest(v_people) AS id UNION SELECT m.id FROM identity.person m WHERE m.merged_into_id = ANY (v_people)) x WHERE x.id IS NOT NULL;
    SELECT array_agg(i.value_normalized::text) INTO v_phones FROM identity.person_identifier i WHERE i.person_id = ANY (v_people) AND i.kind = 'phone';

    DELETE FROM notify.message m WHERE m.recipient_profile_id = ANY (p_profiles) OR m.recipient_person_id = ANY (v_people);
    GET DIAGNOSTICS v_rows = ROW_COUNT; v_counts := v_counts || jsonb_build_object('messages', v_rows);
    DELETE FROM notify.device d WHERE d.person_id = ANY (v_people);
    DELETE FROM notify.preference d WHERE d.person_id = ANY (v_people);
    DELETE FROM identity.oidc_token t WHERE t."Subject" = ANY (v_people::text[]);
    DELETE FROM identity.oidc_authorization a WHERE a."Subject" = ANY (v_people::text[]);
    DELETE FROM identity.session s WHERE s.person_id = ANY (v_people) OR s.profile_id = ANY (p_profiles);
    DELETE FROM identity.trusted_device d WHERE d.person_id = ANY (v_people);
    DELETE FROM identity.password_reset d WHERE d.person_id = ANY (v_people);
    DELETE FROM identity.otp_challenge d WHERE d.person_id = ANY (v_people) OR d.phone::text = ANY (v_phones);
    DELETE FROM identity.mfa_factor d WHERE d.person_id = ANY (v_people);
    DELETE FROM identity.credential d WHERE d.person_id = ANY (v_people);
    DELETE FROM identity.student_code d WHERE d.person_id = ANY (v_people);
    DELETE FROM identity.invitation d WHERE d.tenant_id = p_tenant AND d.profile_id = ANY (p_profiles);
    DELETE FROM identity.person_identifier d WHERE d.person_id = ANY (v_people);
    GET DIAGNOSTICS v_rows = ROW_COUNT; v_counts := v_counts || jsonb_build_object('contacts', v_rows);
    DELETE FROM identity.role_assignment d WHERE d.tenant_id = p_tenant AND d.profile_id = ANY (p_profiles);
    DELETE FROM identity.profile p WHERE p.tenant_id = p_tenant AND p.id = ANY (p_profiles);
    GET DIAGNOSTICS v_rows = ROW_COUNT; v_counts := v_counts || jsonb_build_object('profiles', v_rows);
    UPDATE identity.person p SET merged_into_id = NULL, status = 'anonymized' WHERE p.id = ANY (v_people) AND p.merged_into_id IS NOT NULL;
    DELETE FROM identity.person p WHERE p.id = ANY (v_people);
    GET DIAGNOSTICS v_rows = ROW_COUNT; v_counts := v_counts || jsonb_build_object('people', v_rows);
    -- ردود الإنشاء المحفوظة لمفتاح التكرار فيها الاسم، وعمرها يوم
    DELETE FROM platform.idempotency i WHERE i.created_at < now() - interval '1 day';
    RETURN v_counts;
END $$;
REVOKE ALL ON FUNCTION identity.erase_profiles(uuid, uuid[]) FROM PUBLIC;

-- باب الخدمة: يسجّل الحذف مع تنفيذه. وإعادته بالطلب نفسه لا تفعل شيئًا.
CREATE FUNCTION identity.erase(p_request uuid, p_tenant uuid, p_profiles uuid[], p_student uuid, p_academic boolean) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE v_counts jsonb;
BEGIN
    PERFORM pg_advisory_xact_lock(hashtextextended('erasure:' || p_request::text, 0));
    SELECT e.counts INTO v_counts FROM identity.erasure e WHERE e.request_id = p_request;
    IF FOUND THEN
        RETURN v_counts;
    END IF;
    v_counts := identity.erase_profiles(p_tenant, p_profiles);
    INSERT INTO identity.erasure (request_id, school_tenant_id, profile_ids, student_id, academic, counts) VALUES (p_request, p_tenant, p_profiles, p_student, p_academic, v_counts);
    RETURN v_counts;
END $$;
REVOKE ALL ON FUNCTION identity.erase(uuid, uuid, uuid[], uuid, boolean) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION identity.erase(uuid, uuid, uuid[], uuid, boolean) TO edu_app;

-- بعد استعادة نسخة أقدم من قاعدة النواة. لأداة الاستعادة وحدها.
CREATE FUNCTION identity.reapply_erasures(p_tenant uuid) RETURNS integer
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
    v_row record;
    v_n   integer := 0;
BEGIN
    FOR v_row IN SELECT * FROM identity.erasure e WHERE p_tenant IS NULL OR e.school_tenant_id = p_tenant ORDER BY e.erased_at LOOP
        PERFORM identity.erase_profiles(v_row.school_tenant_id, v_row.profile_ids);
        v_n := v_n + 1;
    END LOOP;
    RETURN v_n;
END $$;
REVOKE ALL ON FUNCTION identity.reapply_erasures(uuid) FROM PUBLIC;

-- بعد استعادة المدرسة: من دُمج يعود باسم الباقي كما كان، ومن حُذف يُحذف ثانية.
-- وملف أُنشئ بعد اللحظة لم يعد موجودًا: جلسته تُنهى، ودعوته تُحذف، ورسائله تبقى لصاحبها بلا ملف.
CREATE OR REPLACE FUNCTION platform.after_restore(p_tenant uuid) RETURNS void LANGUAGE sql SET search_path = pg_catalog, pg_temp AS $$
    UPDATE identity.profile f SET person_id = p.merged_into_id FROM identity.person p WHERE f.tenant_id = p_tenant AND p.id = f.person_id AND p.merged_into_id IS NOT NULL;
    UPDATE notify.message m SET recipient_person_id = p.merged_into_id FROM identity.person p WHERE m.tenant_id = p_tenant AND p.id = m.recipient_person_id AND p.merged_into_id IS NOT NULL;
    SELECT identity.reapply_erasures(p_tenant);
    UPDATE identity.session s SET profile_id = NULL, ended_at = coalesce(s.ended_at, now()), end_reason = coalesce(s.end_reason, 'by_school')
        WHERE s.profile_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM identity.profile f WHERE f.id = s.profile_id);
    DELETE FROM identity.invitation i WHERE i.tenant_id = p_tenant AND NOT EXISTS (SELECT 1 FROM identity.profile f WHERE f.tenant_id = i.tenant_id AND f.id = i.profile_id);
    UPDATE notify.message m SET recipient_profile_id = NULL
        WHERE m.tenant_id = p_tenant AND m.recipient_profile_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM identity.profile f WHERE f.id = m.recipient_profile_id);
$$;

-- 3) مدة للأحداث المنشورة ومعرّفات ما استُلم وردود مفتاح التكرار، كما في إدارة الطلاب ------------
CREATE INDEX outbox_published ON platform.outbox (published_at) WHERE published_at IS NOT NULL;
CREATE INDEX inbox_processed ON platform.inbox (processed_at);
CREATE INDEX idempotency_created ON platform.idempotency (created_at);
CREATE FUNCTION platform.forget_old_messages(p_limit integer) RETURNS integer
LANGUAGE sql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    WITH events AS (
        DELETE FROM platform.outbox o WHERE o.id IN (SELECT x.id FROM platform.outbox x WHERE x.published_at < now() - interval '14 days' ORDER BY x.published_at LIMIT p_limit) RETURNING 1
    ), received AS (
        DELETE FROM platform.inbox i WHERE (i.event_id, i.consumer) IN (SELECT x.event_id, x.consumer FROM platform.inbox x WHERE x.processed_at < now() - interval '60 days' ORDER BY x.processed_at LIMIT p_limit) RETURNING 1
    ), answers AS (
        DELETE FROM platform.idempotency i WHERE (i.client_id, i.key) IN (SELECT x.client_id, x.key FROM platform.idempotency x WHERE x.created_at < now() - interval '2 days' ORDER BY x.created_at LIMIT p_limit) RETURNING 1
    )
    SELECT ((SELECT count(*) FROM events) + (SELECT count(*) FROM received) + (SELECT count(*) FROM answers))::integer
$$;
REVOKE ALL ON FUNCTION platform.forget_old_messages(integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION platform.forget_old_messages(integer) TO edu_app;
