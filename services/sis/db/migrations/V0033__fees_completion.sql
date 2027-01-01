-- الشريحة 1ب، المرحلة 5: سداد، والاسترداد، وتصحيح مستند رفضته الهيئة، والمطابقة اليومية مع كشف البوابة.
--
-- ثلاث قواعد تحرسها القاعدة نفسها:
--   1) المبلغ يُحجز من الدفعة قبل أن يخرج من المدرسة، فلا يُرد أكثر من المدفوع ولو تزامن طلبان، وما رفضته البوابة يعود بقيد عكسي.
--   2) طلب الرد الواحد له سند واحد، والدفعة الواحدة لها رد واحد عبر البوابة، فإعادة المحاولة لا تخرج المال مرتين.
--   3) المستند المرفوض يبقى في سلسلته كما أُرسل، والمصحَّح مستند جديد بعده بالرقم والمبالغ نفسها.

-- ---------------------------------------------------------------------
-- 1) سداد: رقم للفاتورة بمبلغها، يعيش مدة ثم يصدر غيره
-- ---------------------------------------------------------------------
ALTER TABLE fees.checkout
    ADD COLUMN kind         text NOT NULL DEFAULT 'page' CHECK (kind IN ('page', 'sadad')),
    ADD COLUMN sadad_number text,
    ADD COLUMN biller_code  text,
    ADD COLUMN biller_name  text,
    ADD CONSTRAINT checkout_sadad CHECK (kind = 'sadad' OR sadad_number IS NULL);
-- رقم واحد مفتوح للفاتورة بمبلغها. تغيّر الباقي فصدر رقم آخر: الأول لا يُلغى عند سداد، فنظل نسأل عنه حتى ينتهي
CREATE UNIQUE INDEX checkout_one_sadad ON fees.checkout (tenant_id, invoice_id, amount) WHERE kind = 'sadad' AND status = 'open';

ALTER TABLE fees.gateway_account
    ADD COLUMN sadad_enabled  boolean NOT NULL DEFAULT false,   -- تفعّله ميسر لحساب المدرسة أولًا، ثم تفتحه المدرسة هنا
    ADD COLUMN hook_id        uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,   -- في عنوان الإشعارات، ولا يُخمَّن
    ADD COLUMN hook_ref       text,                              -- معرّف الإشعار عند البوابة
    ADD COLUMN hook_active    boolean NOT NULL DEFAULT false;    -- بلا إشعارات نسأل عن أرقام سداد أكثر

CREATE FUNCTION fees.hook_tenant(p_hook uuid) RETURNS uuid
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT a.tenant_id FROM fees.gateway_account a WHERE a.hook_id = p_hook
$$;

-- ---------------------------------------------------------------------
-- 2) الاسترداد
-- ---------------------------------------------------------------------
ALTER TABLE platform.document_series DROP CONSTRAINT document_series_code_check;
ALTER TABLE platform.document_series ADD CONSTRAINT document_series_code_check CHECK (code IN ('FEE', 'CN', 'RC', 'RF', 'DOC', 'ADM'));

-- سند صرف: رد من دفعة بعينها، إلى البطاقة عبر البوابة، أو نقدًا من خزينة مفتوحة، أو بتحويل تجريه المدرسة
CREATE TABLE fees.refund (
    id                  uuid PRIMARY KEY,
    tenant_id           uuid NOT NULL,
    number              text NOT NULL,
    request_id          uuid NOT NULL,          -- الضغط مرتين لا يرد مرتين
    guardian_profile_id uuid NOT NULL,
    payment_id          uuid NOT NULL,
    amount              numeric(14,2) NOT NULL CHECK (amount > 0),
    currency            char(3) NOT NULL,
    way                 text NOT NULL CHECK (way IN ('gateway', 'cash', 'bank_transfer')),
    status              text NOT NULL CHECK (status IN ('pending', 'succeeded', 'failed')),
    reason              text NOT NULL CHECK (length(reason) BETWEEN 1 AND 500),
    reference           text CHECK (length(reference) <= 100),   -- رقم الحوالة
    cash_session_id     uuid,
    gateway             text,
    gateway_ref         text,                   -- الدفعة عند البوابة، فالرد فيها حقل لا سجل
    sends               smallint NOT NULL DEFAULT 0,   -- كم مرة طُلب الرد من البوابة
    next_check_at       timestamptz,
    error               text,
    requested_by        uuid NOT NULL,
    requested_at        timestamptz NOT NULL DEFAULT now(),
    finished_at         timestamptz,
    UNIQUE (tenant_id, id),
    UNIQUE (tenant_id, number),
    UNIQUE (tenant_id, request_id),
    FOREIGN KEY (tenant_id, payment_id) REFERENCES fees.payment(tenant_id, id),
    CHECK ((status = 'pending') = (finished_at IS NULL)),
    CHECK ((status = 'pending') = (next_check_at IS NOT NULL)),
    CHECK (way = 'gateway' OR status = 'succeeded'),
    CHECK ((way = 'cash') = (cash_session_id IS NOT NULL)),
    CHECK ((way = 'gateway') = (gateway IS NOT NULL AND gateway_ref IS NOT NULL)),
    CHECK ((way = 'bank_transfer') = (reference IS NOT NULL))
);
CREATE UNIQUE INDEX refund_one_at_gateway ON fees.refund (tenant_id, payment_id) WHERE way = 'gateway' AND status <> 'failed';
CREATE INDEX refund_payment ON fees.refund (tenant_id, payment_id);
CREATE INDEX refund_guardian ON fees.refund (tenant_id, guardian_profile_id, requested_at DESC);
CREATE INDEX refund_requested ON fees.refund (tenant_id, requested_at DESC);
CREATE INDEX refund_session ON fees.refund (tenant_id, cash_session_id) WHERE cash_session_id IS NOT NULL;
CREATE INDEX refund_waiting ON fees.refund (next_check_at) WHERE status = 'pending';
CREATE TRIGGER refund_open_session BEFORE INSERT ON fees.refund
    FOR EACH ROW EXECUTE FUNCTION fees.check_payment_session();

-- السند لا يُمحى ولا يتغير، إلا حالة الرد الذي ينتظر البوابة
CREATE FUNCTION fees.guard_refund() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE changing text[] := ARRAY['status', 'sends', 'next_check_at', 'error', 'finished_at'];
BEGIN
    IF TG_OP = 'DELETE' AND platform.purging(OLD.tenant_id) THEN RETURN OLD; END IF;
    IF TG_OP = 'DELETE' OR OLD.status <> 'pending' OR (to_jsonb(NEW) - changing) IS DISTINCT FROM (to_jsonb(OLD) - changing) THEN
        RAISE EXCEPTION 'refund % cannot be changed', OLD.number;
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER refund_guard BEFORE UPDATE OR DELETE ON fees.refund FOR EACH ROW EXECUTE FUNCTION fees.guard_refund();

-- أثر الرد على الرصيد: يُكتب مع السند، ويُعكس إن رفضته البوابة نهائيًا. ما قبل هذه المرحلة بلا سند
ALTER TABLE fees.credit_refund DROP CONSTRAINT credit_refund_amount_check;
ALTER TABLE fees.credit_refund
    ADD COLUMN refund_id   uuid,
    ADD COLUMN reverses_id uuid,
    ADD CONSTRAINT credit_refund_sign CHECK (amount <> 0 AND (amount < 0) = (reverses_id IS NOT NULL)),
    ADD CONSTRAINT credit_refund_reversed_once UNIQUE (reverses_id),
    ADD FOREIGN KEY (tenant_id, refund_id) REFERENCES fees.refund(tenant_id, id),
    ADD FOREIGN KEY (reverses_id) REFERENCES fees.credit_refund(id);
CREATE INDEX credit_refund_refund ON fees.credit_refund (tenant_id, refund_id);

CREATE FUNCTION fees.waiting_refunds(p_now timestamptz) RETURNS TABLE (tenant_id uuid, refund_id uuid)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT r.tenant_id, r.id FROM fees.refund r WHERE r.status = 'pending' AND r.next_check_at <= p_now ORDER BY r.next_check_at LIMIT 200
$$;

ALTER TABLE fees.guardian_message
    ADD COLUMN refund_id uuid,
    ADD FOREIGN KEY (tenant_id, refund_id) REFERENCES fees.refund(tenant_id, id);

-- ---------------------------------------------------------------------
-- 3) تصحيح مستند رفضته الهيئة
-- ---------------------------------------------------------------------
-- المرفوض يبقى في مكانه من السلسلة ومعه سبب رفضه، ويحل محله مستند جديد. المستند الساري واحد لكل فاتورة أو إشعار
ALTER TABLE einvoice.zatca_document
    ADD COLUMN superseded_at timestamptz,
    ADD CONSTRAINT zatca_superseded_rejected CHECK (superseded_at IS NULL OR status = 'rejected');
DROP INDEX einvoice.zatca_one_per_invoice;
DROP INDEX einvoice.zatca_one_per_credit_note;
CREATE UNIQUE INDEX zatca_one_per_invoice ON einvoice.zatca_document (tenant_id, invoice_id) WHERE invoice_id IS NOT NULL AND superseded_at IS NULL;
CREATE UNIQUE INDEX zatca_one_per_credit_note ON einvoice.zatca_document (tenant_id, credit_note_id) WHERE credit_note_id IS NOT NULL AND superseded_at IS NULL;
CREATE INDEX zatca_attempts_invoice ON einvoice.zatca_document (tenant_id, invoice_id) WHERE superseded_at IS NOT NULL;
CREATE INDEX zatca_attempts_credit_note ON einvoice.zatca_document (tenant_id, credit_note_id) WHERE superseded_at IS NOT NULL;

-- أثر التصحيح: ما كان مكتوبًا على المستند وما صار، ومن صححه
CREATE TABLE fees.document_correction (
    id                uuid PRIMARY KEY,
    tenant_id         uuid NOT NULL,
    invoice_id        uuid,
    credit_note_id    uuid,
    rejected_icv      bigint NOT NULL,
    icv               bigint NOT NULL,
    previous_snapshot jsonb NOT NULL,
    snapshot          jsonb NOT NULL,
    corrected_by      uuid NOT NULL,
    corrected_at      timestamptz NOT NULL,
    CHECK (num_nonnulls(invoice_id, credit_note_id) = 1),
    UNIQUE (tenant_id, rejected_icv),
    FOREIGN KEY (tenant_id, invoice_id) REFERENCES fees.invoice(tenant_id, id),
    FOREIGN KEY (tenant_id, credit_note_id) REFERENCES fees.credit_note(tenant_id, id)
);
CREATE INDEX document_correction_invoice ON fees.document_correction (tenant_id, invoice_id) WHERE invoice_id IS NOT NULL;
CREATE INDEX document_correction_credit_note ON fees.document_correction (tenant_id, credit_note_id) WHERE credit_note_id IS NOT NULL;
CREATE TRIGGER document_correction_append_only BEFORE UPDATE OR DELETE ON fees.document_correction
    FOR EACH ROW EXECUTE FUNCTION fees.append_only();

-- الفاتورة الصادرة لا تتغير. الاستثناء الوحيد بياناتها الوصفية، ومعها تصحيح يحفظ ما كان، فيطابق المطبوع ما قُبل عند الهيئة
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
        RAISE EXCEPTION 'issued invoice % is immutable; issue a credit note', OLD.number;
    END IF;
    RETURN NEW;
END $$;

-- ---------------------------------------------------------------------
-- 4) المطابقة مع كشف البوابة، يومًا بيوم
-- ---------------------------------------------------------------------
ALTER TABLE fees.reconciliation_difference ADD COLUMN guardian_profile_id uuid;   -- لمن الفرق، إن عرفناه

CREATE TABLE fees.gateway_day (
    tenant_id       uuid NOT NULL,
    local_day       date NOT NULL,
    their_payments  integer NOT NULL,
    their_amount    numeric(14,2) NOT NULL,
    our_payments    integer NOT NULL,
    our_amount      numeric(14,2) NOT NULL,
    sadad_payments  integer NOT NULL,
    their_refunds   integer NOT NULL,
    their_refunded  numeric(14,2) NOT NULL,
    our_refunds     integer NOT NULL,
    our_refunded    numeric(14,2) NOT NULL,
    checked_at      timestamptz NOT NULL,
    PRIMARY KEY (tenant_id, local_day)
);

-- ---------------------------------------------------------------------
-- 5) أمان الصفوف والصلاحيات
-- ---------------------------------------------------------------------
DO $$
DECLARE t text;
BEGIN
    FOREACH t IN ARRAY ARRAY['fees.refund', 'fees.document_correction', 'fees.gateway_day'] LOOP
        EXECUTE format('ALTER TABLE %s ENABLE ROW LEVEL SECURITY', t);
        EXECUTE format('CREATE POLICY tenant_isolation ON %s USING (tenant_id = platform.current_tenant())', t);
        EXECUTE format('GRANT SELECT, INSERT, UPDATE, DELETE ON %s TO edu_app', t);
    END LOOP;
    FOREACH t IN ARRAY ARRAY['fees.hook_tenant(uuid)', 'fees.waiting_refunds(timestamptz)'] LOOP
        EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC', t);
        EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO edu_app', t);
    END LOOP;
END $$;
