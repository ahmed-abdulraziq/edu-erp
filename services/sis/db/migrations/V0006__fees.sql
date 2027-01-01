-- sis-data-model.sql baseline, part 6: fees
-- ---------------------------------------------------------------------
-- 4) الرسوم  (fees) — القواعد المعتمدة في المرحلة الأولى 4.3
-- ---------------------------------------------------------------------

-- إعدادات الرسوم للمدرسة
CREATE TABLE fees.settings (
    tenant_id            uuid PRIMARY KEY,
    currency             char(3) NOT NULL,
    vat_registration_no  text,                -- الرقم الضريبي للمدرسة إن كانت مسجلة
    discount_cap_percent numeric(5,2) NOT NULL DEFAULT 30 CHECK (discount_cap_percent BETWEEN 0 AND 100),  -- حد مجموع الخصومات المتراكمة
    invoice_lead_days    smallint NOT NULL DEFAULT 14 CHECK (invoice_lead_days BETWEEN 0 AND 60),     -- الإصدار قبل الاستحقاق
    default_withdrawal_policy text NOT NULL DEFAULT 'cancel_unissued'
                         CHECK (default_withdrawal_policy IN ('cancel_unissued', 'prorate_credit')),
    reminder_offsets_days integer[] NOT NULL DEFAULT '{-3,0,7}',  -- قبل الاستحقاق ويومه وبعده
    version              integer NOT NULL DEFAULT 1
);

CREATE TABLE fees.fee_item (                  -- دراسية، كتب، زي، أنشطة
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid NOT NULL,
    code             text NOT NULL,
    name             jsonb NOT NULL,
    discountable     boolean NOT NULL,
    tax_category     text NOT NULL CHECK (tax_category IN ('education', 'standard')),
    UNIQUE (tenant_id, code),
    UNIQUE (tenant_id, id)
);

-- هيكل الرسوم: لكل عام وصف، ببنود ومبالغ.
CREATE TABLE fees.fee_structure (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid NOT NULL,
    academic_year_id uuid NOT NULL,
    grade_id         uuid NOT NULL,
    status           text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'approved')),
    UNIQUE (tenant_id, academic_year_id, grade_id),
    UNIQUE (tenant_id, id),
    FOREIGN KEY (tenant_id, academic_year_id) REFERENCES academic.academic_year(tenant_id, id),
    FOREIGN KEY (tenant_id, grade_id) REFERENCES academic.grade(tenant_id, id)
);

CREATE TABLE fees.fee_structure_line (
    tenant_id        uuid NOT NULL,
    fee_structure_id uuid NOT NULL,
    fee_item_id      uuid NOT NULL,
    amount           numeric(14,2) NOT NULL CHECK (amount >= 0),
    PRIMARY KEY (tenant_id, fee_structure_id, fee_item_id),
    FOREIGN KEY (tenant_id, fee_structure_id) REFERENCES fees.fee_structure(tenant_id, id),
    FOREIGN KEY (tenant_id, fee_item_id) REFERENCES fees.fee_item(tenant_id, id)
);

-- خطط التقسيط: نسب تواريخ الاستحقاق، مجموعها 100% (يُتحقق عند الالتزام).
CREATE TABLE fees.installment_plan (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid NOT NULL,
    academic_year_id uuid NOT NULL,
    code             text NOT NULL,           -- single, termly, monthly
    name             jsonb NOT NULL,
    UNIQUE (tenant_id, academic_year_id, code),
    UNIQUE (tenant_id, id),
    FOREIGN KEY (tenant_id, academic_year_id) REFERENCES academic.academic_year(tenant_id, id)
);

CREATE TABLE fees.installment (
    tenant_id        uuid NOT NULL,
    plan_id          uuid NOT NULL,
    seq              smallint NOT NULL CHECK (seq >= 1),
    due_on           date NOT NULL,
    percent          numeric(5,2) NOT NULL CHECK (percent > 0 AND percent <= 100),
    PRIMARY KEY (tenant_id, plan_id, seq),
    UNIQUE (tenant_id, plan_id, due_on),
    FOREIGN KEY (tenant_id, plan_id) REFERENCES fees.installment_plan(tenant_id, id)
);

ALTER TABLE student.enrollment
    ADD FOREIGN KEY (tenant_id, installment_plan_id) REFERENCES fees.installment_plan(tenant_id, id);

-- أنواع الخصم. لا تتراكم افتراضيًا: يُطبَّق الأكبر؛ المتراكمة تُجمع حتى سقف المدرسة.
CREATE TABLE fees.discount_type (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid NOT NULL,
    code             text NOT NULL,
    kind             text NOT NULL CHECK (kind IN ('sibling', 'staff', 'merit', 'scholarship', 'other')),
    calc             text NOT NULL CHECK (calc IN ('percent', 'amount')),
    value            numeric(14,2) NOT NULL CHECK (value > 0),
    stackable        boolean NOT NULL DEFAULT false,
    min_sibling_rank smallint,                -- للإخوة فقط: يسري من هذا الترتيب (2 = الثاني فما بعده)
    max_sibling_rank smallint,
    applies_to_item_ids uuid[],               -- NULL = كل البنود القابلة للخصم
    name             jsonb NOT NULL,
    UNIQUE (tenant_id, code),
    UNIQUE (tenant_id, id),
    CHECK (calc <> 'percent' OR value <= 100),
    CHECK ((kind = 'sibling') = (min_sibling_rank IS NOT NULL)),
    CHECK (min_sibling_rank IS NULL OR min_sibling_rank >= 2),
    CHECK (max_sibling_rank IS NULL OR max_sibling_rank >= min_sibling_rank)
);

-- خصم ممنوح لطالب في عام (الإخوة يُحسب آليًا ولا يُمنح هنا).
CREATE TABLE fees.student_discount (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid NOT NULL,
    enrollment_id    uuid NOT NULL,
    discount_type_id uuid NOT NULL,
    approved_by      uuid NOT NULL,
    approved_at      timestamptz NOT NULL DEFAULT now(),
    revoked_at       timestamptz,
    FOREIGN KEY (tenant_id, enrollment_id) REFERENCES student.enrollment(tenant_id, id),
    FOREIGN KEY (tenant_id, discount_type_id) REFERENCES fees.discount_type(tenant_id, id)
);
CREATE UNIQUE INDEX student_discount_uq ON fees.student_discount (tenant_id, enrollment_id, discount_type_id)
    WHERE revoked_at IS NULL;

-- ترقيم متتالٍ بلا فجوات لكل سلسلة وعام ومستأجر (فواتير، إشعارات دائنة، إيصالات).
CREATE TABLE platform.document_series (
    tenant_id        uuid NOT NULL,
    code             text NOT NULL CHECK (code IN ('FEE', 'CN', 'RC')),
    year             integer NOT NULL,
    next_number      bigint NOT NULL DEFAULT 1 CHECK (next_number > 0),
    PRIMARY KEY (tenant_id, code, year)
);

CREATE FUNCTION platform.next_document_number(p_tenant uuid, p_code text, p_year integer)
RETURNS text LANGUAGE plpgsql AS $$
DECLARE n bigint;
BEGIN
    INSERT INTO platform.document_series (tenant_id, code, year) VALUES (p_tenant, p_code, p_year)
        ON CONFLICT DO NOTHING;
    UPDATE platform.document_series SET next_number = next_number + 1
        WHERE tenant_id = p_tenant AND code = p_code AND year = p_year
        RETURNING next_number - 1 INTO n;          -- يقفل الصف حتى نهاية المعاملة: لا فجوات ولا تكرار
    RETURN p_code || '-' || p_year || '-' || lpad(n::text, 6, '0');
END $$;

-- فاتورة الرسوم: لولي أمر مسؤول ماليًا، لقسط واحد، بسطر لكل طالب وبند.
-- المسودة تُراجع ثم تُصدر؛ الصادرة لا تُعدَّل أبدًا (التصحيح بإشعار دائن).
CREATE TABLE fees.invoice (
    id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id           uuid NOT NULL,
    number              text,                 -- يُحجز عند الإصدار
    status              text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'issued')),
    guardian_profile_id uuid NOT NULL,
    academic_year_id    uuid NOT NULL,
    installment_seq     smallint NOT NULL CHECK (installment_seq >= 0),   -- 0 = فاتورة افتتاحية مستوردة
    is_opening_balance  boolean NOT NULL DEFAULT false,
    issued_at           timestamptz,
    due_on              date NOT NULL,
    currency            char(3) NOT NULL,
    subtotal            numeric(14,2) NOT NULL DEFAULT 0,
    discount_total      numeric(14,2) NOT NULL DEFAULT 0,
    tax_total           numeric(14,2) NOT NULL DEFAULT 0,
    total               numeric(14,2) GENERATED ALWAYS AS (subtotal - discount_total + tax_total) STORED,
    version             integer NOT NULL DEFAULT 1,
    UNIQUE (tenant_id, number),
    UNIQUE (tenant_id, id),
    FOREIGN KEY (tenant_id, academic_year_id) REFERENCES academic.academic_year(tenant_id, id),
    CHECK ((status = 'draft') = (number IS NULL)),
    CHECK ((status = 'draft') = (issued_at IS NULL)),
    CHECK ((installment_seq = 0) = is_opening_balance),
    CHECK (subtotal >= 0 AND discount_total >= 0 AND tax_total >= 0 AND discount_total <= subtotal)
);
-- فاتورة واحدة لكل ولي أمر لكل قسط في العام (عدا الافتتاحية)
CREATE UNIQUE INDEX invoice_one_per_installment ON fees.invoice (tenant_id, guardian_profile_id, academic_year_id, installment_seq)
    WHERE NOT is_opening_balance;

CREATE TABLE fees.invoice_line (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid NOT NULL,
    invoice_id       uuid NOT NULL,
    student_id       uuid NOT NULL,
    fee_item_id      uuid NOT NULL,
    amount           numeric(14,2) NOT NULL CHECK (amount >= 0),
    discount         numeric(14,2) NOT NULL DEFAULT 0 CHECK (discount >= 0),
    discount_type_ids uuid[],                 -- الخصومات التي طُبّقت، للتفسير لولي الأمر
    tax_code         text NOT NULL,           -- مثل VAT_STANDARD أو VAT_EDU_CITIZEN
    tax_rate         numeric(5,2) NOT NULL CHECK (tax_rate >= 0),
    tax_amount       numeric(14,2) NOT NULL CHECK (tax_amount >= 0),
    UNIQUE (tenant_id, invoice_id, student_id, fee_item_id),
    FOREIGN KEY (tenant_id, invoice_id) REFERENCES fees.invoice(tenant_id, id),
    FOREIGN KEY (tenant_id, student_id) REFERENCES student.student(tenant_id, id),
    FOREIGN KEY (tenant_id, fee_item_id) REFERENCES fees.fee_item(tenant_id, id),
    CHECK (discount <= amount),
    -- الضريبة على الصافي بعد الخصم، مقرّبة لأقرب هللة لكل سطر
    CHECK (tax_amount = round((amount - discount) * tax_rate / 100, 2))
);

-- الإشعار الدائن: التصحيح الوحيد لفاتورة صادرة.
CREATE TABLE fees.credit_note (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid NOT NULL,
    number           text NOT NULL,
    invoice_id       uuid NOT NULL,
    issued_at        timestamptz NOT NULL DEFAULT now(),
    subtotal         numeric(14,2) NOT NULL CHECK (subtotal > 0),
    tax_total        numeric(14,2) NOT NULL DEFAULT 0 CHECK (tax_total >= 0),
    total            numeric(14,2) GENERATED ALWAYS AS (subtotal + tax_total) STORED,
    reason_code      text NOT NULL CHECK (reason_code IN ('withdrawal_prorate', 'correction', 'discount_granted', 'other')),
    issued_by        uuid NOT NULL,
    UNIQUE (tenant_id, number),
    UNIQUE (tenant_id, id),
    FOREIGN KEY (tenant_id, invoice_id) REFERENCES fees.invoice(tenant_id, id)
);

-- خزينة التحصيل النقدي: جلسة لكل محصّل، وإقفال يومي يطابق المعدود بالإيصالات.
CREATE TABLE fees.cash_session (
    id                 uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id          uuid NOT NULL,
    cashier_profile_id uuid NOT NULL,
    opened_at          timestamptz NOT NULL DEFAULT now(),
    opening_float      numeric(14,2) NOT NULL DEFAULT 0 CHECK (opening_float >= 0),
    closed_at          timestamptz,
    counted_amount     numeric(14,2),
    UNIQUE (tenant_id, id),
    CHECK ((closed_at IS NULL) = (counted_amount IS NULL))
);
CREATE UNIQUE INDEX cash_session_one_open ON fees.cash_session (tenant_id, cashier_profile_id) WHERE closed_at IS NULL;

-- الدفعة وإيصالها. يُنتج FeePaymentReceived.
CREATE TABLE fees.payment (
    id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id           uuid NOT NULL,
    receipt_number      text,                 -- يصدر لحظة نجاح الدفعة
    guardian_profile_id uuid NOT NULL,
    amount              numeric(14,2) NOT NULL CHECK (amount > 0),
    currency            char(3) NOT NULL,
    method              text NOT NULL CHECK (method IN ('cash', 'card', 'mada', 'apple_pay', 'sadad', 'bank_transfer')),
    status              text NOT NULL CHECK (status IN ('pending', 'succeeded', 'failed')),
    received_at         timestamptz,
    cash_session_id     uuid,
    gateway             text,
    gateway_ref         text,
    recorded_by         uuid,                 -- الموظف للنقدي والتحويل
    UNIQUE (tenant_id, receipt_number),
    UNIQUE (tenant_id, id),
    UNIQUE (gateway, gateway_ref),            -- إشعار البوابة المكرر لا يُسجَّل مرتين
    FOREIGN KEY (tenant_id, cash_session_id) REFERENCES fees.cash_session(tenant_id, id),
    CHECK ((method = 'cash') = (cash_session_id IS NOT NULL)),
    CHECK (method IN ('cash', 'bank_transfer') OR (gateway IS NOT NULL AND gateway_ref IS NOT NULL)),
    CHECK ((status = 'succeeded') = (receipt_number IS NOT NULL)),
    CHECK ((status = 'succeeded') = (received_at IS NOT NULL))
);

-- توزيع الدفعة على الفواتير. صفوف إلحاق فقط: إلغاء توزيع = صف سالب يشير للأصل.
CREATE TABLE fees.allocation (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid NOT NULL,
    payment_id       uuid NOT NULL,
    invoice_id       uuid NOT NULL,
    amount           numeric(14,2) NOT NULL CHECK (amount <> 0),
    reverses_id      uuid REFERENCES fees.allocation(id),
    reason           text NOT NULL CHECK (reason IN ('auto_oldest_first', 'cashier_choice', 'credit_balance_applied', 'reversal')),
    created_at       timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (tenant_id, payment_id) REFERENCES fees.payment(tenant_id, id),
    FOREIGN KEY (tenant_id, invoice_id) REFERENCES fees.invoice(tenant_id, id),
    CHECK ((amount < 0) = (reverses_id IS NOT NULL)),
    CHECK ((reason = 'reversal') = (reverses_id IS NOT NULL))
);

-- أرصدة: المستحق على كل فاتورة، والرصيد الدائن غير الموزّع لكل ولي أمر.
CREATE VIEW fees.v_invoice_balance AS
SELECT i.tenant_id, i.id AS invoice_id, i.guardian_profile_id, i.due_on, i.total,
       COALESCE((SELECT sum(c.total) FROM fees.credit_note c WHERE c.tenant_id = i.tenant_id AND c.invoice_id = i.id), 0) AS credited,
       COALESCE((SELECT sum(a.amount) FROM fees.allocation a WHERE a.tenant_id = i.tenant_id AND a.invoice_id = i.id), 0) AS paid,
       i.total
         - COALESCE((SELECT sum(c.total) FROM fees.credit_note c WHERE c.tenant_id = i.tenant_id AND c.invoice_id = i.id), 0)
         - COALESCE((SELECT sum(a.amount) FROM fees.allocation a WHERE a.tenant_id = i.tenant_id AND a.invoice_id = i.id), 0) AS outstanding
FROM fees.invoice i WHERE i.status = 'issued';

CREATE VIEW fees.v_guardian_credit AS
SELECT p.tenant_id, p.guardian_profile_id,
       sum(p.amount - COALESCE((SELECT sum(a.amount) FROM fees.allocation a WHERE a.tenant_id = p.tenant_id AND a.payment_id = p.id), 0)) AS unallocated
FROM fees.payment p WHERE p.status = 'succeeded'
GROUP BY p.tenant_id, p.guardian_profile_id;

-- ---------------------------------------------------------------------
-- 4.1) قواعد الرسوم المطبقة في قاعدة البيانات
-- ---------------------------------------------------------------------

-- وضع الحذف النهائي: مهمة حذف مستأجر بعد نهاية الاحتفاظ تضبط app.purge_tenant على معرّفه،
-- فتسمح ضوابط عدم التعديل بالحذف لهذا المستأجر وحده، داخل معاملة المهمة وحدها.
CREATE FUNCTION platform.purging(p_tenant uuid) RETURNS boolean LANGUAGE sql STABLE AS $$
    SELECT current_setting('app.purge_tenant', true) = p_tenant::text
$$;

-- (أ) الفاتورة الصادرة وسطورها لا تُعدَّل ولا تُحذف.
CREATE FUNCTION fees.forbid_issued_invoice_change() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        IF platform.purging(OLD.tenant_id) THEN RETURN OLD; END IF;
        IF OLD.status = 'issued' THEN RAISE EXCEPTION 'issued invoice % cannot be deleted', OLD.number; END IF;
        RETURN OLD;
    END IF;
    IF OLD.status = 'issued' THEN
        RAISE EXCEPTION 'issued invoice % is immutable; issue a credit note', OLD.number;
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER invoice_immutable BEFORE UPDATE OR DELETE ON fees.invoice
    FOR EACH ROW EXECUTE FUNCTION fees.forbid_issued_invoice_change();

CREATE FUNCTION fees.forbid_issued_line_change() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE st text;
BEGIN
    SELECT status INTO st FROM fees.invoice
        WHERE tenant_id = COALESCE(NEW.tenant_id, OLD.tenant_id) AND id = COALESCE(NEW.invoice_id, OLD.invoice_id);
    IF st = 'issued' AND NOT (TG_OP = 'DELETE' AND platform.purging(OLD.tenant_id)) THEN
        RAISE EXCEPTION 'lines of an issued invoice are immutable';
    END IF;
    RETURN COALESCE(NEW, OLD);
END $$;
CREATE TRIGGER invoice_line_immutable BEFORE INSERT OR UPDATE OR DELETE ON fees.invoice_line
    FOR EACH ROW EXECUTE FUNCTION fees.forbid_issued_line_change();

-- (ب) إجماليات الفاتورة = مجموع سطورها، ويُتحقق عند الالتزام (بعد كتابة الرأس والسطور معًا).
CREATE FUNCTION fees.check_invoice_totals() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE inv fees.invoice; v_tenant uuid; v_id uuid; s numeric; d numeric; t numeric; n int;
BEGIN
    IF TG_TABLE_NAME = 'invoice' THEN
        v_tenant := NEW.tenant_id; v_id := NEW.id;
    ELSIF TG_OP = 'DELETE' THEN
        v_tenant := OLD.tenant_id; v_id := OLD.invoice_id;
    ELSE
        v_tenant := NEW.tenant_id; v_id := NEW.invoice_id;
    END IF;
    IF platform.purging(v_tenant) THEN RETURN NULL; END IF;
    SELECT * INTO inv FROM fees.invoice WHERE tenant_id = v_tenant AND id = v_id;
    IF NOT FOUND THEN RETURN NULL; END IF;
    SELECT COALESCE(sum(amount), 0), COALESCE(sum(discount), 0), COALESCE(sum(tax_amount), 0), count(*)
        INTO s, d, t, n FROM fees.invoice_line WHERE tenant_id = inv.tenant_id AND invoice_id = inv.id;
    IF (inv.subtotal, inv.discount_total, inv.tax_total) IS DISTINCT FROM (s, d, t) THEN
        RAISE EXCEPTION 'invoice % totals (%, %, %) do not match its lines (%, %, %)',
            inv.id, inv.subtotal, inv.discount_total, inv.tax_total, s, d, t;
    END IF;
    IF inv.status = 'issued' AND n = 0 THEN RAISE EXCEPTION 'issued invoice % has no lines', inv.number; END IF;
    RETURN NULL;
END $$;
CREATE CONSTRAINT TRIGGER invoice_totals_hdr AFTER INSERT OR UPDATE ON fees.invoice
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION fees.check_invoice_totals();
CREATE CONSTRAINT TRIGGER invoice_totals_lines AFTER INSERT OR UPDATE OR DELETE ON fees.invoice_line
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION fees.check_invoice_totals();

-- (ج) الأرصدة: لا تُوزَّع دفعة بأكثر من قيمتها، ولا تُدفع فاتورة بأكثر من صافيها بعد الإشعارات
--     الدائنة، ولا تتجاوز الإشعارات الدائنة الفاتورة. يُتحقق عند الالتزام.
CREATE FUNCTION fees.check_balances() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE b record; p record;
BEGIN
    IF platform.purging(COALESCE(NEW.tenant_id, OLD.tenant_id)) THEN RETURN NULL; END IF;
    FOR b IN
        SELECT i.id, i.number, i.status, i.total,
               COALESCE((SELECT sum(c.total) FROM fees.credit_note c WHERE c.tenant_id = i.tenant_id AND c.invoice_id = i.id), 0) AS credited,
               COALESCE((SELECT sum(a.amount) FROM fees.allocation a WHERE a.tenant_id = i.tenant_id AND a.invoice_id = i.id), 0) AS paid
        FROM fees.invoice i
        WHERE i.tenant_id = COALESCE(NEW.tenant_id, OLD.tenant_id) AND i.id = COALESCE(NEW.invoice_id, OLD.invoice_id)
    LOOP
        IF b.status <> 'issued' THEN RAISE EXCEPTION 'invoice % is not issued', b.id; END IF;
        IF b.credited > b.total THEN RAISE EXCEPTION 'credit notes exceed invoice %', b.number; END IF;
        IF b.paid < 0 OR b.paid > b.total - b.credited THEN
            RAISE EXCEPTION 'invoice % over-allocated: paid % of net %', b.number, b.paid, b.total - b.credited;
        END IF;
    END LOOP;
    IF TG_TABLE_NAME = 'allocation' THEN
        SELECT pm.amount, pm.status, COALESCE(sum(a.amount), 0) AS used INTO p
            FROM fees.payment pm LEFT JOIN fees.allocation a ON a.tenant_id = pm.tenant_id AND a.payment_id = pm.id
            WHERE pm.tenant_id = COALESCE(NEW.tenant_id, OLD.tenant_id) AND pm.id = COALESCE(NEW.payment_id, OLD.payment_id)
            GROUP BY pm.amount, pm.status;
        IF p.status <> 'succeeded' THEN RAISE EXCEPTION 'only succeeded payments can be allocated'; END IF;
        IF p.used < 0 OR p.used > p.amount THEN RAISE EXCEPTION 'payment over-allocated: % of %', p.used, p.amount; END IF;
    END IF;
    RETURN NULL;
END $$;
CREATE CONSTRAINT TRIGGER allocation_balances AFTER INSERT OR UPDATE OR DELETE ON fees.allocation
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION fees.check_balances();
CREATE CONSTRAINT TRIGGER credit_note_balances AFTER INSERT OR UPDATE OR DELETE ON fees.credit_note
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION fees.check_balances();

-- صفوف التوزيع والإشعارات الدائنة والدفعات الناجحة لا تُعدَّل ولا تُحذف.
CREATE FUNCTION fees.append_only() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP = 'DELETE' AND platform.purging(OLD.tenant_id) THEN RETURN OLD; END IF;
    RAISE EXCEPTION '% is append-only', TG_TABLE_NAME;
END $$;
CREATE TRIGGER allocation_append_only BEFORE UPDATE OR DELETE ON fees.allocation
    FOR EACH ROW EXECUTE FUNCTION fees.append_only();
CREATE TRIGGER credit_note_append_only BEFORE UPDATE OR DELETE ON fees.credit_note
    FOR EACH ROW EXECUTE FUNCTION fees.append_only();
CREATE FUNCTION fees.forbid_succeeded_payment_change() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF OLD.status = 'succeeded' AND NOT (TG_OP = 'DELETE' AND platform.purging(OLD.tenant_id)) THEN
        RAISE EXCEPTION 'succeeded payment % is immutable', OLD.receipt_number;
    END IF;
    RETURN COALESCE(NEW, OLD);
END $$;
CREATE TRIGGER payment_immutable BEFORE UPDATE OR DELETE ON fees.payment
    FOR EACH ROW EXECUTE FUNCTION fees.forbid_succeeded_payment_change();

-- (د) نسب أقساط الخطة مجموعها 100%.
CREATE FUNCTION fees.check_installments() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE s numeric;
BEGIN
    SELECT COALESCE(sum(percent), 0) INTO s FROM fees.installment
        WHERE tenant_id = COALESCE(NEW.tenant_id, OLD.tenant_id) AND plan_id = COALESCE(NEW.plan_id, OLD.plan_id);
    IF s <> 100 AND EXISTS (SELECT 1 FROM fees.installment_plan
                            WHERE tenant_id = COALESCE(NEW.tenant_id, OLD.tenant_id) AND id = COALESCE(NEW.plan_id, OLD.plan_id)) THEN
        RAISE EXCEPTION 'installment percents sum to %, not 100', s;
    END IF;
    RETURN NULL;
END $$;
CREATE CONSTRAINT TRIGGER installments_sum AFTER INSERT OR UPDATE OR DELETE ON fees.installment
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION fees.check_installments();
