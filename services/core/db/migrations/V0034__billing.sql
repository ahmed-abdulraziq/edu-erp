-- الشريحة 1ب، المرحلة 6: فوترة الاشتراكات ودورة حياتها.
--
-- ما تحرسه القاعدة نفسها، لا الشيفرة وحدها:
--   1) الفاتورة الصادرة لا يتغير فيها إلا المدفوع والمخصوم بإشعار وحالة الاعتماد. والتصحيح بإشعار دائن.
--   2) لا تُفوتر فترة مرتين: خطوة الفوترة صف واحد لكل اشتراك وفترة (billing_step)، فوق الفهرس الفريد للسطور من 0004.
--   3) المدرسة تقرأ حسابها وحده (أمان الصفوف)، ولا تكتب دورها في الفوترة شيئًا: الكتابة بدور التشغيل.
--   4) لا حذف لبيانات مدرسة إلا بشخصين مختلفين وبعد انتهاء الاحتفاظ كاملًا.

-- ---------------------------------------------------------------------
-- 1) العقد والاشتراك
-- ---------------------------------------------------------------------
ALTER TABLE commerce.contract
    ADD COLUMN term_years     smallint NOT NULL DEFAULT 1 CHECK (term_years BETWEEN 1 AND 3),
    ADD COLUMN installments   smallint NOT NULL DEFAULT 1 CHECK (installments IN (1, 2)),
    ADD COLUMN assisted_setup boolean NOT NULL DEFAULT false,
    ADD COLUMN signed_by      uuid REFERENCES identity.person(id);

ALTER TABLE commerce.subscription
    ADD COLUMN installments  smallint NOT NULL DEFAULT 1 CHECK (installments IN (1, 2)),
    -- ما يسري عند التجديد: خطة أقل، أو عدد غير آخر قراءة
    ADD COLUMN next_plan_id  uuid REFERENCES commerce.plan(id),
    ADD COLUMN next_quantity numeric CHECK (next_quantity > 0),
    -- لماذا هو في مرحلته: unpaid يعود بالدفع، وended لا يعود إلا بعقد جديد
    ADD COLUMN state_reason  text NOT NULL DEFAULT 'manual_trial',
    -- مهلة بيد فريقنا: لا انتقال إلى مرحلة أشد قبلها
    ADD COLUMN hold_until    date,
    ADD COLUMN hold_reason   text,
    ADD CONSTRAINT subscription_hold CHECK ((hold_until IS NULL) = (hold_reason IS NULL));

-- عدد كل مدرسة من الالتزام، لتفصيل فاتورة المجموعة. مدرسة وحدها: عددها هو الالتزام كله
ALTER TABLE commerce.subscription_coverage ADD COLUMN committed_quantity numeric CHECK (committed_quantity > 0);

ALTER TABLE commerce.subscription_discount
    ADD COLUMN kind        text NOT NULL DEFAULT 'negotiated' CHECK (kind IN ('pilot', 'term', 'negotiated')),
    ADD COLUMN approved_by text,
    ADD COLUMN recorded_by uuid REFERENCES identity.person(id),
    ADD COLUMN created_at  timestamptz NOT NULL DEFAULT now(),
    -- ما فوق 15% بموافقة الإدارة، والاسم مع الخصم
    ADD CONSTRAINT discount_approval CHECK (kind <> 'negotiated' OR percent_off IS NULL OR percent_off <= 15 OR approved_by IS NOT NULL);

-- الفترة كما بيعت: خطتها وعددها وسعرها وخصمها تُثبَّت في أولها، فلا يتغير القسط الثاني بترقية أو قراءة لاحقة.
CREATE TABLE commerce.subscription_period (
    subscription_id  uuid NOT NULL REFERENCES commerce.subscription(id),
    starts_on        date NOT NULL,
    ends_on          date NOT NULL,            -- غير داخل: أول يوم في الفترة التالية
    plan_id          uuid NOT NULL REFERENCES commerce.plan(id),
    quantity         numeric NOT NULL CHECK (quantity > 0),
    shares           jsonb NOT NULL,           -- {معرّف المدرسة: عدد طلابها}
    list_amount      numeric(14,2) NOT NULL CHECK (list_amount >= 0),
    discount_percent numeric(5,2) NOT NULL DEFAULT 0 CHECK (discount_percent BETWEEN 0 AND 100),
    discount_amount  numeric(14,2) NOT NULL DEFAULT 0 CHECK (discount_amount >= 0),
    discount_reason  text,
    installments     smallint NOT NULL CHECK (installments IN (1, 2)),
    created_at       timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (subscription_id, starts_on),
    CHECK (ends_on > starts_on),
    CHECK (discount_amount <= list_amount),
    EXCLUDE USING gist (subscription_id WITH =, daterange(starts_on, ends_on, '[)') WITH &&)
);

-- كل خطوة فوترة مرة واحدة، ولو عمل محركان أو أعيد التشغيل في اليوم نفسه.
CREATE TABLE commerce.billing_step (
    subscription_id  uuid NOT NULL REFERENCES commerce.subscription(id),
    kind             text NOT NULL CHECK (kind IN ('installment', 'count', 'settlement', 'renewal_offer', 'renewed')),
    period_start     date NOT NULL,
    seq              smallint NOT NULL DEFAULT 1,
    outcome          text NOT NULL,            -- invoiced, free, within_commitment, nothing_due, offered, ...
    invoice_id       uuid REFERENCES commerce.saas_invoice(id),
    detail           jsonb NOT NULL DEFAULT '{}',
    done_at          timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (subscription_id, kind, period_start, seq)
);

-- ---------------------------------------------------------------------
-- 2) الفاتورة والإشعار الدائن والتحصيل
-- ---------------------------------------------------------------------
ALTER TABLE commerce.saas_invoice
    ADD COLUMN reason          text NOT NULL DEFAULT 'installment' CHECK (reason IN ('installment', 'count', 'upgrade', 'settlement')),
    ADD COLUMN credited_amount numeric(14,2) NOT NULL DEFAULT 0,
    ADD COLUMN seller          jsonb,          -- كما طُبعا يوم الإصدار
    ADD COLUMN buyer           jsonb,
    ADD COLUMN paid_at         timestamptz,
    ADD CONSTRAINT invoice_credited CHECK (credited_amount >= 0 AND credited_amount <= subtotal_amount + tax_amount),
    ADD CONSTRAINT invoice_clearance CHECK (e_invoice_status IS NULL OR e_invoice_status IN ('pending', 'cleared', 'rejected'));
ALTER TABLE commerce.saas_invoice ADD COLUMN outstanding numeric(14,2)
    GENERATED ALWAYS AS (GREATEST(subtotal_amount + tax_amount - credited_amount - amount_paid, 0)) STORED;
CREATE INDEX invoice_unpaid ON commerce.saas_invoice (customer_account_id, due_on) WHERE status IN ('issued', 'partially_paid', 'overdue');

CREATE FUNCTION commerce.guard_invoice() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        IF OLD.status <> 'draft' THEN RAISE EXCEPTION 'invoice % is issued; correct it with a credit note', OLD.number; END IF;
        RETURN OLD;
    END IF;
    IF OLD.status <> 'draft' AND (
        (NEW.id, NEW.customer_account_id, NEW.number, NEW.period_start, NEW.period_end, NEW.currency, NEW.subtotal_amount, NEW.tax_amount, NEW.issued_at, NEW.due_on, NEW.reason)
        IS DISTINCT FROM
        (OLD.id, OLD.customer_account_id, OLD.number, OLD.period_start, OLD.period_end, OLD.currency, OLD.subtotal_amount, OLD.tax_amount, OLD.issued_at, OLD.due_on, OLD.reason)
        OR NEW.seller IS DISTINCT FROM OLD.seller
        -- بيانات المشتري تُصحَّح في فاتورة رفضتها الهيئة، ولا تتغير بعد اعتمادها
        OR (NEW.buyer IS DISTINCT FROM OLD.buyer AND OLD.e_invoice_status = 'cleared')
        OR NEW.status = 'draft') THEN
        RAISE EXCEPTION 'invoice % is issued; correct it with a credit note', OLD.number;
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER invoice_immutable BEFORE UPDATE OR DELETE ON commerce.saas_invoice FOR EACH ROW EXECUTE FUNCTION commerce.guard_invoice();

CREATE FUNCTION commerce.guard_invoice_line() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE v_invoice uuid := CASE WHEN TG_OP = 'INSERT' THEN NEW.invoice_id ELSE OLD.invoice_id END;
BEGIN
    IF (SELECT status <> 'draft' FROM commerce.saas_invoice WHERE id = v_invoice) THEN
        RAISE EXCEPTION 'lines of an issued invoice do not change';
    END IF;
    RETURN COALESCE(NEW, OLD);
END $$;
CREATE TRIGGER invoice_line_immutable BEFORE INSERT OR UPDATE OR DELETE ON commerce.saas_invoice_line FOR EACH ROW EXECUTE FUNCTION commerce.guard_invoice_line();
ALTER TABLE commerce.saas_invoice_line ADD COLUMN description_en text NOT NULL DEFAULT '';

ALTER TABLE commerce.credit_note
    ADD COLUMN total_amount numeric(14,2) GENERATED ALWAYS AS (subtotal_amount + tax_amount) STORED,
    ADD COLUMN reason_en    text NOT NULL DEFAULT '',
    ADD COLUMN e_invoice_status text CHECK (e_invoice_status IN ('pending', 'cleared', 'rejected'));

-- البطاقة المحفوظة: رمز عند البوابة وما يعرّف صاحبها بها. لا رقم ولا رمز أمان يمر بنا أصلًا.
ALTER TABLE commerce.payment_method
    ADD COLUMN brand      text,
    ADD COLUMN last_four  text CHECK (last_four ~ '^[0-9]{4}$'),
    ADD COLUMN expires_on date,
    ADD COLUMN removed_at timestamptz,
    ADD COLUMN added_by   uuid REFERENCES identity.person(id);
CREATE UNIQUE INDEX payment_method_token ON commerce.payment_method (gateway, gateway_token) WHERE gateway_token IS NOT NULL;

-- محاولة دفع: رقم سداد، أو صفحة بطاقة، أو سحب من بطاقة محفوظة. ما وصل فعلًا في saas_payment.
CREATE TABLE commerce.saas_checkout (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    invoice_id       uuid NOT NULL REFERENCES commerce.saas_invoice(id),
    kind             text NOT NULL CHECK (kind IN ('sadad', 'card', 'saved_card')),
    amount           numeric(14,2) NOT NULL CHECK (amount > 0),
    status           text NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'paid', 'failed', 'expired')),
    gateway          text NOT NULL,
    gateway_ref      text UNIQUE,
    sadad_number     text,
    biller_code      text,
    biller_name      text,
    save_card        boolean NOT NULL DEFAULT false,
    attempt_on       date,                     -- يوم السحب الآلي: محاولة واحدة في اليوم
    started_by       uuid REFERENCES identity.person(id),
    failure          text,
    expires_at       timestamptz,
    next_check_at    timestamptz NOT NULL DEFAULT now(),
    created_at       timestamptz NOT NULL DEFAULT now(),
    CHECK ((kind = 'saved_card') = (attempt_on IS NOT NULL))
);
CREATE UNIQUE INDEX saas_checkout_one_sadad ON commerce.saas_checkout (invoice_id, amount) WHERE kind = 'sadad' AND status = 'open';
CREATE UNIQUE INDEX saas_checkout_one_charge ON commerce.saas_checkout (invoice_id, attempt_on) WHERE kind = 'saved_card';
CREATE INDEX saas_checkout_open ON commerce.saas_checkout (next_check_at) WHERE status = 'open';

ALTER TABLE commerce.saas_payment
    ADD COLUMN method      text NOT NULL DEFAULT 'transfer' CHECK (method IN ('sadad', 'card', 'transfer')),
    ADD COLUMN checkout_id uuid REFERENCES commerce.saas_checkout(id),
    ADD COLUMN recorded_by uuid REFERENCES identity.person(id),
    ADD COLUMN note        text;

-- مال زاد على المستحق (دفع مرتين، أو إشعار دائن بعد الدفع) يُرد بتحويل يسجله فريقنا.
CREATE TABLE commerce.saas_refund (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    invoice_id       uuid NOT NULL REFERENCES commerce.saas_invoice(id),
    amount           numeric(14,2) NOT NULL CHECK (amount > 0),
    transfer_ref     text NOT NULL,
    transferred_on   date NOT NULL,
    recorded_by      uuid REFERENCES identity.person(id),
    recorded_at      timestamptz NOT NULL DEFAULT now(),
    UNIQUE (transfer_ref)
);

-- خطوات التحصيل: المرحلة والتذكير معًا، ومفتاح يمنع تكرار التذكير نفسه في اليوم نفسه.
ALTER TABLE commerce.collection_step
    ALTER COLUMN invoice_id DROP NOT NULL,
    ADD COLUMN subscription_id uuid REFERENCES commerce.subscription(id),
    ADD COLUMN template text,
    ADD COLUMN day date,
    DROP CONSTRAINT collection_step_step_check,
    ADD CONSTRAINT collection_step_step_check CHECK (step IN ('reminder', 'retry_charge', 'grace_started', 'read_only', 'suspended', 'written_off', 'warning', 'state_changed', 'offer'));
CREATE UNIQUE INDEX collection_step_once ON commerce.collection_step (subscription_id, template, day) WHERE template IS NOT NULL;

-- ---------------------------------------------------------------------
-- 3) فاتورتنا لدى الهيئة: وحدة توقيع واحدة لمنشأتنا، وسلسلة واحدة
-- ---------------------------------------------------------------------
CREATE TABLE commerce.signing_unit (
    id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    singleton           boolean NOT NULL DEFAULT true UNIQUE CHECK (singleton),
    environment         text NOT NULL CHECK (environment IN ('stub', 'sandbox', 'simulation', 'production')),
    seller              jsonb NOT NULL,
    unit_name           text NOT NULL,
    private_key_enc     bytea NOT NULL,
    certificate_enc     bytea,
    secret_enc          bytea,
    key_version         smallint NOT NULL,
    status              text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'active')),
    last_icv            bigint NOT NULL DEFAULT 0,
    last_hash           text NOT NULL DEFAULT 'NWZlY2ViNjZmZmM4NmYzOGQ5NTI3ODZjNmQ2OTZjNzljMmRiYzIzOWRkNGU5MWI0NjcyOWQ3M2EyN2ZiNTdlOQ==',
    certificate_ends_at timestamptz,
    created_at          timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE commerce.e_document (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),   -- UUID المستند لدى الهيئة
    invoice_id       uuid NOT NULL REFERENCES commerce.saas_invoice(id),
    credit_note_id   uuid REFERENCES commerce.credit_note(id),
    signing_unit_id  uuid NOT NULL REFERENCES commerce.signing_unit(id),
    icv              bigint NOT NULL CHECK (icv > 0),
    hash             text NOT NULL,
    previous_hash    text NOT NULL,
    xml              bytea NOT NULL,           -- ما أرسلناه
    cleared_xml      bytea,                    -- ما أعادته الهيئة بختمها: هو الفاتورة أمام القانون
    qr               text,
    status           text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'cleared', 'rejected')),
    attempts         integer NOT NULL DEFAULT 0,
    next_attempt_at  timestamptz NOT NULL DEFAULT now(),
    problem          text,
    response         jsonb,
    created_at       timestamptz NOT NULL DEFAULT now(),
    answered_at      timestamptz,
    UNIQUE (signing_unit_id, icv),
    CHECK ((status = 'cleared') = (cleared_xml IS NOT NULL))
);
CREATE UNIQUE INDEX e_document_one_live ON commerce.e_document (invoice_id, COALESCE(credit_note_id, '00000000-0000-0000-0000-000000000000')) WHERE status <> 'rejected';
CREATE INDEX e_document_waiting ON commerce.e_document (icv) WHERE status = 'pending';

CREATE FUNCTION commerce.guard_e_document() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN RAISE EXCEPTION 'tax documents are kept'; END IF;
    IF OLD.status <> 'pending' OR (NEW.id, NEW.invoice_id, NEW.credit_note_id, NEW.icv, NEW.hash, NEW.previous_hash, NEW.xml)
        IS DISTINCT FROM (OLD.id, OLD.invoice_id, OLD.credit_note_id, OLD.icv, OLD.hash, OLD.previous_hash, OLD.xml) THEN
        RAISE EXCEPTION 'tax document % does not change', OLD.id;
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER e_document_immutable BEFORE UPDATE OR DELETE ON commerce.e_document FOR EACH ROW EXECUTE FUNCTION commerce.guard_e_document();

-- ---------------------------------------------------------------------
-- 4) حذف بيانات مدرسة
-- ---------------------------------------------------------------------
CREATE TABLE commerce.deletion_request (
    id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id           uuid NOT NULL REFERENCES org.tenant(id),
    school_name         jsonb NOT NULL,
    short_code          text NOT NULL,
    retention_ended_on  date NOT NULL,
    requested_by        uuid NOT NULL REFERENCES identity.person(id),
    requested_at        timestamptz NOT NULL DEFAULT now(),
    approved_by         uuid REFERENCES identity.person(id),
    approved_at         timestamptz,
    status              text NOT NULL DEFAULT 'requested' CHECK (status IN ('requested', 'rejected', 'approved', 'products_done', 'done')),
    counts              jsonb NOT NULL DEFAULT '{}',
    archive_until       date,
    certificate_number  text UNIQUE,
    completed_at        timestamptz,
    CHECK (approved_by IS NULL OR approved_by <> requested_by),
    CHECK ((status IN ('approved', 'products_done', 'done')) = (approved_by IS NOT NULL AND approved_at IS NOT NULL) OR status = 'rejected'),
    CHECK ((status = 'done') = (certificate_number IS NOT NULL))
);
CREATE UNIQUE INDEX deletion_one_open ON commerce.deletion_request (tenant_id) WHERE status <> 'rejected';

-- اليوم الذي ينتهي فيه الاحتفاظ لكل اشتراكات المدرسة. NULL: اشتراك منها لم يصل مرحلة الاحتفاظ بعد.
CREATE FUNCTION commerce.retention_ends_on(p_tenant uuid) RETURNS date
LANGUAGE sql STABLE AS $$
    SELECT CASE WHEN bool_and(s.state = 'cancelled')
                THEN max((s.state_since AT TIME ZONE 'Asia/Riyadh')::date + (s.lifecycle_policy->>'retention_days')::int) END
    FROM commerce.subscription_coverage c JOIN commerce.subscription s ON s.id = c.subscription_id
    WHERE c.tenant_id = p_tenant AND s.state <> 'terminated'
$$;

CREATE FUNCTION commerce.guard_deletion() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE v_ends date;
BEGIN
    IF TG_OP = 'DELETE' THEN RAISE EXCEPTION 'the record of a deletion is kept'; END IF;
    IF TG_OP = 'UPDATE' AND ((NEW.tenant_id, NEW.requested_by, NEW.requested_at) IS DISTINCT FROM (OLD.tenant_id, OLD.requested_by, OLD.requested_at)
        OR (OLD.approved_by IS NOT NULL AND (NEW.approved_by, NEW.approved_at) IS DISTINCT FROM (OLD.approved_by, OLD.approved_at))
        OR OLD.status IN ('rejected', 'done')) THEN
        RAISE EXCEPTION 'a deletion request does not change after it is decided';
    END IF;
    -- عند الطلب وعند الموافقة: المدرسة قد تعود بينهما
    IF TG_OP = 'INSERT' OR (NEW.status = 'approved' AND OLD.status = 'requested') THEN
        v_ends := commerce.retention_ends_on(NEW.tenant_id);
        IF v_ends IS NULL OR v_ends > (now() AT TIME ZONE 'Asia/Riyadh')::date THEN
            RAISE EXCEPTION 'retention of tenant % has not ended', NEW.tenant_id USING ERRCODE = 'check_violation', CONSTRAINT = 'retention_not_ended';
        END IF;
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER deletion_guard BEFORE INSERT OR UPDATE OR DELETE ON commerce.deletion_request FOR EACH ROW EXECUTE FUNCTION commerce.guard_deletion();

-- ---------------------------------------------------------------------
-- 5) من يقرأ ومن يكتب
-- ---------------------------------------------------------------------
-- حساب العميل الذي يغطي المدرسة الحالية: اشتراكها الخاص يتقدم على اشتراك المجموعة.
CREATE FUNCTION commerce.current_account() RETURNS uuid
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT s.customer_account_id FROM commerce.subscription_coverage c JOIN commerce.subscription s ON s.id = c.subscription_id
    WHERE c.tenant_id = platform.current_tenant() ORDER BY c.source, c.valid_from DESC LIMIT 1
$$;
REVOKE ALL ON FUNCTION commerce.current_account() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION commerce.current_account() TO edu_app;

DO $$
DECLARE t text;
BEGIN
    -- كل جداول التجارة إلا الصلاحيات (لها سياستها) والكتالوج (قراءة للجميع)
    FOREACH t IN ARRAY ARRAY['customer_account', 'billing_contact', 'contract', 'subscription', 'subscription_state_history', 'subscription_coverage',
        'subscription_discount', 'subscription_period', 'billing_step', 'document_series', 'saas_invoice', 'saas_invoice_line', 'credit_note', 'payment_method',
        'saas_checkout', 'saas_payment', 'saas_refund', 'collection_step', 'signing_unit', 'e_document', 'deletion_request', 'usage_snapshot'] LOOP
        EXECUTE format('REVOKE ALL ON commerce.%I FROM edu_app', t);
        EXECUTE format('GRANT SELECT, INSERT, UPDATE, DELETE ON commerce.%I TO edu_ops', t);
        EXECUTE format('ALTER TABLE commerce.%I ENABLE ROW LEVEL SECURITY', t);
        EXECUTE format('CREATE POLICY operations ON commerce.%I TO edu_ops USING (true) WITH CHECK (true)', t);
    END LOOP;
    FOREACH t IN ARRAY ARRAY['plan', 'plan_feature', 'plan_price', 'plan_price_tier', 'feature', 'bundle', 'bundle_plan'] LOOP
        EXECUTE format('REVOKE INSERT, UPDATE, DELETE ON commerce.%I FROM edu_app', t);
    END LOOP;
END $$;
REVOKE INSERT, UPDATE, DELETE ON commerce.entitlement FROM edu_app;
REVOKE INSERT, UPDATE ON commerce.entitlement_set FROM edu_app;
GRANT INSERT, UPDATE, DELETE ON commerce.entitlement, commerce.entitlement_set TO edu_ops;

-- المدرسة: اشتراكها وفواتيرها المعتمدة وحدها. ما لم تعتمده الهيئة لا يُعرض عليها (لا تُسلَّم الفاتورة قبل اعتمادها).
GRANT SELECT ON commerce.customer_account, commerce.subscription, commerce.subscription_period, commerce.saas_invoice, commerce.saas_invoice_line, commerce.credit_note,
    commerce.payment_method, commerce.saas_checkout, commerce.saas_payment TO edu_app;
CREATE POLICY own_account ON commerce.customer_account FOR SELECT TO edu_app USING (id = commerce.current_account());
CREATE POLICY own_account ON commerce.subscription FOR SELECT TO edu_app USING (customer_account_id = commerce.current_account());
CREATE POLICY own_account ON commerce.subscription_period FOR SELECT TO edu_app
    USING (EXISTS (SELECT 1 FROM commerce.subscription s WHERE s.id = subscription_id));
CREATE POLICY own_account ON commerce.saas_invoice FOR SELECT TO edu_app
    USING (customer_account_id = commerce.current_account() AND e_invoice_status = 'cleared');
CREATE POLICY own_account ON commerce.saas_invoice_line FOR SELECT TO edu_app
    USING (tenant_id = platform.current_tenant() AND EXISTS (SELECT 1 FROM commerce.saas_invoice i WHERE i.id = invoice_id));
CREATE POLICY own_account ON commerce.credit_note FOR SELECT TO edu_app
    USING (e_invoice_status = 'cleared' AND EXISTS (SELECT 1 FROM commerce.saas_invoice i WHERE i.id = invoice_id));
CREATE POLICY own_account ON commerce.payment_method FOR SELECT TO edu_app USING (customer_account_id = commerce.current_account());
CREATE POLICY own_account ON commerce.saas_checkout FOR SELECT TO edu_app
    USING (EXISTS (SELECT 1 FROM commerce.saas_invoice i WHERE i.id = invoice_id));
CREATE POLICY own_account ON commerce.saas_payment FOR SELECT TO edu_app
    USING (EXISTS (SELECT 1 FROM commerce.saas_invoice i WHERE i.id = invoice_id));

-- ---------------------------------------------------------------------
-- 6) ما يقرؤه محرك الفوترة عبر المدارس
-- ---------------------------------------------------------------------
-- الرسائل التي علينا لا على المدرسة: رموز الدخول والتقديم، وكل ما نرسله نحن عن الاشتراك.
CREATE FUNCTION notify.is_ours(p_template text) RETURNS boolean LANGUAGE sql IMMUTABLE AS $$
    SELECT p_template IN ('auth.otp', 'auth.password_reset', 'admissions.code') OR p_template LIKE 'billing.%'
$$;
GRANT EXECUTE ON FUNCTION notify.is_ours(text) TO edu_app;

-- الرسائل النصية المحسوبة في فترة.
CREATE FUNCTION commerce.sms_used(p_tenant uuid, p_from date, p_to date) RETURNS bigint
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT coalesce(sum(coalesce(m.sms_parts, 1)), 0)::bigint FROM notify.message m
    WHERE m.tenant_id = p_tenant AND m.channel = 'sms' AND m.status IN ('sent', 'delivered') AND NOT notify.is_ours(m.template_code)
      AND m.sent_at >= p_from::timestamp AT TIME ZONE 'Asia/Riyadh' AND m.sent_at < p_to::timestamp AT TIME ZONE 'Asia/Riyadh'
$$;

-- من يُبلَّغ بحالة الفوترة: جهات الفوترة المسجلة، ومن له إذن إدارة الاشتراك في المدرسة. ولا أحد غيرهم.
CREATE FUNCTION commerce.billing_people(p_subscription uuid) RETURNS TABLE (tenant_id uuid, profile_id uuid)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT DISTINCT ON (pr.person_id) c.tenant_id, pr.id
    FROM commerce.subscription_coverage c
    JOIN commerce.subscription s ON s.id = c.subscription_id
    JOIN identity.profile pr ON pr.tenant_id = c.tenant_id AND pr.status = 'active'
    WHERE c.subscription_id = p_subscription
      AND (EXISTS (SELECT 1 FROM commerce.billing_contact b WHERE b.customer_account_id = s.customer_account_id AND b.person_id = pr.person_id)
           OR EXISTS (SELECT 1 FROM identity.role_assignment a JOIN identity.role_permission rp ON rp.role_id = a.role_id
                      WHERE a.profile_id = pr.id AND a.tenant_id = c.tenant_id AND rp.permission_code = 'core.billing.manage'
                        AND a.valid_from <= now() AND (a.valid_to IS NULL OR a.valid_to > now())))
    ORDER BY pr.person_id, pr.created_at
$$;
REVOKE ALL ON FUNCTION commerce.sms_used(uuid, date, date), commerce.billing_people(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION commerce.sms_used(uuid, date, date), commerce.billing_people(uuid) TO edu_ops;

-- ---------------------------------------------------------------------
-- 7) الأذونات
-- ---------------------------------------------------------------------
INSERT INTO identity.permission (code, product, description) VALUES
 ('core.billing.read', 'core', '{"ar":"عرض اشتراك المدرسة وفواتيره","en":"View the school subscription and its invoices"}'),
 ('core.billing.manage', 'core', '{"ar":"مالك الحساب: دفع الاشتراك وتغييره وتصدير بيانات المدرسة","en":"Account owner: pay and change the subscription, export the school data"}');
INSERT INTO identity.role_permission (role_id, permission_code)
SELECT r.id, p.code FROM identity.role r CROSS JOIN (VALUES ('core.billing.read'), ('core.billing.manage')) AS p (code)
WHERE r.code = 'school_admin' AND r.tenant_id IS NULL;
INSERT INTO identity.role_permission (role_id, permission_code)
SELECT r.id, 'core.billing.read' FROM identity.role r WHERE r.code = 'accountant' AND r.tenant_id IS NULL;
