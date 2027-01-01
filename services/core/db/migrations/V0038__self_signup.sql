-- التسجيل الذاتي والتجربة والاشتراك من داخل المنتج.

-- 1) التجربة: كل مدرسة قبل عقدها الأول، بدأتها بنفسها أو بدأها فريقنا. لا رسالة لولي أمر حقيقي ولا مستند حقيقي قبله.
ALTER TABLE commerce.subscription ADD COLUMN live_since timestamptz;
COMMENT ON COLUMN commerce.subscription.live_since IS 'متى صار الاشتراك حقيقيًا بعقده الأول. فارغ: ما زالت تجربة، ولو انتهت مدتها. لا يعود فارغًا.';
UPDATE commerce.subscription SET live_since = created_at WHERE contract_id IS NOT NULL;

CREATE FUNCTION commerce.on_trial(p_tenant uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT EXISTS (SELECT 1 FROM commerce.subscription_coverage c WHERE c.tenant_id = p_tenant)
       AND NOT EXISTS (SELECT 1 FROM commerce.subscription_coverage c JOIN commerce.subscription s ON s.id = c.subscription_id WHERE c.tenant_id = p_tenant AND s.live_since IS NOT NULL)
$$;
REVOKE ALL ON FUNCTION commerce.on_trial(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION commerce.on_trial(uuid) TO edu_app;

-- حدود التجربة في سياسة الخطة، فتُنسخ مع الاشتراك
UPDATE commerce.plan SET lifecycle_policy = lifecycle_policy || '{"trial_students": 100, "trial_sms_parts": 100}';
UPDATE commerce.subscription SET lifecycle_policy = lifecycle_policy || '{"trial_students": 100, "trial_sms_parts": 100}' WHERE live_since IS NULL;

-- سجل تجاري واحد، تجربة واحدة
CREATE TABLE commerce.trial_registration (
    commercial_registration text PRIMARY KEY CHECK (commercial_registration ~ '^[0-9]{10}$'),
    tenant_id  uuid NOT NULL REFERENCES org.tenant(id),
    created_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE commerce.trial_registration IS 'بيانات منشأة لا شخص. تبقى مع حساب العميل بعد حذف بيانات المدرسة.';
GRANT SELECT, INSERT ON commerce.trial_registration TO edu_ops;
ALTER TABLE commerce.trial_registration ENABLE ROW LEVEL SECURITY;
CREATE POLICY operations ON commerce.trial_registration TO edu_ops USING (true) WITH CHECK (true);

-- 2) من يصله شيء من مدرسة في تجربتها: موظفوها وحدهم، على وسيلة وثّقها صاحبها. فارغ: يُرسل.
CREATE FUNCTION notify.trial_stops(p_tenant uuid, p_forced boolean, p_person uuid, p_channel text, p_to text, p_template text) RETURNS text
LANGUAGE sql STABLE SET search_path = pg_catalog, pg_temp AS $$
    SELECT CASE
        WHEN NOT (p_forced OR commerce.on_trial(p_tenant)) THEN NULL
        WHEN p_template = 'auth.invitation' THEN
            CASE WHEN (SELECT count(*) FROM notify.message m WHERE m.tenant_id = p_tenant AND m.template_code = 'auth.invitation' AND m.status = 'sent' AND m.created_at > now() - interval '1 day') >= 30
                 THEN 'trial_limit' END
        WHEN p_template LIKE 'billing.%' OR p_template LIKE 'signup.%' OR p_template IN ('auth.otp', 'auth.password_reset') THEN NULL
        WHEN NOT EXISTS (
            SELECT 1 FROM identity.profile p
            WHERE p.tenant_id = p_tenant AND p.kind IN ('staff', 'teacher') AND p.status = 'active' AND (p_person IS NULL OR p.person_id = p_person)
              AND ((p_person IS NOT NULL AND p_channel NOT IN ('sms', 'email')) OR EXISTS (
                    SELECT 1 FROM identity.person_identifier i WHERE i.person_id = p.person_id AND i.verified_at IS NOT NULL
                      AND i.kind = CASE p_channel WHEN 'sms' THEN 'phone' ELSE 'email' END::identity.identifier_kind AND i.value_normalized::text = lower(p_to)))) THEN 'trial'
        WHEN p_channel = 'sms' AND (SELECT coalesce(sum(m.sms_parts), 0) FROM notify.message m WHERE m.tenant_id = p_tenant AND m.channel = 'sms' AND m.status IN ('sent', 'delivered')) >= 100 THEN 'trial_limit'
    END
$$;
COMMENT ON FUNCTION notify.trial_stops(uuid, boolean, uuid, text, text, text) IS 'تُنادى في معاملة المدرسة. p_forced: المنتج نفسه يقول إن ما يرسله من بيانات التجربة.';
REVOKE ALL ON FUNCTION notify.trial_stops(uuid, boolean, uuid, text, text, text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION notify.trial_stops(uuid, boolean, uuid, text, text, text) TO edu_app;

-- ولي أمر أدخلته مدرسة في تجربتها لا يُعرف حسابه بها ولا يدخل، إلا أن يكون من موظفيها
CREATE OR REPLACE FUNCTION identity.profiles_of_person(p_person uuid)
RETURNS TABLE (profile_id uuid, tenant_id uuid, kind identity.profile_kind, status identity.profile_status, organization_name jsonb)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT p.id, p.tenant_id, p.kind, p.status, o.name
    FROM identity.profile p
    JOIN org.tenant t ON t.id = p.tenant_id
    JOIN org.organization o ON o.id = t.organization_id
    WHERE p.person_id = p_person
      AND (p.valid_to IS NULL OR p.valid_to > current_date)
      AND (p.kind <> 'guardian'
           OR EXISTS (SELECT 1 FROM identity.profile s WHERE s.person_id = p.person_id AND s.tenant_id = p.tenant_id AND s.kind IN ('staff', 'teacher') AND s.status = 'active')
           OR NOT commerce.on_trial(p.tenant_id))
    ORDER BY p.created_at, p.id
$$;

-- 3) طلب التسجيل قبل أن يصير مدرسة. ما لم يكتمل يُحذف بعد يوم، وما اكتمل تُمحى بياناته الشخصية معه.
CREATE TABLE identity.signup (
    id                 uuid PRIMARY KEY,
    token_hash         bytea NOT NULL UNIQUE,
    school_name        jsonb,
    commercial_registration text,
    expected_students  integer,
    admin_name         text,
    email              citext,
    phone              citext,
    locale             text NOT NULL,
    terms_version      text NOT NULL,
    known_email        boolean NOT NULL DEFAULT false,
    code_hash          bytea,
    code_expires_at    timestamptz,
    code_attempts      smallint NOT NULL DEFAULT 0,
    email_verified_at  timestamptz,
    phone_verified_at  timestamptz,
    completed_at       timestamptz,
    created_at         timestamptz NOT NULL DEFAULT now(),
    CHECK (phone_verified_at IS NULL OR email_verified_at IS NOT NULL),
    CHECK (completed_at IS NOT NULL OR (email IS NOT NULL AND phone IS NOT NULL AND admin_name IS NOT NULL AND school_name IS NOT NULL AND commercial_registration IS NOT NULL AND expected_students > 0))
);
COMMENT ON COLUMN identity.signup.known_email IS 'البريد لحساب قائم: صاحبه وصلته رسالة تدعوه للدخول، ومن يسجّل به لا يعرف ذلك، ولا رمز يصح.';
COMMENT ON COLUMN identity.signup.code_hash IS 'رمز البريد حتى يُوثَّق، ثم رمز الجوال';
CREATE INDEX signup_created ON identity.signup (created_at);
GRANT SELECT, INSERT, UPDATE, DELETE ON identity.signup TO edu_app;

CREATE TABLE identity.spent_proof (
    signature  bytea PRIMARY KEY,
    expires_at timestamptz NOT NULL
);
COMMENT ON TABLE identity.spent_proof IS 'إثبات عمل صُرف مرة. يُحذف بعد انتهاء مدته.';
GRANT SELECT, INSERT, DELETE ON identity.spent_proof TO edu_app;

-- 4) طلب الاشتراك: يُدفع أولًا، ثم يصير عقدًا وفاتورة ضريبية في لحظة الدفع. طلب لم يُدفع لا يترك مستندًا.
CREATE TABLE commerce.saas_order (
    id                  uuid PRIMARY KEY,
    number              text NOT NULL UNIQUE,
    customer_account_id uuid NOT NULL REFERENCES commerce.customer_account(id),
    subscription_id     uuid NOT NULL REFERENCES commerce.subscription(id),
    school_id           uuid NOT NULL REFERENCES org.tenant(id),
    plan_id             uuid NOT NULL REFERENCES commerce.plan(id),
    students            integer NOT NULL CHECK (students > 0),
    term_years          smallint NOT NULL CHECK (term_years BETWEEN 1 AND 3),
    installments        smallint NOT NULL CHECK (installments IN (1, 2)),
    amount              numeric(14,2) NOT NULL CHECK (amount > 0),
    terms_version       text NOT NULL,
    placed_by           uuid REFERENCES identity.person(id) ON DELETE SET NULL,
    placed_at           timestamptz NOT NULL,
    status              text NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'replaced', 'paid')),
    paid_at             timestamptz,
    invoice_id          uuid REFERENCES commerce.saas_invoice(id),
    problem             text,
    CHECK ((status = 'paid') = (paid_at IS NOT NULL)),
    CHECK (invoice_id IS NULL OR status = 'paid')
);
COMMENT ON COLUMN commerce.saas_order.amount IS 'المستحق عند الطلب شاملًا الضريبة: القسط الأول، أو السنة كلها';
COMMENT ON COLUMN commerce.saas_order.problem IS 'مال وصل ولم يصر عقدًا: يراه فريقنا، ويُعاد معه تلقائيًا';
CREATE UNIQUE INDEX saas_order_open ON commerce.saas_order (subscription_id) WHERE status = 'open';
CREATE INDEX saas_order_school ON commerce.saas_order (school_id, placed_at DESC);
GRANT SELECT, INSERT, UPDATE ON commerce.saas_order TO edu_ops;
ALTER TABLE commerce.saas_order ENABLE ROW LEVEL SECURITY;
CREATE POLICY operations ON commerce.saas_order TO edu_ops USING (true) WITH CHECK (true);

ALTER TABLE commerce.saas_checkout ALTER COLUMN invoice_id DROP NOT NULL, ADD COLUMN order_id uuid REFERENCES commerce.saas_order(id),
    ADD CONSTRAINT saas_checkout_for CHECK (invoice_id IS NOT NULL OR order_id IS NOT NULL);
COMMENT ON COLUMN commerce.saas_checkout.order_id IS 'دفع طلب اشتراك. وتُكتب فاتورته معه حين يُدفع.';
CREATE UNIQUE INDEX saas_checkout_order_sadad ON commerce.saas_checkout (order_id) WHERE kind = 'sadad' AND status = 'open';

-- من دفع أو وقّع من المدرسة نفسها يُحذف معها، ويبقى العقد والدفعة بلا اسمه
ALTER TABLE commerce.saas_payment DROP CONSTRAINT saas_payment_recorded_by_fkey, ADD CONSTRAINT saas_payment_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES identity.person(id) ON DELETE SET NULL;
ALTER TABLE commerce.contract DROP CONSTRAINT contract_signed_by_fkey, ADD CONSTRAINT contract_signed_by_fkey FOREIGN KEY (signed_by) REFERENCES identity.person(id) ON DELETE SET NULL;
ALTER TABLE commerce.subscription_discount DROP CONSTRAINT subscription_discount_recorded_by_fkey, ADD CONSTRAINT subscription_discount_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES identity.person(id) ON DELETE SET NULL;

-- 5) من سجّل بنفسه يظهر لفريقنا، ومن دفع ولم يبدأ اشتراكه
DROP FUNCTION org.ops_school_overview();
CREATE FUNCTION org.ops_school_overview()
RETURNS TABLE (tenant_id uuid, short_code text, name jsonb, status text, created_at timestamptz, campus_count integer, plan_code text, plan_name jsonb, subscription_state text, period_end date,
               admin_status text, self_service boolean, order_problem text)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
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
          AND c.valid_from <= current_date AND (c.valid_to IS NULL OR c.valid_to > current_date)
        ORDER BY c.valid_from DESC LIMIT 1) s ON true
    WHERE o.kind = 'school'
    ORDER BY t.created_at DESC
    LIMIT 500
$$;
REVOKE ALL ON FUNCTION org.ops_school_overview() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION org.ops_school_overview() TO edu_ops;

-- 6) رسائل التسجيل
INSERT INTO notify.template (tenant_id, code, channel, locale, subject, body) VALUES
(NULL, 'signup.email_code', 'email', 'ar', 'رمز تأكيد بريدك: {{code}}', E'رمز تأكيد بريدك لبدء تجربة مدرستك: {{code}}\n\nصالح 10 دقائق. إن لم تطلب التسجيل فتجاهل هذه الرسالة.'),
(NULL, 'signup.email_code', 'email', 'en', 'Your confirmation code: {{code}}', E'The code that confirms your email and starts your school''s trial: {{code}}\n\nIt is valid for 10 minutes. If you did not ask to sign up, ignore this message.'),
(NULL, 'signup.known_email', 'email', 'ar', 'لديك حساب بهذا البريد', E'طُلب تسجيل مدرسة جديدة ببريدك، ولبريدك حساب من قبل. ادخل بحسابك من هنا:\n{{link}}\n\nنسيت كلمة المرور؟ اطلب استعادتها من صفحة الدخول. ولتسجيل مدرسة أخرى استخدم بريدًا آخر. إن لم تطلب التسجيل فتجاهل هذه الرسالة.'),
(NULL, 'signup.known_email', 'email', 'en', 'You already have an account with this email', E'Someone asked to register a new school with your email, and it already has an account. Sign in here:\n{{link}}\n\nForgot your password? Ask for a new one on the sign-in page. To register another school, use a different email. If you did not ask to sign up, ignore this message.'),
(NULL, 'signup.welcome', 'email', 'ar', 'بدأت تجربة {{school}}', E'بدأت تجربة {{school}}، وتستمر حتى {{until}} بكل الميزات وحتى {{students}} طالب.\n\nفي التجربة لا تصل أولياء الأمور رسالة، ولا تُرسل فاتورة إلى الهيئة، والدفع تجريبي. وعند الاشتراك تبقى بيانات مدرستك كما هي وتُحذف مستندات التجربة وحدها.\n\nابدأ من هنا:\n{{link}}'),
(NULL, 'signup.welcome', 'email', 'en', 'The {{school_en}} trial has started', E'The {{school_en}} trial has started. It runs until {{until}} with every feature and up to {{students}} students.\n\nDuring the trial no message reaches a guardian, no invoice goes to ZATCA, and payments are simulated. When you subscribe, your school''s data stays as it is and only the trial documents are removed.\n\nStart here:\n{{link}}');
