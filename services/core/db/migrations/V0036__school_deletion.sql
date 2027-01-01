-- الشريحة 1ب، المرحلة 6: حذف بيانات مدرسة انتهى احتفاظها، بعد أن يحذف كل منتج ما عنده.
-- يبقى: اسم المؤسسة وحسابها، وفواتيرنا لها ودفعاتها (واجب ضريبي علينا)، وقراءات الاستخدام (أعداد)، وسجل التدقيق (معرّفات)، وشهادة الحذف.

ALTER TABLE commerce.deletion_request
    ADD COLUMN rejected_by uuid REFERENCES identity.person(id),
    ADD COLUMN decision_note text,
    ADD COLUMN archived_documents int;

-- أسباب المنع نفسها عند الطلب والموافقة، ويراها من يطلب قبل أن يضغط
CREATE FUNCTION commerce.shares_subscription(p_tenant uuid) RETURNS boolean LANGUAGE sql STABLE AS $$
    SELECT EXISTS (SELECT 1 FROM commerce.subscription_coverage mine JOIN commerce.subscription_coverage other ON other.subscription_id = mine.subscription_id AND other.tenant_id <> mine.tenant_id
                   WHERE mine.tenant_id = p_tenant)
$$;

CREATE FUNCTION commerce.purge_school(p_request uuid) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
    v_request  commerce.deletion_request;
    v_tenant   uuid;
    v_org      uuid;
    v_account  uuid[];
    v_people   uuid[];
    v_phones   text[];
    v_counts   jsonb := '{}';
    v_rows     bigint;
    v_table    oid;
BEGIN
    SELECT * INTO v_request FROM commerce.deletion_request d WHERE d.id = p_request FOR UPDATE;
    IF v_request.status IS DISTINCT FROM 'products_done' THEN
        RAISE EXCEPTION 'deletion % is not ready for the platform step', p_request;
    END IF;
    v_tenant := v_request.tenant_id;
    IF EXISTS (SELECT 1 FROM commerce.subscription_coverage c JOIN commerce.subscription s ON s.id = c.subscription_id WHERE c.tenant_id = v_tenant AND s.state <> 'terminated') THEN
        RAISE EXCEPTION 'tenant % still has a subscription', v_tenant;
    END IF;
    PERFORM set_config('app.tenant_id', v_tenant::text, true);
    SELECT t.organization_id INTO v_org FROM org.tenant t WHERE t.id = v_tenant;
    SELECT array_agg(DISTINCT s.customer_account_id) INTO v_account FROM commerce.subscription_coverage c JOIN commerce.subscription s ON s.id = c.subscription_id WHERE c.tenant_id = v_tenant;

    -- أشخاص لا ملف لهم في غير هذه المدرسة، ومن دُمج فيهم. من له ملف في مدرسة أخرى يبقى بحسابه.
    SELECT array_agg(DISTINCT p.person_id) INTO v_people FROM identity.profile p
    WHERE p.tenant_id = v_tenant AND NOT EXISTS (SELECT 1 FROM identity.profile o WHERE o.person_id = p.person_id AND o.tenant_id <> v_tenant)
      AND NOT EXISTS (SELECT 1 FROM identity.platform_operator o WHERE o.person_id = p.person_id);
    SELECT array_agg(DISTINCT x.id) INTO v_people FROM (SELECT unnest(v_people) AS id UNION SELECT m.id FROM identity.person m WHERE m.merged_into_id = ANY (v_people)
        AND NOT EXISTS (SELECT 1 FROM identity.profile o WHERE o.person_id = m.id AND o.tenant_id <> v_tenant)) x;
    v_people := COALESCE(v_people, '{}');
    SELECT array_agg(i.value_normalized::text) INTO v_phones FROM identity.person_identifier i WHERE i.person_id = ANY (v_people) AND i.kind = 'phone';

    DELETE FROM notify.message m WHERE m.tenant_id = v_tenant OR m.recipient_person_id = ANY (v_people);
    GET DIAGNOSTICS v_rows = ROW_COUNT;
    v_counts := v_counts || jsonb_build_object('notify.message', v_rows);
    DELETE FROM notify.device d WHERE d.person_id = ANY (v_people);
    DELETE FROM notify.preference d WHERE d.person_id = ANY (v_people);
    DELETE FROM notify.template t WHERE t.tenant_id = v_tenant;

    DELETE FROM identity.oidc_token t WHERE t."Subject" = ANY (v_people::text[]);
    DELETE FROM identity.oidc_authorization a WHERE a."Subject" = ANY (v_people::text[]);
    DELETE FROM identity.trusted_device d WHERE d.person_id = ANY (v_people);
    DELETE FROM identity.password_reset d WHERE d.person_id = ANY (v_people);
    DELETE FROM identity.otp_challenge d WHERE d.person_id = ANY (v_people) OR d.phone::text = ANY (v_phones);
    DELETE FROM identity.mfa_factor d WHERE d.person_id = ANY (v_people);
    DELETE FROM identity.credential d WHERE d.person_id = ANY (v_people);
    DELETE FROM identity.student_code d WHERE d.person_id = ANY (v_people);
    DELETE FROM identity.invitation d WHERE d.tenant_id = v_tenant;
    DELETE FROM identity.person_identifier d WHERE d.person_id = ANY (v_people) OR d.scope_tenant_id = v_tenant;
    DELETE FROM identity.role_assignment d WHERE d.tenant_id = v_tenant;
    DELETE FROM identity.role_permission d WHERE EXISTS (SELECT 1 FROM identity.role r WHERE r.id = d.role_id AND r.tenant_id = v_tenant);
    DELETE FROM identity.role d WHERE d.tenant_id = v_tenant;

    DELETE FROM sharing.relationship_approval a USING sharing.service_relationship r WHERE r.id = a.relationship_id AND v_tenant IN (r.client_tenant_id, r.provider_tenant_id);
    DELETE FROM sharing.service_relationship r WHERE v_tenant IN (r.client_tenant_id, r.provider_tenant_id);
    DELETE FROM identity.profile d WHERE d.tenant_id = v_tenant;
    GET DIAGNOSTICS v_rows = ROW_COUNT;
    v_counts := v_counts || jsonb_build_object('identity.profile', v_rows);

    -- حساب العميل يبقى باسمه وعنوانه الضريبي، بلا أشخاصه ولا بطاقته
    DELETE FROM commerce.billing_contact b WHERE b.customer_account_id = ANY (v_account);
    UPDATE commerce.payment_method m SET gateway_token = NULL, display_hint = NULL, last_four = NULL, brand = NULL, expires_on = NULL, is_default = false, removed_at = COALESCE(m.removed_at, now())
        WHERE m.customer_account_id = ANY (v_account);
    UPDATE commerce.payment_method m SET added_by = NULL WHERE m.added_by = ANY (v_people);
    UPDATE commerce.saas_checkout m SET started_by = NULL WHERE m.started_by = ANY (v_people);
    UPDATE commerce.subscription_state_history m SET actor_person_id = NULL WHERE m.actor_person_id = ANY (v_people);

    UPDATE identity.person p SET merged_into_id = NULL, status = 'anonymized' WHERE p.id = ANY (v_people) AND p.merged_into_id IS NOT NULL;
    DELETE FROM identity.person p WHERE p.id = ANY (v_people);
    GET DIAGNOSTICS v_rows = ROW_COUNT;
    v_counts := v_counts || jsonb_build_object('identity.person', v_rows);

    DELETE FROM org.function_setting d WHERE d.tenant_id = v_tenant;
    DELETE FROM org.tenant_policy d WHERE d.tenant_id = v_tenant;
    UPDATE org.org_unit d SET parent_unit_id = NULL WHERE d.tenant_id = v_tenant AND d.parent_unit_id IS NOT NULL;
    DELETE FROM org.org_unit d WHERE d.tenant_id = v_tenant;
    DELETE FROM org.group_school_link d WHERE d.school_org_id = v_org;
    DELETE FROM platform.outbox o WHERE o.tenant_id = v_tenant AND o.published_at IS NOT NULL;
    DELETE FROM platform.idempotency i WHERE i.created_at < now() - interval '2 days'; -- يحمل معرّفات، وعمره يوم واحد أصلًا
    UPDATE org.tenant t SET status = 'deleted', version = t.version + 1, updated_at = now() WHERE t.id = v_tenant;

    -- جدول جديد نسيناه يوقف الحذف، ولا تصدر شهادة بما لم يحدث
    FOR v_table IN SELECT c.oid FROM pg_class c JOIN pg_attribute a ON a.attrelid = c.oid AND a.attname = 'tenant_id' AND NOT a.attisdropped
            WHERE c.relkind IN ('r', 'p') AND NOT c.relispartition AND c.relnamespace <> 'commerce'::regnamespace AND c.oid <> 'platform.outbox'::regclass LOOP
        EXECUTE format('SELECT count(*) FROM %s WHERE tenant_id = $1', v_table::regclass) INTO v_rows USING v_tenant;
        IF v_rows > 0 THEN
            RAISE EXCEPTION '% rows of tenant % remain in %', v_rows, v_tenant, v_table::regclass;
        END IF;
    END LOOP;
    RETURN v_counts;
END $$;
REVOKE ALL ON FUNCTION commerce.purge_school(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION commerce.purge_school(uuid) TO edu_ops;

-- رسائل لم تُرسل بعد لمدرسة: الحذف ينتظرها، فرسالته نفسها منها
CREATE FUNCTION commerce.messages_waiting(p_tenant uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT EXISTS (SELECT 1 FROM commerce.collection_step s JOIN commerce.subscription_coverage c ON c.subscription_id = s.subscription_id WHERE c.tenant_id = p_tenant AND s.outcome IN ('queued', 'sending') AND s.occurred_at > now() - interval '1 hour')
        OR EXISTS (SELECT 1 FROM notify.message m WHERE m.tenant_id = p_tenant AND m.status = 'queued' AND m.created_at > now() - interval '1 hour')
$$;
REVOKE ALL ON FUNCTION commerce.messages_waiting(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION commerce.messages_waiting(uuid) TO edu_ops;

INSERT INTO notify.template (tenant_id, code, channel, locale, subject, body)
SELECT NULL, 'billing.deleting', t.channel::notify.channel, t.locale, t.subject, t.body
FROM (VALUES
 ('email', 'ar', 'بدأ حذف بيانات {{school}}', E'انتهت مدة الاحتفاظ ببيانات {{school}} بعد انتهاء اشتراكها، وبدأ حذفها اليوم من أنظمتنا.\n\nتبقى الفواتير الضريبية التي أصدرتها المدرسة ست سنوات كما يطلب النظام، معزولة، ونسلمها لكم عند الطلب مع شهادة بما حُذف. وتخرج البيانات من نسخنا الاحتياطية خلال اثني عشر شهرًا.'),
 ('email', 'en', 'Deletion of {{school_en}} data has started', E'The retention period of {{school_en}} data ended after its subscription ended, and its deletion from our systems started today.\n\nTax invoices issued by the school are kept for six years as the law requires, isolated, and handed over on request with a certificate of what was deleted. The data leaves our backups within twelve months.')
) AS t(channel, locale, subject, body);

-- مفاتيح إلى الأشخاص وملفاتهم بلا فهارس: حذف كل شخص كان يقرأ هذه الجداول كلها، ومدرسة من 5,000 شخص توقف قاعدة الجميع دقائق
CREATE INDEX person_merged_into ON identity.person (merged_into_id) WHERE merged_into_id IS NOT NULL;
CREATE INDEX credential_person ON identity.credential (person_id);
CREATE INDEX mfa_factor_person ON identity.mfa_factor (person_id);
CREATE INDEX role_assignment_granted_by ON identity.role_assignment (granted_by) WHERE granted_by IS NOT NULL;
CREATE INDEX role_assignment_tenant ON identity.role_assignment (tenant_id);
CREATE INDEX invitation_created_by ON identity.invitation (created_by) WHERE created_by IS NOT NULL;
CREATE INDEX invitation_profile ON identity.invitation (tenant_id, profile_id);
CREATE INDEX otp_challenge_person ON identity.otp_challenge (person_id) WHERE person_id IS NOT NULL;
CREATE INDEX message_person ON notify.message (recipient_person_id) WHERE recipient_person_id IS NOT NULL;
CREATE INDEX message_profile ON notify.message (recipient_profile_id) WHERE recipient_profile_id IS NOT NULL;
