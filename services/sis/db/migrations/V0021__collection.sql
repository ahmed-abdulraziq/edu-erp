-- الشريحة 1أ، المرحلة 4: التحصيل. الخزينة والدفعات والإيصالات، والدفع الإلكتروني، ورسائل ولي الأمر، والمطابقة اليومية.
--
-- أربع قواعد تحرسها القاعدة نفسها، لا الكود وحده:
--   1) لا توزَّع دفعة بأكثر من قيمتها ولا تُدفع فاتورة بأكثر من صافيها، ولو تزامنت المعاملات (قفل الصف قبل الجمع).
--   2) لا تدخل دفعة خزينة أُقفلت، ولا يتغير إقفالها.
--   3) محاولة الدفع الإلكتروني الواحدة لها دفعة واحدة، فإشعار البوابة المكرر لا يجد ما يسجله.
--   4) رصيد ولي الأمر محفوظ ويتحرك مع كل مستند في المعاملة نفسها، وتعيد المطابقة اليومية حسابه من المستندات.

-- ---------------------------------------------------------------------
-- 1) الخزينة: لكل موظف تحصيل خزينته، تُفتح وتُقفل بمطابقة النقد
-- ---------------------------------------------------------------------
ALTER TABLE fees.cash_session
    ADD COLUMN till_number     smallint NOT NULL DEFAULT 1 CHECK (till_number > 0),   -- «الخزينة 1»، ثابت للموظف
    ADD COLUMN expected_amount numeric(14,2),                                          -- عهدة الفتح + النقد المحصّل
    ADD COLUMN difference      numeric(14,2) GENERATED ALWAYS AS (counted_amount - expected_amount) STORED,
    ADD COLUMN close_note      text CHECK (length(close_note) <= 500),
    ADD CONSTRAINT cash_session_closed CHECK ((closed_at IS NULL) = (expected_amount IS NULL)),
    ADD CONSTRAINT cash_session_explained CHECK (closed_at IS NULL OR counted_amount = expected_amount OR close_note IS NOT NULL);
ALTER TABLE fees.cash_session ALTER COLUMN till_number DROP DEFAULT;
CREATE INDEX cash_session_opened ON fees.cash_session (tenant_id, opened_at DESC);

CREATE FUNCTION fees.guard_cash_session() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP = 'DELETE' AND platform.purging(OLD.tenant_id) THEN RETURN OLD; END IF;
    IF TG_OP = 'DELETE' OR OLD.closed_at IS NOT NULL THEN
        RAISE EXCEPTION 'cash session % cannot be changed after closing', OLD.id;
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER cash_session_guard BEFORE UPDATE OR DELETE ON fees.cash_session
    FOR EACH ROW EXECUTE FUNCTION fees.guard_cash_session();

-- ---------------------------------------------------------------------
-- 2) الدفعة: من الخزينة (نقد، أو شبكة مدى، أو تحويل بنكي) أو من بوابة الدفع
-- ---------------------------------------------------------------------
ALTER TABLE fees.payment DROP CONSTRAINT payment_check, DROP CONSTRAINT payment_check1;
ALTER TABLE fees.payment
    ADD COLUMN request_id  uuid,        -- معرّف طلب الموظف: الضغط مرتين لا يسجل دفعتين
    ADD COLUMN reference   text CHECK (length(reference) <= 100),   -- رقم عملية الشبكة أو الحوالة
    ADD COLUMN checkout_id uuid,        -- محاولة الدفع الإلكتروني عندنا
    ADD CONSTRAINT payment_request UNIQUE (tenant_id, request_id),
    ADD CONSTRAINT payment_checkout UNIQUE (tenant_id, checkout_id),
    ADD CONSTRAINT payment_cash_in_till CHECK (method <> 'cash' OR cash_session_id IS NOT NULL),
    ADD CONSTRAINT payment_source CHECK (
        (cash_session_id IS NOT NULL AND gateway IS NULL AND method IN ('cash', 'mada', 'bank_transfer'))
        OR (cash_session_id IS NULL AND (method = 'bank_transfer' OR (gateway IS NOT NULL AND gateway_ref IS NOT NULL))));
CREATE INDEX payment_guardian ON fees.payment (tenant_id, guardian_profile_id, received_at DESC);
CREATE INDEX payment_session ON fees.payment (tenant_id, cash_session_id);
CREATE INDEX payment_received ON fees.payment (tenant_id, received_at DESC);
-- payer_choice: دفع ولي الأمر فاتورة بعينها من رابطها أو من التطبيق
ALTER TABLE fees.allocation DROP CONSTRAINT allocation_reason_check;
ALTER TABLE fees.allocation ADD CONSTRAINT allocation_reason_check
    CHECK (reason IN ('auto_oldest_first', 'cashier_choice', 'payer_choice', 'credit_balance_applied', 'reversal'));
CREATE INDEX allocation_invoice ON fees.allocation (tenant_id, invoice_id);
CREATE INDEX allocation_payment ON fees.allocation (tenant_id, payment_id);

-- الخزينة المقفلة لا تستقبل: القفل المشترك على صفها يمنع إقفالها حتى تنتهي الدفعة
CREATE FUNCTION fees.check_payment_session() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE closed timestamptz;
BEGIN
    IF NEW.cash_session_id IS NOT NULL THEN
        SELECT closed_at INTO closed FROM fees.cash_session
            WHERE tenant_id = NEW.tenant_id AND id = NEW.cash_session_id FOR SHARE;
        IF closed IS NOT NULL THEN RAISE EXCEPTION 'cash session % is closed', NEW.cash_session_id; END IF;
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER payment_open_session BEFORE INSERT ON fees.payment
    FOR EACH ROW EXECUTE FUNCTION fees.check_payment_session();

-- رد الرصيد الدائن: يُسلَّم خارج النظام حتى 1ب، ويُسجَّل هنا كي لا يُخصم من فاتورة لاحقة بعد تسليمه
CREATE TABLE fees.credit_refund (
    id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id           uuid NOT NULL,
    request_id          uuid NOT NULL,          -- رد واحد قد يُصرف من أكثر من دفعة
    guardian_profile_id uuid NOT NULL,
    payment_id          uuid NOT NULL,
    amount              numeric(14,2) NOT NULL CHECK (amount > 0),
    refunded_on         date NOT NULL,
    note                text NOT NULL CHECK (length(note) BETWEEN 1 AND 500),   -- كيف سُلِّم، ورقم سنده
    recorded_by         uuid NOT NULL,
    recorded_at         timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, request_id, payment_id),
    FOREIGN KEY (tenant_id, payment_id) REFERENCES fees.payment(tenant_id, id)
);
CREATE INDEX credit_refund_payment ON fees.credit_refund (tenant_id, payment_id);
CREATE TRIGGER credit_refund_append_only BEFORE UPDATE OR DELETE ON fees.credit_refund
    FOR EACH ROW EXECUTE FUNCTION fees.append_only();

-- الأرصدة كما في V0006، ومعها الرد، وبقفل الصف قبل الجمع: معاملتان متزامنتان على فاتورة واحدة تُفحص الثانية بعد الأولى.
-- (NO KEY UPDATE لا يتعارض مع قفل المفتاح الخارجي الذي تحمله المعاملتان، فلا تتشابكان.)
CREATE OR REPLACE FUNCTION fees.check_balances() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE b record; p record; v_tenant uuid := COALESCE(NEW.tenant_id, OLD.tenant_id); v_invoice uuid; v_payment uuid;
BEGIN
    IF platform.purging(v_tenant) THEN RETURN NULL; END IF;
    IF TG_TABLE_NAME IN ('allocation', 'credit_note') THEN v_invoice := COALESCE(NEW.invoice_id, OLD.invoice_id); END IF;
    IF TG_TABLE_NAME IN ('allocation', 'credit_refund') THEN v_payment := COALESCE(NEW.payment_id, OLD.payment_id); END IF;
    IF v_invoice IS NOT NULL THEN
        PERFORM 1 FROM fees.invoice WHERE tenant_id = v_tenant AND id = v_invoice FOR NO KEY UPDATE;
        SELECT i.id, i.number, i.status, i.total,
               COALESCE((SELECT sum(c.total) FROM fees.credit_note c WHERE c.tenant_id = i.tenant_id AND c.invoice_id = i.id), 0) AS credited,
               COALESCE((SELECT sum(a.amount) FROM fees.allocation a WHERE a.tenant_id = i.tenant_id AND a.invoice_id = i.id), 0) AS paid
            INTO b FROM fees.invoice i WHERE i.tenant_id = v_tenant AND i.id = v_invoice;
        IF b.status <> 'issued' THEN RAISE EXCEPTION 'invoice % is not issued', b.id; END IF;
        IF b.credited > b.total THEN RAISE EXCEPTION 'credit notes exceed invoice %', b.number; END IF;
        IF b.paid < 0 OR b.paid > b.total - b.credited THEN
            RAISE EXCEPTION 'invoice % over-allocated: paid % of net %', b.number, b.paid, b.total - b.credited;
        END IF;
    END IF;
    IF v_payment IS NOT NULL THEN
        PERFORM 1 FROM fees.payment WHERE tenant_id = v_tenant AND id = v_payment FOR NO KEY UPDATE;
        SELECT pm.amount, pm.status,
               COALESCE((SELECT sum(a.amount) FROM fees.allocation a WHERE a.tenant_id = pm.tenant_id AND a.payment_id = pm.id), 0) AS used,
               COALESCE((SELECT sum(r.amount) FROM fees.credit_refund r WHERE r.tenant_id = pm.tenant_id AND r.payment_id = pm.id), 0) AS refunded
            INTO p FROM fees.payment pm WHERE pm.tenant_id = v_tenant AND pm.id = v_payment;
        IF p.status <> 'succeeded' THEN RAISE EXCEPTION 'only succeeded payments can be allocated'; END IF;
        IF p.used < 0 OR p.used + p.refunded > p.amount THEN
            RAISE EXCEPTION 'payment over-allocated: % and % refunded of %', p.used, p.refunded, p.amount;
        END IF;
    END IF;
    RETURN NULL;
END $$;
CREATE CONSTRAINT TRIGGER credit_refund_balances AFTER INSERT OR UPDATE OR DELETE ON fees.credit_refund
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION fees.check_balances();

CREATE OR REPLACE VIEW fees.v_guardian_credit AS
SELECT p.tenant_id, p.guardian_profile_id,
       sum(p.amount - COALESCE((SELECT sum(a.amount) FROM fees.allocation a WHERE a.tenant_id = p.tenant_id AND a.payment_id = p.id), 0)
                    - COALESCE((SELECT sum(r.amount) FROM fees.credit_refund r WHERE r.tenant_id = p.tenant_id AND r.payment_id = p.id), 0)) AS unallocated
FROM fees.payment p WHERE p.status = 'succeeded'
GROUP BY p.tenant_id, p.guardian_profile_id;

-- ---------------------------------------------------------------------
-- 3) رصيد ولي الأمر المحفوظ
-- ---------------------------------------------------------------------
CREATE TABLE fees.guardian_balance (
    tenant_id           uuid NOT NULL,
    guardian_profile_id uuid NOT NULL,
    billed              numeric(14,2) NOT NULL DEFAULT 0,   -- الفواتير الصادرة
    credited            numeric(14,2) NOT NULL DEFAULT 0,   -- الإشعارات الدائنة
    received            numeric(14,2) NOT NULL DEFAULT 0,   -- الدفعات الناجحة
    refunded            numeric(14,2) NOT NULL DEFAULT 0,
    allocated           numeric(14,2) NOT NULL DEFAULT 0,   -- صافي التوزيع على الفواتير
    outstanding         numeric(14,2) GENERATED ALWAYS AS (billed - credited - allocated) STORED,
    credit              numeric(14,2) GENERATED ALWAYS AS (received - refunded - allocated) STORED,
    updated_at          timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (tenant_id, guardian_profile_id)
);

CREATE FUNCTION fees.move_balance(p_tenant uuid, p_guardian uuid, p_billed numeric, p_credited numeric, p_received numeric, p_refunded numeric, p_allocated numeric)
RETURNS void LANGUAGE sql AS $$
    INSERT INTO fees.guardian_balance AS b (tenant_id, guardian_profile_id, billed, credited, received, refunded, allocated)
    VALUES (p_tenant, p_guardian, p_billed, p_credited, p_received, p_refunded, p_allocated)
    ON CONFLICT (tenant_id, guardian_profile_id) DO UPDATE SET
        billed = b.billed + excluded.billed, credited = b.credited + excluded.credited, received = b.received + excluded.received,
        refunded = b.refunded + excluded.refunded, allocated = b.allocated + excluded.allocated, updated_at = now()
$$;

CREATE FUNCTION fees.track_balance() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE g uuid;
BEGIN
    IF TG_TABLE_NAME = 'invoice' THEN
        IF NEW.status = 'issued' AND (TG_OP = 'INSERT' OR OLD.status <> 'issued') THEN
            PERFORM fees.move_balance(NEW.tenant_id, NEW.guardian_profile_id, NEW.total, 0, 0, 0, 0);
        END IF;
    ELSIF TG_TABLE_NAME = 'payment' THEN
        IF NEW.status = 'succeeded' AND (TG_OP = 'INSERT' OR OLD.status <> 'succeeded') THEN
            PERFORM fees.move_balance(NEW.tenant_id, NEW.guardian_profile_id, 0, 0, NEW.amount, 0, 0);
        END IF;
    ELSIF TG_TABLE_NAME = 'credit_refund' THEN
        PERFORM fees.move_balance(NEW.tenant_id, NEW.guardian_profile_id, 0, 0, 0, NEW.amount, 0);
    ELSE
        SELECT guardian_profile_id INTO g FROM fees.invoice WHERE tenant_id = NEW.tenant_id AND id = NEW.invoice_id;
        IF TG_TABLE_NAME = 'credit_note' THEN
            PERFORM fees.move_balance(NEW.tenant_id, g, 0, NEW.total, 0, 0, 0);
        ELSE
            PERFORM fees.move_balance(NEW.tenant_id, g, 0, 0, 0, 0, NEW.amount);
        END IF;
    END IF;
    RETURN NULL;
END $$;
CREATE TRIGGER invoice_balance AFTER INSERT OR UPDATE OF status ON fees.invoice FOR EACH ROW EXECUTE FUNCTION fees.track_balance();
CREATE TRIGGER payment_balance AFTER INSERT OR UPDATE OF status ON fees.payment FOR EACH ROW EXECUTE FUNCTION fees.track_balance();
CREATE TRIGGER credit_note_balance AFTER INSERT ON fees.credit_note FOR EACH ROW EXECUTE FUNCTION fees.track_balance();
CREATE TRIGGER allocation_balance AFTER INSERT ON fees.allocation FOR EACH ROW EXECUTE FUNCTION fees.track_balance();
CREATE TRIGGER credit_refund_balance AFTER INSERT ON fees.credit_refund FOR EACH ROW EXECUTE FUNCTION fees.track_balance();

-- المصدر الذي تُقارن به الأرصدة المحفوظة: من المستندات وحدها
CREATE VIEW fees.v_guardian_source AS
SELECT tenant_id, guardian_profile_id, sum(billed) AS billed, sum(credited) AS credited, sum(received) AS received, sum(refunded) AS refunded, sum(allocated) AS allocated
FROM (
    SELECT tenant_id, guardian_profile_id, total AS billed, 0 AS credited, 0 AS received, 0 AS refunded, 0 AS allocated FROM fees.invoice WHERE status = 'issued'
    UNION ALL SELECT c.tenant_id, i.guardian_profile_id, 0, c.total, 0, 0, 0 FROM fees.credit_note c JOIN fees.invoice i ON i.tenant_id = c.tenant_id AND i.id = c.invoice_id
    UNION ALL SELECT tenant_id, guardian_profile_id, 0, 0, amount, 0, 0 FROM fees.payment WHERE status = 'succeeded'
    UNION ALL SELECT tenant_id, guardian_profile_id, 0, 0, 0, amount, 0 FROM fees.credit_refund
    UNION ALL SELECT a.tenant_id, i.guardian_profile_id, 0, 0, 0, 0, a.amount FROM fees.allocation a JOIN fees.invoice i ON i.tenant_id = a.tenant_id AND i.id = a.invoice_id
) s GROUP BY tenant_id, guardian_profile_id;

INSERT INTO fees.guardian_balance (tenant_id, guardian_profile_id, billed, credited, received, refunded, allocated)
SELECT tenant_id, guardian_profile_id, billed, credited, received, refunded, allocated FROM fees.v_guardian_source;

-- ---------------------------------------------------------------------
-- 4) الدفع الإلكتروني
-- ---------------------------------------------------------------------
-- حساب المدرسة لدى البوابة: المال يذهب إليه مباشرة، ومفتاحه مشفّر بمفاتيح الحقول
CREATE TABLE fees.gateway_account (
    tenant_id      uuid PRIMARY KEY,
    gateway        text NOT NULL CHECK (gateway IN ('moyasar')),
    secret_key_enc bytea NOT NULL,
    key_version    smallint NOT NULL,
    key_hint       text NOT NULL,             -- آخر أربعة أحرف، لتعرف المدرسة أي مفتاح حُفظ
    connected_by   uuid NOT NULL,
    connected_at   timestamptz NOT NULL DEFAULT now()
);

-- رابط الفاتورة في الرسالة: معرّف عشوائي لا يُخمَّن، يفتح ملخص الفاتورة ودفعها بلا دخول
CREATE TABLE fees.invoice_link (
    token      text PRIMARY KEY CHECK (length(token) >= 22),
    tenant_id  uuid NOT NULL,
    invoice_id uuid NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, invoice_id),
    FOREIGN KEY (tenant_id, invoice_id) REFERENCES fees.invoice(tenant_id, id)
);

-- محاولة دفع: صفحة دفع واحدة لدى البوابة بمبلغ محدد. لا تصير دفعة إلا بعد أن نجلبها من البوابة ونجدها مدفوعة
CREATE TABLE fees.checkout (
    id                  uuid PRIMARY KEY,
    tenant_id           uuid NOT NULL,
    guardian_profile_id uuid NOT NULL,
    invoice_id          uuid NOT NULL,
    amount              numeric(14,2) NOT NULL CHECK (amount > 0),
    currency            char(3) NOT NULL,
    gateway             text NOT NULL,
    gateway_ref         text,                  -- معرّف صفحة الدفع عند البوابة
    url                 text,
    status              text NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'paid', 'expired', 'canceled', 'mismatch')),
    created_at          timestamptz NOT NULL DEFAULT now(),
    expires_at          timestamptz NOT NULL,
    finished_at         timestamptz,
    notifications       integer NOT NULL DEFAULT 0,   -- كم مرة أخبرتنا البوابة، والأولى وحدها لها أثر
    next_check_at       timestamptz NOT NULL,         -- نسأل البوابة بأنفسنا إن لم يصل إشعار
    error               text,
    UNIQUE (tenant_id, id),
    UNIQUE (gateway, gateway_ref),
    FOREIGN KEY (tenant_id, invoice_id) REFERENCES fees.invoice(tenant_id, id),
    CHECK ((status = 'open') = (finished_at IS NULL))
);
CREATE INDEX checkout_invoice ON fees.checkout (tenant_id, invoice_id, created_at DESC);
CREATE INDEX checkout_waiting ON fees.checkout (next_check_at) WHERE status = 'open';
ALTER TABLE fees.payment ADD FOREIGN KEY (tenant_id, checkout_id) REFERENCES fees.checkout(tenant_id, id);

-- ---------------------------------------------------------------------
-- 5) رسائل ولي الأمر: تُكتب مع سببها في المعاملة نفسها، ويرسلها عامل عبر النواة
-- ---------------------------------------------------------------------
CREATE TABLE fees.guardian_message (
    id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id           uuid NOT NULL,
    guardian_profile_id uuid NOT NULL,
    template_code       text NOT NULL,
    dedupe_key          text NOT NULL,         -- مثل reminder:<الفاتورة>:-3 فلا تُرسل مرتين
    invoice_id          uuid,
    payment_id          uuid,
    created_at          timestamptz NOT NULL DEFAULT now(),
    status              text NOT NULL DEFAULT 'waiting' CHECK (status IN ('waiting', 'sent', 'skipped', 'failed')),
    attempts            smallint NOT NULL DEFAULT 0,
    next_attempt_at     timestamptz NOT NULL DEFAULT now(),
    finished_at         timestamptz,
    error               text,
    UNIQUE (tenant_id, dedupe_key),
    CHECK ((status = 'waiting') = (finished_at IS NULL)),
    CHECK (invoice_id IS NOT NULL OR payment_id IS NOT NULL),
    FOREIGN KEY (tenant_id, invoice_id) REFERENCES fees.invoice(tenant_id, id),
    FOREIGN KEY (tenant_id, payment_id) REFERENCES fees.payment(tenant_id, id)
);
CREATE INDEX guardian_message_waiting ON fees.guardian_message (next_attempt_at) WHERE status = 'waiting';
CREATE INDEX guardian_message_invoice ON fees.guardian_message (tenant_id, invoice_id);

-- ---------------------------------------------------------------------
-- 6) المطابقة اليومية
-- ---------------------------------------------------------------------
CREATE TABLE fees.reconciliation (
    id               uuid PRIMARY KEY,
    tenant_id        uuid NOT NULL,
    local_day        date NOT NULL,           -- يوم إجراء المطابقة بتوقيت المدرسة
    trigger          text NOT NULL CHECK (trigger IN ('schedule', 'manual')),
    started_at       timestamptz NOT NULL,
    finished_at      timestamptz NOT NULL,
    guardians        integer NOT NULL,
    documents        integer NOT NULL,        -- فواتير وإشعارات ودفعات
    gateway_payments integer,                 -- فارغ: لا بوابة متصلة، أو لم تُجب
    outstanding      numeric(14,2) NOT NULL,
    credit           numeric(14,2) NOT NULL,
    differences      integer NOT NULL,
    UNIQUE (tenant_id, id)
);
CREATE INDEX reconciliation_day ON fees.reconciliation (tenant_id, started_at DESC);

CREATE TABLE fees.reconciliation_difference (
    id                uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id         uuid NOT NULL,
    reconciliation_id uuid NOT NULL,
    kind              text NOT NULL,          -- guardian_balance، invoice_lines، receipt_numbers، gateway_missing_here...
    subject           text NOT NULL,          -- رقم المستند أو معرّف ولي الأمر
    expected          numeric(14,2),
    actual            numeric(14,2),
    detail            text,
    FOREIGN KEY (tenant_id, reconciliation_id) REFERENCES fees.reconciliation(tenant_id, id)
);
CREATE INDEX reconciliation_difference_run ON fees.reconciliation_difference (tenant_id, reconciliation_id);

-- ---------------------------------------------------------------------
-- 7) ما نُفّذ من مهام اليوم لكل مدرسة، وأمان الصفوف
-- ---------------------------------------------------------------------
ALTER TABLE fees.settings
    ADD COLUMN reminded_on   date,
    ADD COLUMN reconciled_on date;

DO $$
DECLARE t text;
BEGIN
    FOREACH t IN ARRAY ARRAY['fees.credit_refund', 'fees.guardian_balance', 'fees.gateway_account', 'fees.invoice_link', 'fees.checkout',
                             'fees.guardian_message', 'fees.reconciliation', 'fees.reconciliation_difference'] LOOP
        EXECUTE format('ALTER TABLE %s ENABLE ROW LEVEL SECURITY', t);
        EXECUTE format('CREATE POLICY tenant_isolation ON %s USING (tenant_id = platform.current_tenant())', t);
        EXECUTE format('GRANT SELECT, INSERT, UPDATE, DELETE ON %s TO edu_app', t);
    END LOOP;
    FOREACH t IN ARRAY ARRAY['fees.payment', 'fees.allocation', 'fees.guardian_balance', 'fees.guardian_message', 'fees.invoice_link'] LOOP
        EXECUTE format('ALTER TABLE %s SET (autovacuum_analyze_scale_factor = 0, autovacuum_analyze_threshold = 500)', t);
    END LOOP;
END $$;
-- العروض تُقرأ بأمان صفوف من يقرؤها، لا بصلاحية مالكها
ALTER VIEW fees.v_guardian_source SET (security_invoker = true);
ALTER VIEW fees.v_guardian_credit SET (security_invoker = true);
ALTER VIEW fees.v_invoice_balance SET (security_invoker = true);
ALTER VIEW student.v_sibling_rank SET (security_invoker = true);
ALTER VIEW family.v_sibling_rank SET (security_invoker = true);
GRANT SELECT ON fees.v_guardian_source TO edu_app;

-- ---------------------------------------------------------------------
-- 8) المهام لكل المدارس، وما يصل بلا دخول (رابط الرسالة وإشعار البوابة): أقل ما يلزم لمعرفة المدرسة
-- ---------------------------------------------------------------------
CREATE FUNCTION fees.link_target(p_token text) RETURNS TABLE (tenant_id uuid, invoice_id uuid)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT l.tenant_id, l.invoice_id FROM fees.invoice_link l WHERE l.token = p_token
$$;

CREATE FUNCTION fees.checkout_tenant(p_checkout uuid) RETURNS uuid
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT c.tenant_id FROM fees.checkout c WHERE c.id = p_checkout
$$;

CREATE FUNCTION fees.waiting_checkouts(p_now timestamptz) RETURNS TABLE (tenant_id uuid, checkout_id uuid)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT c.tenant_id, c.id FROM fees.checkout c WHERE c.status = 'open' AND c.next_check_at <= p_now ORDER BY c.next_check_at LIMIT 200
$$;

CREATE FUNCTION fees.waiting_messages(p_now timestamptz) RETURNS TABLE (tenant_id uuid)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT m.tenant_id FROM fees.guardian_message m WHERE m.status = 'waiting' AND m.next_attempt_at <= p_now
    GROUP BY m.tenant_id ORDER BY min(m.next_attempt_at)
$$;

-- التذكير من التاسعة صباحًا بتوقيت المدرسة، والمطابقة من الثانية بعد منتصف الليل: مرة في اليوم
CREATE FUNCTION fees.due_to_remind(p_now timestamptz) RETURNS TABLE (tenant_id uuid, local_day date)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT s.tenant_id, (p_now AT TIME ZONE o.timezone)::date
    FROM fees.settings s JOIN ref.organization o ON o.tenant_id = s.tenant_id
    WHERE (p_now AT TIME ZONE o.timezone)::time >= time '09:00'
      AND s.reminded_on IS DISTINCT FROM (p_now AT TIME ZONE o.timezone)::date
      AND EXISTS (SELECT 1 FROM ref.entitlement e WHERE e.tenant_id = s.tenant_id AND e.feature_code = 'sis.fees' AND e.enabled)
$$;

CREATE FUNCTION fees.due_to_reconcile(p_now timestamptz) RETURNS TABLE (tenant_id uuid, local_day date)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT s.tenant_id, (p_now AT TIME ZONE o.timezone)::date
    FROM fees.settings s JOIN ref.organization o ON o.tenant_id = s.tenant_id
    WHERE (p_now AT TIME ZONE o.timezone)::time >= time '02:00'
      AND s.reconciled_on IS DISTINCT FROM (p_now AT TIME ZONE o.timezone)::date
      AND EXISTS (SELECT 1 FROM fees.guardian_balance b WHERE b.tenant_id = s.tenant_id)
$$;

DO $$
DECLARE f text;
BEGIN
    FOREACH f IN ARRAY ARRAY['fees.link_target(text)', 'fees.checkout_tenant(uuid)', 'fees.waiting_checkouts(timestamptz)', 'fees.waiting_messages(timestamptz)',
                             'fees.due_to_remind(timestamptz)', 'fees.due_to_reconcile(timestamptz)'] LOOP
        EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC', f);
        EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO edu_app', f);
    END LOOP;
END $$;
