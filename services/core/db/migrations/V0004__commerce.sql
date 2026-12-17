-- core-data-model.sql baseline, part 4: commerce
-- ---------------------------------------------------------------------
-- 3) حسابات العملاء والاشتراكات والصلاحيات  (commerce)
-- ---------------------------------------------------------------------

-- حساب العميل: الجهة التي تشتري. مفهوم تجاري منفصل عن الهيكل التنظيمي.
CREATE TYPE commerce.account_status AS ENUM ('active', 'on_hold', 'closed');

CREATE TABLE commerce.customer_account (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    organization_id  uuid NOT NULL REFERENCES org.organization(id),
    billing_name     text NOT NULL,
    tax_registration text,                    -- صيغته حسب السوق (السؤال المفتوح 1)
    billing_address  jsonb NOT NULL,
    currency         char(3) NOT NULL,        -- ISO 4217
    status           commerce.account_status NOT NULL DEFAULT 'active',
    version          integer NOT NULL DEFAULT 1,
    created_at       timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX customer_account_org_idx ON commerce.customer_account (organization_id);

-- جهات الفوترة: الوحيدون الذين يُبلَّغون بحالات الفوترة (القسم 10.1).
CREATE TABLE commerce.billing_contact (
    customer_account_id uuid NOT NULL REFERENCES commerce.customer_account(id),
    person_id           uuid NOT NULL REFERENCES identity.person(id),
    is_owner            boolean NOT NULL DEFAULT false,  -- مالك الحساب: يصدّر في حالة التعليق
    PRIMARY KEY (customer_account_id, person_id)
);

-- الكتالوج
CREATE TYPE commerce.feature_kind   AS ENUM ('flag', 'limit');
CREATE TYPE commerce.usage_metric   AS ENUM
    ('enrolled_students', 'active_employees', 'active_vehicles',
     'transported_students', 'schools', 'legal_entities', 'users', 'storage_gb',
     'gps_retention_days', 'sms_messages');   -- sms_messages تعدّها النواة من notify.message
CREATE TYPE commerce.overage_policy AS ENUM ('warn_only', 'bill', 'block');

CREATE TABLE commerce.feature (
    code             text PRIMARY KEY,        -- مثل sis.fees، transport.live_tracking
    product          identity.product_code NOT NULL,
    kind             commerce.feature_kind NOT NULL,
    metric           commerce.usage_metric,   -- للحدود فقط
    name             jsonb NOT NULL,
    CHECK ((kind = 'limit') = (metric IS NOT NULL))
);

CREATE TABLE commerce.plan (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    product          identity.product_code NOT NULL,
    code             text NOT NULL,
    plan_version     integer NOT NULL,        -- الخطة لا تُعدَّل بعد نشرها؛ تُنشأ نسخة جديدة
    name             jsonb NOT NULL,
    billing_period   text NOT NULL CHECK (billing_period IN ('monthly', 'yearly', 'academic_year')),
    pricing_metric   commerce.usage_metric NOT NULL,   -- أساس التسعير (القسم 2.5)
    -- مدد المراحل بالأيام (معتمدة في نموذج التسعير، القسم 7)؛ تُنسخ إلى الاشتراك عند إنشائه
    lifecycle_policy jsonb NOT NULL DEFAULT
        '{"trial_days":30,"grace_days":30,"read_only_days":60,"suspended_days":60,"retention_days":180}',
    -- متى وكيف يُعدّ المقياس للفوترة (نموذج التسعير، القسم 4):
    -- يُفوتر الالتزام مقدمًا، ثم يُعدّ بعد count_after_days من بداية الفترة وتُفوتر الزيادة كاملة؛
    -- الإضافات بعد يوم العد لا تُفوتر، والنقص عن الالتزام لا يُرد.
    count_policy     jsonb NOT NULL DEFAULT
        '{"basis":"committed","count_after_days":45,"after_count_additions":"free","under_commitment":"no_refund"}',
    status           text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'published', 'retired')),
    UNIQUE (product, code, plan_version)
);

CREATE TABLE commerce.plan_feature (
    plan_id          uuid NOT NULL REFERENCES commerce.plan(id),
    feature_code     text NOT NULL REFERENCES commerce.feature(code),
    limit_value      numeric,                 -- للحدود فقط: الجزء الثابت؛ NULL مع limit_per_unit NULL = غير محدود
    limit_per_unit   numeric CHECK (limit_per_unit > 0),  -- يُضاف لكل وحدة من committed_quantity في الاشتراك
    overage          commerce.overage_policy,
    PRIMARY KEY (plan_id, feature_code)
);

-- الحزمة: تسهيل تجاري فقط. كل خطة فيها تصبح اشتراكًا مستقلًا (القسم 2.3).
CREATE TABLE commerce.bundle (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    code             text NOT NULL UNIQUE,
    name             jsonb NOT NULL
);

CREATE TABLE commerce.bundle_plan (
    bundle_id        uuid NOT NULL REFERENCES commerce.bundle(id),
    plan_id          uuid NOT NULL REFERENCES commerce.plan(id),
    PRIMARY KEY (bundle_id, plan_id)
);

-- العقد: الوثيقة الموقّعة. قد يغطي عدة اشتراكات.
CREATE TABLE commerce.contract (
    id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    customer_account_id uuid NOT NULL REFERENCES commerce.customer_account(id),
    reference           text NOT NULL UNIQUE,
    bundle_id           uuid REFERENCES commerce.bundle(id),
    starts_on           date NOT NULL,
    ends_on             date,
    document_ref        text,
    created_at          timestamptz NOT NULL DEFAULT now()
);

-- الاشتراك: منتج واحد، خطة واحدة، حالة واحدة (القسم 2.4 والقسم 10).
CREATE TYPE commerce.lifecycle_state AS ENUM
    ('trial', 'active', 'grace', 'read_only', 'suspended', 'terminated', 'cancelled');

CREATE TABLE commerce.subscription (
    id                   uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    customer_account_id  uuid NOT NULL REFERENCES commerce.customer_account(id),
    contract_id          uuid REFERENCES commerce.contract(id),
    product              identity.product_code NOT NULL CHECK (product <> 'core'),
    plan_id              uuid NOT NULL REFERENCES commerce.plan(id),
    state                commerce.lifecycle_state NOT NULL,
    state_since          timestamptz NOT NULL DEFAULT now(),
    lifecycle_policy     jsonb NOT NULL,      -- نسخة من سياسة الخطة وقت الإنشاء أو التفاوض
    current_period_start date NOT NULL,
    current_period_end   date NOT NULL,
    renews_on            date,
    committed_quantity   numeric CHECK (committed_quantity > 0),  -- الكمية المتعاقد عليها وتُفوتر مقدمًا
    cancel_at_period_end boolean NOT NULL DEFAULT false,
    version              integer NOT NULL DEFAULT 1,
    created_at           timestamptz NOT NULL DEFAULT now(),
    CHECK (current_period_end > current_period_start)
);

CREATE TABLE commerce.subscription_state_history (
    id               bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    subscription_id  uuid NOT NULL REFERENCES commerce.subscription(id),
    from_state       commerce.lifecycle_state,
    to_state         commerce.lifecycle_state NOT NULL,
    reason           text NOT NULL,           -- payment_received, grace_expired, ...
    occurred_at      timestamptz NOT NULL DEFAULT now(),
    actor_person_id  uuid REFERENCES identity.person(id)
);

-- التغطية: أي مستأجرين يغطيهم الاشتراك. عقد المجموعة يغطي عدة مدارس.
-- precedence: 'own' لاشتراك المدرسة نفسها، 'group' لاشتراك المجموعة.
-- اشتراك المدرسة الخاص يتقدم على اشتراك المجموعة (القسم 2.2).
CREATE TYPE commerce.coverage_source AS ENUM ('own', 'group');

CREATE TABLE commerce.subscription_coverage (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    subscription_id  uuid NOT NULL REFERENCES commerce.subscription(id),
    tenant_id        uuid NOT NULL REFERENCES org.tenant(id),
    product          identity.product_code NOT NULL,   -- منسوخ من الاشتراك لقيد الاستبعاد
    source           commerce.coverage_source NOT NULL,
    valid_from       date NOT NULL,
    valid_to         date,
    CHECK (valid_to IS NULL OR valid_to > valid_from),
    -- لا يغطي اشتراكان من المصدر نفسه المستأجر نفسه للمنتج نفسه في الوقت نفسه
    EXCLUDE USING gist (
        tenant_id WITH =,
        product   WITH =,
        source    WITH =,
        daterange(valid_from, valid_to, '[)') WITH &&
    )
);

-- الصلاحية: النتيجة المحسوبة لكل مستأجر × ميزة. هذا ما تنسخه المنتجات محليًا
-- وتحدّثه من حدث EntitlementChanged (القسم 5.2). لا يكتب فيه إلا محرك الصلاحيات.
CREATE TABLE commerce.entitlement (
    tenant_id        uuid NOT NULL REFERENCES org.tenant(id),
    feature_code     text NOT NULL REFERENCES commerce.feature(code),
    product          identity.product_code NOT NULL,
    subscription_id  uuid NOT NULL REFERENCES commerce.subscription(id),
    lifecycle_state  commerce.lifecycle_state NOT NULL,
    enabled          boolean NOT NULL,
    limit_value      numeric,
    overage          commerce.overage_policy,
    computed_at      timestamptz NOT NULL DEFAULT now(),
    version          integer NOT NULL DEFAULT 1,
    PRIMARY KEY (tenant_id, feature_code)
);

-- الاستخدام: تبلّغ به المنتجات دوريًا (عدد الطلاب المسجلين، الموظفين، المركبات).
CREATE TABLE commerce.usage_snapshot (
    tenant_id        uuid NOT NULL REFERENCES org.tenant(id),
    metric           commerce.usage_metric NOT NULL,
    measured_on      date NOT NULL,
    value            numeric NOT NULL CHECK (value >= 0),
    reported_by      identity.product_code NOT NULL,
    received_at      timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (tenant_id, metric, measured_on)
);

-- فوترة SaaS: ما يدفعه العميل لنا. تُبنى داخل النواة (قرار معتمد)، وبوابات الدفع
-- للتحصيل فقط. لا علاقة لها بدفاتر العميل في ERP (القسم 9.5).

-- سعر الخطة لكل عملة: طريقة الشرائح والحد الأدنى السنوي. السعر جزء من إصدار الخطة: تغييره = إصدار جديد.
--   graduated: كل شريحة تُحسب بسعرها (أول 500 بسعر، وما بعدها بسعر أقل)
--   volume:    الكمية كلها بسعر الشريحة التي تقع فيها
CREATE TABLE commerce.plan_price (
    plan_id          uuid NOT NULL REFERENCES commerce.plan(id),
    currency         char(3) NOT NULL,
    tier_mode        text NOT NULL DEFAULT 'graduated' CHECK (tier_mode IN ('graduated', 'volume')),
    minimum_charge   numeric(14,2) NOT NULL DEFAULT 0 CHECK (minimum_charge >= 0),  -- لكل فترة فوترة
    PRIMARY KEY (plan_id, currency)
);

-- شرائح السعر. تبدأ من الصفر، متصلة بلا فجوات، وآخرها مفتوح (يُتحقق عند الالتزام).
CREATE TABLE commerce.plan_price_tier (
    plan_id          uuid NOT NULL,
    currency         char(3) NOT NULL,
    from_quantity    numeric NOT NULL CHECK (from_quantity >= 0),
    to_quantity      numeric,                 -- NULL = بلا حد أعلى
    unit_price       numeric(14,4) NOT NULL CHECK (unit_price >= 0),
    flat_fee         numeric(14,2) NOT NULL DEFAULT 0,
    PRIMARY KEY (plan_id, currency, from_quantity),
    FOREIGN KEY (plan_id, currency) REFERENCES commerce.plan_price(plan_id, currency),
    CHECK (to_quantity IS NULL OR to_quantity > from_quantity),
    EXCLUDE USING gist (
        plan_id  WITH =,
        currency WITH =,
        numrange(from_quantity, to_quantity, '[)') WITH &&
    )
);

CREATE FUNCTION commerce.check_price_tiers() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE r record; expected numeric := 0; n int := 0; last_open boolean := false;
        v_plan uuid := COALESCE(NEW.plan_id, OLD.plan_id); v_cur char(3) := COALESCE(NEW.currency, OLD.currency);
BEGIN
    FOR r IN SELECT from_quantity, to_quantity FROM commerce.plan_price_tier
             WHERE plan_id = v_plan AND currency = v_cur ORDER BY from_quantity LOOP
        n := n + 1;
        IF r.from_quantity <> expected THEN
            RAISE EXCEPTION 'price tiers of plan % (%) have a gap at %', v_plan, v_cur, expected;
        END IF;
        expected := r.to_quantity; last_open := r.to_quantity IS NULL;
    END LOOP;
    IF n > 0 AND NOT last_open THEN
        RAISE EXCEPTION 'last price tier of plan % (%) must be open-ended', v_plan, v_cur;
    END IF;
    RETURN NULL;
END $$;
CREATE CONSTRAINT TRIGGER price_tiers_contiguous AFTER INSERT OR UPDATE OR DELETE ON commerce.plan_price_tier
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION commerce.check_price_tiers();

-- سعر كمية لفترة فوترة كاملة، قبل الخصومات والضريبة.
CREATE FUNCTION commerce.price_for(p_plan uuid, p_currency char(3), p_qty numeric)
RETURNS numeric(14,2) LANGUAGE plpgsql STABLE AS $$
DECLARE pp commerce.plan_price; total numeric := 0; r record;
BEGIN
    SELECT * INTO pp FROM commerce.plan_price WHERE plan_id = p_plan AND currency = p_currency;
    IF NOT FOUND THEN RAISE EXCEPTION 'plan % has no price in %', p_plan, p_currency; END IF;
    FOR r IN SELECT * FROM commerce.plan_price_tier
             WHERE plan_id = p_plan AND currency = p_currency ORDER BY from_quantity LOOP
        IF pp.tier_mode = 'graduated' THEN
            IF p_qty > r.from_quantity THEN
                total := total + r.flat_fee
                       + (LEAST(p_qty, COALESCE(r.to_quantity, p_qty)) - r.from_quantity) * r.unit_price;
            END IF;
        ELSIF p_qty >= r.from_quantity AND (r.to_quantity IS NULL OR p_qty < r.to_quantity) THEN
            total := r.flat_fee + p_qty * r.unit_price;
        END IF;
    END LOOP;
    RETURN round(GREATEST(total, pp.minimum_charge), 2);
END $$;

-- خصم متفاوض عليه لاشتراك بعينه، بفترة.
CREATE TABLE commerce.subscription_discount (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    subscription_id  uuid NOT NULL REFERENCES commerce.subscription(id),
    percent_off      numeric(5,2) CHECK (percent_off > 0 AND percent_off <= 100),
    amount_off       numeric(14,2) CHECK (amount_off > 0),
    valid_from       date NOT NULL,
    valid_to         date,
    reason           text NOT NULL,
    CHECK ((percent_off IS NULL) <> (amount_off IS NULL)),
    EXCLUDE USING gist (
        subscription_id WITH =,
        daterange(valid_from, valid_to, '[)') WITH &&
    )
);

-- سلاسل الترقيم: أرقام متتالية بلا فجوات لكل سلسلة وسنة، كما تشترط الفوترة الإلكترونية.
-- يُحجز الرقم بـ UPDATE ... RETURNING داخل معاملة إصدار الفاتورة.
CREATE TABLE commerce.document_series (
    code             text NOT NULL,           -- INV للفواتير، CN للإشعارات الدائنة
    fiscal_year      integer NOT NULL,
    next_number      bigint NOT NULL DEFAULT 1 CHECK (next_number > 0),
    PRIMARY KEY (code, fiscal_year)
);

CREATE TYPE commerce.invoice_status AS ENUM ('draft', 'issued', 'paid', 'partially_paid', 'overdue', 'void');

CREATE TABLE commerce.saas_invoice (
    id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    customer_account_id uuid NOT NULL REFERENCES commerce.customer_account(id),
    number              text UNIQUE,          -- يُحجز عند الإصدار فقط؛ المسودة بلا رقم
    period_start        date NOT NULL,
    period_end          date NOT NULL,
    currency            char(3) NOT NULL,
    subtotal_amount     numeric(14,2) NOT NULL,
    tax_amount          numeric(14,2) NOT NULL DEFAULT 0,
    total_amount        numeric(14,2) GENERATED ALWAYS AS (subtotal_amount + tax_amount) STORED,
    amount_paid         numeric(14,2) NOT NULL DEFAULT 0,
    status              commerce.invoice_status NOT NULL DEFAULT 'draft',
    issued_at           timestamptz,
    due_on              date,
    e_invoice_ref       text,                 -- مرجع منظومة الفوترة الإلكترونية الحكومية
    e_invoice_status    text,
    CHECK (period_end > period_start),
    CHECK ((status = 'draft') = (number IS NULL)),
    CHECK (status = 'draft' OR (issued_at IS NOT NULL AND due_on IS NOT NULL)),
    CHECK (amount_paid >= 0)
);

CREATE TABLE commerce.saas_invoice_line (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    invoice_id       uuid NOT NULL REFERENCES commerce.saas_invoice(id),
    subscription_id  uuid NOT NULL REFERENCES commerce.subscription(id),
    tenant_id        uuid REFERENCES org.tenant(id),  -- لتفصيل فاتورة المجموعة لكل مدرسة
    kind             text NOT NULL CHECK (kind IN ('recurring', 'overage', 'proration', 'one_time', 'discount')),
    description      text NOT NULL,
    service_start    date NOT NULL,
    service_end      date NOT NULL,
    quantity         numeric NOT NULL,
    unit_price       numeric(14,4) NOT NULL,
    amount           numeric(14,2) NOT NULL,  -- سالب لسطر الخصم
    tax_code         text NOT NULL,           -- مثل VAT_STANDARD، حسب السوق
    tax_rate         numeric(5,2) NOT NULL CHECK (tax_rate >= 0),
    tax_amount       numeric(14,2) NOT NULL,
    usage_measured_on date,                   -- قراءة الاستخدام التي بُني عليها السطر
    CHECK (service_end > service_start)
);
-- لا يُفوتر الاشتراك مرتين عن الفترة نفسها للمستأجر نفسه (السطور المتكررة فقط).
CREATE UNIQUE INDEX invoice_line_no_double_billing
    ON commerce.saas_invoice_line (subscription_id, COALESCE(tenant_id, '00000000-0000-0000-0000-000000000000'::uuid), service_start)
    WHERE kind = 'recurring';

-- الإشعار الدائن: التصحيح الوحيد المسموح لفاتورة صادرة. الفاتورة الصادرة لا تُعدَّل.
CREATE TABLE commerce.credit_note (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    invoice_id       uuid NOT NULL REFERENCES commerce.saas_invoice(id),
    number           text NOT NULL UNIQUE,
    subtotal_amount  numeric(14,2) NOT NULL CHECK (subtotal_amount > 0),
    tax_amount       numeric(14,2) NOT NULL DEFAULT 0 CHECK (tax_amount >= 0),
    reason           text NOT NULL,
    issued_at        timestamptz NOT NULL DEFAULT now(),
    issued_by        uuid REFERENCES identity.person(id),
    e_invoice_ref    text
);

-- وسيلة الدفع: رمز من البوابة فقط. لا تُخزَّن بيانات البطاقة أبدًا.
CREATE TABLE commerce.payment_method (
    id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    customer_account_id uuid NOT NULL REFERENCES commerce.customer_account(id),
    gateway             text NOT NULL,
    kind                text NOT NULL CHECK (kind IN ('card', 'bank_transfer', 'wallet', 'direct_debit')),
    gateway_token       text,
    display_hint        text,                -- مثل «بطاقة تنتهي بـ 4242»
    is_default          boolean NOT NULL DEFAULT false,
    created_at          timestamptz NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX payment_method_default_uq
    ON commerce.payment_method (customer_account_id) WHERE is_default;

CREATE TABLE commerce.saas_payment (
    id                uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    invoice_id        uuid NOT NULL REFERENCES commerce.saas_invoice(id),
    payment_method_id uuid REFERENCES commerce.payment_method(id),
    amount            numeric(14,2) NOT NULL CHECK (amount > 0),
    status            text NOT NULL CHECK (status IN ('pending', 'succeeded', 'failed', 'refunded')),
    received_at       timestamptz,
    provider          text NOT NULL,
    provider_ref      text NOT NULL,
    failure_reason    text,
    UNIQUE (provider, provider_ref)           -- إشعار الدفع المكرر لا يُسجَّل مرتين
);

-- متابعة التحصيل: كل خطوة بعد تاريخ الاستحقاق. ترتبط بمراحل الاشتراك في القسم 10
-- (فترة السماح تبدأ مع أول فاتورة متأخرة).
CREATE TABLE commerce.collection_step (
    id               bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    invoice_id       uuid NOT NULL REFERENCES commerce.saas_invoice(id),
    step             text NOT NULL CHECK (step IN
                     ('reminder', 'retry_charge', 'grace_started', 'read_only', 'suspended', 'written_off')),
    occurred_at      timestamptz NOT NULL DEFAULT now(),
    outcome          text,
    notification_id  uuid                     -- notify.message
);
