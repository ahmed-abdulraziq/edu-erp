-- الشريحة 1ب، المرحلة 8: عقد المجموعة. السعر على مجموع طلاب المدارس المغطاة، وسطر لكل مدرسة في فاتورة واحدة تدفعها المجموعة.
-- مدرسة لها اشتراك واحد يعمل في كل وقت: اشتراكها أو اشتراك مجموعتها. فتغطية لم تنته (valid_to فارغ) واحدة على الأكثر، وتنتهي في يومها لا في يوم لاحق.

CREATE UNIQUE INDEX subscription_coverage_live_uq ON commerce.subscription_coverage (tenant_id, product) WHERE valid_to IS NULL;
CREATE INDEX subscription_account_idx ON commerce.subscription (customer_account_id);

ALTER TABLE commerce.saas_invoice DROP CONSTRAINT saas_invoice_reason_check,
    ADD CONSTRAINT saas_invoice_reason_check CHECK (reason IN ('installment', 'count', 'upgrade', 'settlement', 'school_added'));

-- ---------------------------------------------------------------------
-- 1) الحساب لصاحبه: مدرسة يغطيها عقد المجموعة ترى فواتيرها هي إن وُجدت، ولا ترى فاتورة من فواتير المجموعة
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION commerce.current_account() RETURNS uuid
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT a.id FROM commerce.customer_account a JOIN org.tenant t ON t.organization_id = a.organization_id
    WHERE t.id = platform.current_tenant() ORDER BY a.created_at DESC, a.id LIMIT 1
$$;

-- والمجموعة ترى سطور مدارسها كلها في فواتيرها
DROP POLICY own_account ON commerce.saas_invoice_line;
CREATE POLICY own_account ON commerce.saas_invoice_line FOR SELECT TO edu_app
    USING (EXISTS (SELECT 1 FROM commerce.saas_invoice i WHERE i.id = invoice_id));

-- من يُبلَّغ بحالة الفوترة: عند صاحب الحساب، لا في كل مدرسة يغطيها
CREATE OR REPLACE FUNCTION commerce.billing_people(p_subscription uuid) RETURNS TABLE (tenant_id uuid, profile_id uuid)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT DISTINCT ON (pr.person_id) t.id, pr.id
    FROM commerce.subscription s
    JOIN commerce.customer_account ca ON ca.id = s.customer_account_id
    JOIN org.tenant t ON t.organization_id = ca.organization_id
    JOIN identity.profile pr ON pr.tenant_id = t.id AND pr.status = 'active'
    WHERE s.id = p_subscription
      AND (EXISTS (SELECT 1 FROM commerce.billing_contact b WHERE b.customer_account_id = ca.id AND b.person_id = pr.person_id)
           OR EXISTS (SELECT 1 FROM identity.role_assignment a JOIN identity.role_permission rp ON rp.role_id = a.role_id
                      WHERE a.profile_id = pr.id AND a.tenant_id = t.id AND rp.permission_code = 'core.billing.manage'
                        AND a.valid_from <= now() AND (a.valid_to IS NULL OR a.valid_to > now())))
    ORDER BY pr.person_id, pr.created_at
$$;

-- مسؤولو المدارس المغطاة: يُبلَّغون بما يوقف عملهم وحده، وبلا مبلغ
CREATE FUNCTION commerce.covered_people(p_subscription uuid) RETURNS TABLE (tenant_id uuid, profile_id uuid)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT DISTINCT c.tenant_id, pr.id
    FROM commerce.subscription_coverage c JOIN identity.profile pr ON pr.tenant_id = c.tenant_id AND pr.status = 'active'
    WHERE c.subscription_id = p_subscription AND c.valid_to IS NULL AND c.source = 'group'
      AND EXISTS (SELECT 1 FROM identity.role_assignment a JOIN identity.role_permission rp ON rp.role_id = a.role_id
                  WHERE a.profile_id = pr.id AND a.tenant_id = c.tenant_id AND rp.permission_code = 'core.billing.manage'
                    AND a.valid_from <= now() AND (a.valid_to IS NULL OR a.valid_to > now()))
$$;
REVOKE ALL ON FUNCTION commerce.covered_people(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION commerce.covered_people(uuid) TO edu_ops;

-- ---------------------------------------------------------------------
-- 2) الحذف: مدرسة يغطيها عقد المجموعة لا تُحذف بتأخر المجموعة. تغادرها أولًا، ثم تمر بمراحلها هي ورسائلها
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION commerce.shares_subscription(p_tenant uuid) RETURNS boolean LANGUAGE sql STABLE AS $$
    SELECT EXISTS (SELECT 1 FROM commerce.subscription_coverage c WHERE c.tenant_id = p_tenant AND c.valid_to IS NULL AND c.source = 'group')
$$;

CREATE OR REPLACE FUNCTION commerce.retention_ends_on(p_tenant uuid) RETURNS date LANGUAGE sql STABLE AS $$
    SELECT CASE WHEN bool_and(s.state = 'cancelled')
                THEN max((s.state_since AT TIME ZONE 'Asia/Riyadh')::date + (s.lifecycle_policy->>'retention_days')::int) END
    FROM commerce.subscription_coverage c JOIN commerce.subscription s ON s.id = c.subscription_id
    WHERE c.tenant_id = p_tenant AND c.valid_to IS NULL AND s.state <> 'terminated'
$$;

-- كما في V0036، بحساب المدرسة وتغطيتها الجارية وحدهما
CREATE OR REPLACE FUNCTION commerce.purge_school(p_request uuid) RETURNS jsonb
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
    IF EXISTS (SELECT 1 FROM commerce.subscription_coverage c JOIN commerce.subscription s ON s.id = c.subscription_id WHERE c.tenant_id = v_tenant AND c.valid_to IS NULL AND s.state <> 'terminated') THEN
        RAISE EXCEPTION 'tenant % still has a subscription', v_tenant;
    END IF;
    PERFORM set_config('app.tenant_id', v_tenant::text, true);
    SELECT t.organization_id INTO v_org FROM org.tenant t WHERE t.id = v_tenant;
    SELECT array_agg(a.id) INTO v_account FROM commerce.customer_account a WHERE a.organization_id = v_org; -- حسابها هي، لا حساب مجموعة كانت تغطيها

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

CREATE OR REPLACE FUNCTION org.ops_school_overview()
 RETURNS TABLE(tenant_id uuid, short_code text, name jsonb, status text, created_at timestamp with time zone, campus_count integer, plan_code text, plan_name jsonb, subscription_state text, period_end date, admin_status text, self_service boolean, order_problem text)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
    SELECT t.id, o.short_code, o.name, t.status::text, t.created_at,
           (SELECT count(*)::integer FROM org.org_unit u WHERE u.tenant_id = t.id AND u.kind = 'campus'),
           s.code, s.name, s.state, s.period_end,
           (   SELECT CASE WHEN count(*) = 0 THEN 'none' WHEN bool_or(p.status = 'active') THEN 'active' ELSE 'invited' END
               FROM identity.profile p
               JOIN identity.role_assignment ra ON ra.tenant_id = p.tenant_id AND ra.profile_id = p.id
               JOIN identity.role r ON r.id = ra.role_id
               WHERE p.tenant_id = t.id AND r.code = 'school_admin' AND p.status IN ('invited', 'active')),
           EXISTS (SELECT 1 FROM commerce.trial_registration tr WHERE tr.tenant_id = t.id),
           (SELECT so.problem FROM commerce.saas_order so WHERE so.school_id = t.id AND so.problem IS NOT NULL AND so.status <> 'paid' ORDER BY so.placed_at DESC LIMIT 1)
    FROM org.tenant t
    JOIN org.organization o ON o.id = t.organization_id
    LEFT JOIN LATERAL (
        SELECT pl.code, pl.name, sub.state::text AS state, sub.current_period_end AS period_end
        FROM commerce.subscription_coverage c
        JOIN commerce.subscription sub ON sub.id = c.subscription_id
        JOIN commerce.plan pl ON pl.id = sub.plan_id
        WHERE c.tenant_id = t.id AND c.product = 'sis'
          AND c.valid_to IS NULL LIMIT 1) s ON true
    WHERE o.kind = 'school'
    ORDER BY t.created_at DESC
    LIMIT 500
$function$;

-- ---------------------------------------------------------------------
-- 3) الرسائل
-- ---------------------------------------------------------------------
INSERT INTO notify.template (code, channel, locale, subject, body) VALUES
('billing.covered', 'email', 'ar', '{{school}} ضمن عقد مجموعتها', E'صار اشتراك {{school}} ضمن عقد مجموعتها من اليوم. بياناتها كما هي، وفواتير الاشتراك وتجديده عند المجموعة.\n\n{{url}}'),
('billing.covered', 'email', 'en', '{{school_en}} is covered by its group', E'From today {{school_en}} is covered by its group''s contract. Its data stays as it is; the group handles subscription invoices and renewal.\n\n{{url}}'),
('billing.covered', 'in_app', 'ar', 'اشتراك المدرسة ضمن عقد المجموعة', 'الفواتير والتجديد عند المجموعة، وبيانات المدرسة كما هي.'),
('billing.covered', 'in_app', 'en', 'Covered by the group contract', 'The group handles invoices and renewal. The school''s data stays as it is.'),
('billing.left_group', 'email', 'ar', 'اشتراك {{school}} بعد مغادرة المجموعة', E'لم يعد عقد المجموعة يغطي {{school}}. كل بياناتها باقية معها، والنظام يعمل كاملًا حتى {{until}}. بعدها يصير للقراءة فقط ما لم تشترك المدرسة وحدها.\n\nالاشتراك من هنا:\n{{url}}'),
('billing.left_group', 'email', 'en', 'The {{school_en}} subscription after leaving the group', E'The group contract no longer covers {{school_en}}. All its data stays with it, and the system works in full until {{until}}. After that it becomes read-only unless the school subscribes on its own.\n\nSubscribe here:\n{{url}}'),
('billing.left_group', 'in_app', 'ar', 'اشتركوا قبل {{until}}', 'غادرت المدرسة المجموعة. يعمل النظام كاملًا حتى {{until}}، ثم يصير للقراءة فقط ما لم تشترك وحدها.'),
('billing.left_group', 'in_app', 'en', 'Subscribe before {{until}}', 'The school left its group. The system works in full until {{until}}, then becomes read-only unless the school subscribes on its own.'),
('billing.group_stage', 'email', 'ar', 'توقف اشتراك المجموعة الذي يغطي {{school}}', E'اشتراك المجموعة الذي يغطي {{school}} انتهى أو تأخر سداده، فتوقف الإدخال في النظام، وقد يُعلَّق الدخول إليه بعد {{until}}. بيانات المدرسة محفوظة ولا تُحذف وهي ضمن المجموعة.\n\nراجعوا إدارة المجموعة. وإن أردتم اشتراكًا للمدرسة وحدها فتواصلوا معنا.\n{{url}}'),
('billing.group_stage', 'email', 'en', 'The group subscription covering {{school_en}} has stopped', E'The group subscription that covers {{school_en}} has ended or is unpaid. Nothing new can be entered, and sign-in may be suspended after {{until}}. The school''s data is kept, and is not deleted while the school is in the group.\n\nPlease contact your group. If you want a subscription for the school alone, talk to us.\n{{url}}'),
('billing.group_stage', 'in_app', 'ar', 'توقف اشتراك المجموعة', 'انتهى الاشتراك الذي يغطي المدرسة أو تأخر سداده. بياناتها محفوظة. راجعوا إدارة المجموعة قبل {{until}}.'),
('billing.group_stage', 'in_app', 'en', 'The group subscription has stopped', 'The subscription covering the school has ended or is unpaid. Its data is kept. Contact your group before {{until}}.'),
('billing.group_stage', 'sms', 'ar', NULL, 'توقف اشتراك المجموعة الذي يغطي {{school}}، والبيانات محفوظة. راجعوا إدارة المجموعة قبل {{until}}: {{url}}'),
('billing.group_stage', 'sms', 'en', NULL, 'The group subscription covering {{school_en}} has stopped; its data is kept. Contact your group before {{until}}: {{url}}');
