-- =====================================================================
-- نموذج بيانات نواة المنصة (Platform Core) — الإصدار 0.4
-- Platform Core data model — PostgreSQL 16
--
-- مرجع: docs/architecture-v2-ar.md (الأقسام 2، 3، 5، 6، 7، 10، 11، 14)
-- الشرح: docs/core-data-model-ar.md
--
-- قواعد عامة:
--   * كل وحدة (module) داخل النواة لها schema خاصة بها، ولا تقرأ جداول غيرها
--     إلا عبر المفاتيح الأجنبية الموضحة هنا (داخل نفس قاعدة النواة فقط).
--   * المعرّفات UUID (يولّدها التطبيق بصيغة UUIDv7؛ القيمة الافتراضية هنا للتجربة).
--   * كل الأوقات timestamptz بتوقيت UTC.
--   * السجلات ذات الصلاحية الزمنية تستخدم valid_from / valid_to مع قيود استبعاد
--     تمنع التداخل.
--   * عمود version يُزاد مع كل تعديل، ويُرسل مع كل حدث (القسم 6.1).
-- =====================================================================

CREATE EXTENSION IF NOT EXISTS btree_gist;
CREATE EXTENSION IF NOT EXISTS citext;

CREATE SCHEMA identity;   -- الهوية والوصول
CREATE SCHEMA org;        -- المؤسسات والمستأجرون
CREATE SCHEMA commerce;   -- حسابات العملاء والاشتراكات والصلاحيات
CREATE SCHEMA sharing;    -- علاقات الخدمة ومشاركة البيانات
CREATE SCHEMA notify;     -- الإشعارات
CREATE SCHEMA audit;      -- التدقيق
CREATE SCHEMA platform;   -- Outbox / Inbox

-- ---------------------------------------------------------------------
-- 1) المؤسسات والمستأجرون  (org)
-- ---------------------------------------------------------------------

CREATE TYPE org.organization_kind AS ENUM ('education_group', 'school', 'transport_company');
CREATE TYPE org.record_status     AS ENUM ('active', 'inactive', 'archived');

-- المؤسسة: الكيان التجاري/التنظيمي. ليست كيانًا قانونيًا (الكيان القانوني ملك ERP).
CREATE TABLE org.organization (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    kind             org.organization_kind NOT NULL,
    name             jsonb NOT NULL,                 -- {"ar": "...", "en": "..."}
    short_code       text  NOT NULL UNIQUE,          -- معرّف مقروء يظهر في الروابط
    country_code     char(2) NOT NULL,               -- ISO 3166-1
    timezone         text  NOT NULL,                 -- IANA, مثل Africa/Cairo
    default_locale   text  NOT NULL DEFAULT 'ar',
    calendar         text  NOT NULL DEFAULT 'gregorian' CHECK (calendar IN ('gregorian', 'hijri')),
    status           org.record_status NOT NULL DEFAULT 'active',
    version          integer NOT NULL DEFAULT 1,
    created_at       timestamptz NOT NULL DEFAULT now(),
    updated_at       timestamptz NOT NULL DEFAULT now(),
    CHECK (name ? 'ar' OR name ? 'en')
);

-- المستأجر: حدود عزل البيانات. المدرسة وشركة النقل لكل منهما مستأجر دائمًا.
-- المجموعة يكون لها مستأجر فقط لبياناتها على مستوى المجموعة
-- (دفاتر ERP المركزية، مسؤولو المجموعة)، ولا تُخزَّن فيه بيانات المدارس التشغيلية.
CREATE TYPE org.tenant_isolation AS ENUM ('shared', 'dedicated');
CREATE TYPE org.tenant_status    AS ENUM ('provisioning', 'active', 'suspended', 'offboarding', 'deleted');

CREATE TABLE org.tenant (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    organization_id  uuid NOT NULL UNIQUE REFERENCES org.organization(id),
    hosting_region   text NOT NULL,                  -- مكان استضافة البيانات (القسم 13.3)
    isolation        org.tenant_isolation NOT NULL DEFAULT 'shared',
    placement        jsonb NOT NULL DEFAULT '{}',    -- لكل منتج: أي قاعدة/عنقود، يملؤه التشغيل
    status           org.tenant_status NOT NULL DEFAULT 'provisioning',
    version          integer NOT NULL DEFAULT 1,
    created_at       timestamptz NOT NULL DEFAULT now(),
    updated_at       timestamptz NOT NULL DEFAULT now()
);

-- الوحدات داخل المستأجر: الحرم/الفرع، والأقسام، والوحدات التشغيلية.
CREATE TYPE org.unit_kind AS ENUM ('campus', 'department', 'operating_unit');

CREATE TABLE org.org_unit (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid NOT NULL REFERENCES org.tenant(id),
    parent_unit_id   uuid,
    kind             org.unit_kind NOT NULL,
    name             jsonb NOT NULL,
    code             text NOT NULL,
    address          jsonb,
    status           org.record_status NOT NULL DEFAULT 'active',
    version          integer NOT NULL DEFAULT 1,
    created_at       timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, code),
    UNIQUE (tenant_id, id),
    -- الأب يجب أن يكون في المستأجر نفسه
    FOREIGN KEY (tenant_id, parent_unit_id) REFERENCES org.org_unit(tenant_id, id)
);

-- رابط المجموعة بالمدرسة: له تاريخ بداية ونهاية. مغادرة المدرسة = إنهاء الرابط فقط.
CREATE TYPE org.group_link_type AS ENUM ('owned', 'managed', 'affiliated');
CREATE TYPE org.group_visibility AS ENUM ('aggregates_only', 'detailed');

CREATE TABLE org.group_school_link (
    id                       uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    group_org_id             uuid NOT NULL REFERENCES org.organization(id),
    school_org_id            uuid NOT NULL REFERENCES org.organization(id),
    link_type                org.group_link_type NOT NULL,
    valid_from               date NOT NULL,
    valid_to                 date,                     -- NULL = مستمر
    -- قرار معتمد: المجاميع فقط افتراضيًا، والتفصيلية بموافقة المدرسة.
    student_data_visibility  org.group_visibility NOT NULL DEFAULT 'aggregates_only',
    approved_by_school_at    timestamptz,              -- موافقة المدرسة على رؤية تفصيلية
    -- انضمام المدرسة لفهرس عائلات المجموعة (خصم الإخوة عبر المدارس). قرار المدرسة وحدها.
    family_index_opt_in      boolean NOT NULL DEFAULT false,
    version                  integer NOT NULL DEFAULT 1,
    created_at               timestamptz NOT NULL DEFAULT now(),
    CHECK (group_org_id <> school_org_id),
    CHECK (valid_to IS NULL OR valid_to > valid_from),
    CHECK (student_data_visibility = 'aggregates_only' OR approved_by_school_at IS NOT NULL),
    -- المدرسة في مجموعة واحدة على الأكثر في أي يوم
    EXCLUDE USING gist (
        school_org_id WITH =,
        daterange(valid_from, valid_to, '[)') WITH &&
    )
);
-- (التحقق من أن group_org_id نوعه education_group و school_org_id نوعه school يتم في
--  طبقة الخدمة أو بمشغّل؛ تُرك خارج هذا الملف للاختصار.)

-- سياسات المستأجر التي تقرؤها النواة نفسها.
-- student_login_min_grade: أول صف دراسي يحصل طلابه على حساب دخول خاص (قرار معتمد:
-- المدرسة تحدد). الترتيب: 0 = رياض الأطفال، 1..12 = الصفوف. ما دونه يدخل ولي الأمر
-- بحسابه ويرى بيانات الطالب. إدارة الطلاب تقرأ هذا الإعداد وتطلب من النواة إنشاء
-- اسم المستخدم عند وصول الطالب للصف المحدد.
CREATE TABLE org.tenant_policy (
    tenant_id                uuid PRIMARY KEY REFERENCES org.tenant(id),
    student_login_min_grade  smallint NOT NULL DEFAULT 4 CHECK (student_login_min_grade BETWEEN 0 AND 13),
                             -- 13 = لا حسابات دخول للطلاب
    version                  integer NOT NULL DEFAULT 1,
    updated_at               timestamptz NOT NULL DEFAULT now()
);

-- نماذج الإدارة لكل وظيفة أعمال (القسم 3.3).
-- النطاق: مدرسة داخل رابط مجموعة، أو مستأجر مستقل.
CREATE TYPE org.business_function AS ENUM
    ('finance', 'hr', 'procurement', 'attendance', 'approvals', 'reporting');
CREATE TYPE org.governance_mode AS ENUM ('centralized', 'school', 'hybrid');

CREATE TABLE org.function_setting (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid NOT NULL REFERENCES org.tenant(id),       -- المدرسة المعنية
    group_link_id    uuid REFERENCES org.group_school_link(id),     -- NULL للمدرسة المستقلة
    function         org.business_function NOT NULL,
    mode             org.governance_mode NOT NULL,
    parameters       jsonb NOT NULL DEFAULT '{}',  -- مثل {"school_limit": 50000, "currency": "EGP"}
    valid_from       date NOT NULL,
    valid_to         date,
    version          integer NOT NULL DEFAULT 1,
    CHECK (valid_to IS NULL OR valid_to > valid_from),
    CHECK (mode <> 'hybrid' OR parameters <> '{}'),
    EXCLUDE USING gist (
        tenant_id WITH =,
        function  WITH =,
        daterange(valid_from, valid_to, '[)') WITH &&
    )
);

-- ---------------------------------------------------------------------
-- 2) الهوية والوصول  (identity)
-- ---------------------------------------------------------------------

CREATE TYPE identity.person_status AS ENUM ('active', 'locked', 'merged', 'anonymized');

-- الشخص: الهوية فقط. لا يحمل أي بيانات أكاديمية أو وظيفية.
CREATE TABLE identity.person (
    id                   uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    display_name         jsonb NOT NULL,             -- {"ar": "...", "en": "..."}
    preferred_locale     text NOT NULL DEFAULT 'ar',
    status               identity.person_status NOT NULL DEFAULT 'active',
    merged_into_id       uuid REFERENCES identity.person(id),
    version              integer NOT NULL DEFAULT 1,
    created_at           timestamptz NOT NULL DEFAULT now(),
    updated_at           timestamptz NOT NULL DEFAULT now(),
    CHECK ((status = 'merged') = (merged_into_id IS NOT NULL))
);

-- وسائل الدخول والاتصال. البريد والهاتف عالميان؛ اسم المستخدم محصور في مستأجر
-- (للطلاب الصغار بلا بريد ولا هاتف).
CREATE TYPE identity.identifier_kind AS ENUM ('email', 'phone', 'username');

CREATE TABLE identity.person_identifier (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    person_id        uuid NOT NULL REFERENCES identity.person(id),
    kind             identity.identifier_kind NOT NULL,
    value_normalized citext NOT NULL,                -- بريد بأحرف صغيرة، هاتف بصيغة E.164
    scope_tenant_id  uuid REFERENCES org.tenant(id), -- إلزامي لـ username فقط
    verified_at      timestamptz,
    is_primary       boolean NOT NULL DEFAULT false,
    usable_for_login boolean NOT NULL DEFAULT true,
    created_at       timestamptz NOT NULL DEFAULT now(),
    CHECK ((kind = 'username') = (scope_tenant_id IS NOT NULL)),
    CHECK (kind = 'username' OR NOT usable_for_login OR verified_at IS NOT NULL)
);
-- وسيلة الاتصال الموثّقة تخص شخصًا واحدًا فقط. هذا ما تعتمد عليه المطابقة (القسم 8).
CREATE UNIQUE INDEX person_identifier_verified_uq
    ON identity.person_identifier (kind, value_normalized)
    WHERE verified_at IS NOT NULL AND kind <> 'username';
CREATE UNIQUE INDEX person_identifier_username_uq
    ON identity.person_identifier (scope_tenant_id, value_normalized)
    WHERE kind = 'username';
CREATE UNIQUE INDEX person_identifier_primary_uq
    ON identity.person_identifier (person_id, kind) WHERE is_primary;

-- بيانات الدخول: كلمة مرور أو مزوّد هوية خارجي (SSO).
CREATE TYPE identity.credential_kind AS ENUM ('password', 'oidc', 'saml');

CREATE TABLE identity.credential (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    person_id        uuid NOT NULL REFERENCES identity.person(id),
    kind             identity.credential_kind NOT NULL,
    secret_hash      text,                    -- argon2id لكلمة المرور
    idp_id           uuid,                    -- مزوّد الهوية الخارجي المضبوط للمؤسسة
    external_subject text,
    created_at       timestamptz NOT NULL DEFAULT now(),
    last_used_at     timestamptz,
    CHECK ((kind = 'password') = (secret_hash IS NOT NULL)),
    CHECK ((kind = 'password') = (external_subject IS NULL)),
    UNIQUE (idp_id, external_subject)
);
CREATE UNIQUE INDEX credential_one_password_uq
    ON identity.credential (person_id) WHERE kind = 'password';

CREATE TYPE identity.mfa_kind AS ENUM ('totp', 'webauthn', 'sms');

CREATE TABLE identity.mfa_factor (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    person_id        uuid NOT NULL REFERENCES identity.person(id),
    kind             identity.mfa_kind NOT NULL,
    secret_ref       text NOT NULL,           -- مرجع في خزنة الأسرار، لا السر نفسه
    label            text,
    created_at       timestamptz NOT NULL DEFAULT now(),
    last_used_at     timestamptz
);

-- ملف التعريف: يربط الشخص بمستأجر واحد ونوع واحد.
-- المنتجات تخزّن بياناتها مرتبطة بـ profile_id، لا بـ person_id (القسم 5.1).
CREATE TYPE identity.profile_kind AS ENUM
    ('staff', 'teacher', 'student', 'guardian', 'driver', 'group_staff', 'customer_admin');
CREATE TYPE identity.profile_status AS ENUM ('invited', 'active', 'suspended', 'ended');

CREATE TABLE identity.profile (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    person_id        uuid NOT NULL REFERENCES identity.person(id),
    tenant_id        uuid NOT NULL REFERENCES org.tenant(id),
    kind             identity.profile_kind NOT NULL,
    status           identity.profile_status NOT NULL DEFAULT 'invited',
    display_name     jsonb,                   -- اسم خاص بهذا المستأجر إن اختلف
    valid_from       date NOT NULL DEFAULT current_date,
    valid_to         date,
    version          integer NOT NULL DEFAULT 1,
    created_at       timestamptz NOT NULL DEFAULT now(),
    CHECK (valid_to IS NULL OR valid_to > valid_from),
    UNIQUE (tenant_id, id),
    UNIQUE (person_id, tenant_id, kind)      -- ملف واحد لكل نوع في كل مستأجر
);

-- الأدوار والأذونات. الدور إما من النظام (tenant_id NULL) أو مخصص لمستأجر.
CREATE TYPE identity.product_code AS ENUM ('core', 'sis', 'erp', 'transport', 'analytics');

CREATE TABLE identity.permission (
    code             text PRIMARY KEY,        -- مثل sis.student.read
    product          identity.product_code NOT NULL,
    description      jsonb NOT NULL
);

CREATE TABLE identity.role (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid REFERENCES org.tenant(id),
    product          identity.product_code NOT NULL,
    code             text NOT NULL,
    name             jsonb NOT NULL,
    allowed_profile_kinds identity.profile_kind[] NOT NULL,
    -- قوالب المجموعة (قرار معتمد): المجموعة تنشئ الدور كقالب في مستأجرها، ويُنسخ
    -- لكل مدرسة مرتبطة. النسخة تتبع القالب ما دام الرابط ساريًا ولم تفصلها المدرسة.
    -- عند مغادرة المدرسة للمجموعة تبقى النسخة عندها وتتوقف المزامنة.
    is_template      boolean NOT NULL DEFAULT false,
    template_role_id uuid REFERENCES identity.role(id),
    template_version integer,
    detached_at      timestamptz,             -- المدرسة عدّلت النسخة بنفسها؛ لا مزامنة بعدها
    version          integer NOT NULL DEFAULT 1,
    UNIQUE (id, is_template),
    CHECK (NOT is_template OR tenant_id IS NOT NULL),
    CHECK (NOT (is_template AND template_role_id IS NOT NULL)),
    CHECK ((template_role_id IS NULL) = (template_version IS NULL)),
    CHECK (detached_at IS NULL OR template_role_id IS NOT NULL)
);
-- نسخة واحدة من القالب في كل مدرسة
CREATE UNIQUE INDEX role_template_copy_uq
    ON identity.role (tenant_id, template_role_id) WHERE template_role_id IS NOT NULL;
CREATE UNIQUE INDEX role_code_uq
    ON identity.role (COALESCE(tenant_id, '00000000-0000-0000-0000-000000000000'::uuid), code);

CREATE TABLE identity.role_permission (
    role_id          uuid NOT NULL REFERENCES identity.role(id),
    permission_code  text NOT NULL REFERENCES identity.permission(code),
    PRIMARY KEY (role_id, permission_code)
);

-- إسناد دور لملف تعريف، بنطاق: المستأجر كله، أو حرم، أو قسم.
CREATE TABLE identity.role_assignment (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid NOT NULL,
    profile_id       uuid NOT NULL,
    role_id          uuid NOT NULL,
    -- القالب لا يُسند لأحد؛ تُسند نسخه في المدارس فقط
    role_is_template boolean NOT NULL GENERATED ALWAYS AS (false) STORED,
    scope_unit_id    uuid,                    -- NULL = المستأجر كله
    valid_from       timestamptz NOT NULL DEFAULT now(),
    valid_to         timestamptz,
    granted_by       uuid REFERENCES identity.profile(id),
    created_at       timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (tenant_id, profile_id)    REFERENCES identity.profile(tenant_id, id),
    FOREIGN KEY (role_id, role_is_template) REFERENCES identity.role(id, is_template),
    FOREIGN KEY (tenant_id, scope_unit_id) REFERENCES org.org_unit(tenant_id, id),
    CHECK (valid_to IS NULL OR valid_to > valid_from)
);
CREATE INDEX role_assignment_profile_idx ON identity.role_assignment (profile_id);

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

-- ---------------------------------------------------------------------
-- 4) علاقات الخدمة ومشاركة البيانات  (sharing)
-- ---------------------------------------------------------------------

-- مجموعة الحقول المسمّاة، بإصدارات. «النقل الأساسية» هي الافتراضية (القسم 7.3).
CREATE TABLE sharing.field_set (
    code             text NOT NULL,
    field_set_version integer NOT NULL,
    service_type     text NOT NULL,
    name             jsonb NOT NULL,
    fields           text[] NOT NULL,         -- مثل {student.name, student.grade, guardian.phone}
    PRIMARY KEY (code, field_set_version)
);

CREATE TYPE sharing.relationship_status AS ENUM
    ('draft', 'pending_approval', 'active', 'suspended', 'ended');
CREATE TYPE sharing.billing_model AS ENUM ('school_owned', 'provider_bills_school', 'provider_bills_parents', 'mixed');
CREATE TYPE sharing.end_action    AS ENUM ('delete', 'anonymize');

CREATE TABLE sharing.service_relationship (
    id                    uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    client_tenant_id      uuid NOT NULL REFERENCES org.tenant(id),   -- المدرسة: المتحكم في البيانات
    provider_tenant_id    uuid NOT NULL REFERENCES org.tenant(id),   -- المزوّد: معالج البيانات
    service_type          text NOT NULL DEFAULT 'transport',
    field_set_code        text NOT NULL,
    field_set_version     integer NOT NULL,
    -- يحدد سيناريو ملكية الإيراد في القسم 9.4.
    -- school_owned يعني أن المدرسة تشغّل النقل بنفسها: المزوّد هو المدرسة.
    billing_model         sharing.billing_model NOT NULL,
    scope_unit_ids        uuid[],              -- حرم بعينها داخل المدرسة؛ NULL = كل المدرسة
    starts_on             date NOT NULL,
    ends_on               date,
    end_action            sharing.end_action NOT NULL DEFAULT 'delete',
    end_action_after_days integer NOT NULL DEFAULT 30 CHECK (end_action_after_days >= 0),
    status                sharing.relationship_status NOT NULL DEFAULT 'draft',
    status_since          timestamptz NOT NULL DEFAULT now(),
    version               integer NOT NULL DEFAULT 1,
    created_at            timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (field_set_code, field_set_version) REFERENCES sharing.field_set(code, field_set_version),
    CHECK (ends_on IS NULL OR ends_on > starts_on),
    CHECK ((billing_model = 'school_owned') = (client_tenant_id = provider_tenant_id)),
    -- علاقة واحدة نشطة أو معلّقة بين الطرفين للخدمة نفسها في أي وقت
    EXCLUDE USING gist (
        client_tenant_id   WITH =,
        provider_tenant_id WITH =,
        service_type       WITH =,
        daterange(starts_on, ends_on, '[)') WITH &&
    ) WHERE (status IN ('pending_approval', 'active', 'suspended'))
);

-- موافقة كل طرف على نسخة محددة من العلاقة. أي تعديل يرفع version ويتطلب موافقة جديدة.
CREATE TABLE sharing.relationship_approval (
    relationship_id      uuid NOT NULL REFERENCES sharing.service_relationship(id),
    relationship_version integer NOT NULL,
    side                 text NOT NULL CHECK (side IN ('client', 'provider')),
    approved_by          uuid NOT NULL REFERENCES identity.profile(id),
    approved_at          timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (relationship_id, relationship_version, side)
);

-- ---------------------------------------------------------------------
-- 5) الإشعارات  (notify)
-- ---------------------------------------------------------------------

CREATE TYPE notify.channel AS ENUM ('email', 'sms', 'push', 'in_app', 'whatsapp');

CREATE TABLE notify.template (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid REFERENCES org.tenant(id),  -- NULL = قالب النظام الافتراضي
    code             text NOT NULL,                   -- مثل transport.bus_approaching
    channel          notify.channel NOT NULL,
    locale           text NOT NULL,
    subject          text,
    body             text NOT NULL,
    version          integer NOT NULL DEFAULT 1
);
CREATE UNIQUE INDEX template_uq ON notify.template
    (COALESCE(tenant_id, '00000000-0000-0000-0000-000000000000'::uuid), code, channel, locale);

CREATE TABLE notify.preference (
    person_id        uuid NOT NULL REFERENCES identity.person(id),
    category         text NOT NULL,           -- مثل fees، transport، academic
    channel          notify.channel NOT NULL,
    enabled          boolean NOT NULL,
    PRIMARY KEY (person_id, category, channel)
);

-- سجل الإرسال: مصدر الحقيقة للإشعارات.
CREATE TYPE notify.delivery_status AS ENUM ('queued', 'sent', 'delivered', 'failed', 'suppressed');

CREATE TABLE notify.message (
    id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id           uuid NOT NULL REFERENCES org.tenant(id),
    recipient_person_id uuid NOT NULL REFERENCES identity.person(id),
    recipient_profile_id uuid REFERENCES identity.profile(id),
    template_code       text NOT NULL,
    channel             notify.channel NOT NULL,
    source_product      identity.product_code NOT NULL,
    idempotency_key     text NOT NULL,
    payload             jsonb NOT NULL,
    status              notify.delivery_status NOT NULL DEFAULT 'queued',
    provider_ref        text,
    created_at          timestamptz NOT NULL DEFAULT now(),
    sent_at             timestamptz,
    read_at             timestamptz,           -- لصندوق الإشعارات الموحد
    UNIQUE (source_product, idempotency_key, channel)
);
CREATE INDEX message_inbox_idx ON notify.message (recipient_person_id, created_at DESC)
    WHERE channel = 'in_app';

-- ---------------------------------------------------------------------
-- 6) التدقيق  (audit) — إلحاق فقط
-- ---------------------------------------------------------------------

CREATE TABLE audit.event (
    id                   uuid NOT NULL DEFAULT gen_random_uuid(),
    occurred_at          timestamptz NOT NULL DEFAULT now(),
    product              identity.product_code NOT NULL,
    category             text NOT NULL CHECK (category IN ('security', 'data_access', 'admin', 'billing')),
    action               text NOT NULL,       -- login.failed، student.read، role.granted
    outcome              text NOT NULL CHECK (outcome IN ('success', 'denied', 'error')),
    actor_person_id      uuid,
    actor_profile_id     uuid,
    acting_tenant_id     uuid,                -- مستأجر الفاعل
    data_tenant_id       uuid,                -- مالك البيانات؛ اختلافهما = وصول عبر المستأجرين
    service_relationship_id uuid,
    resource_type        text,
    resource_id          text,
    ip_address           inet,
    trace_id             text,
    details              jsonb NOT NULL DEFAULT '{}',
    PRIMARY KEY (id, occurred_at)
) PARTITION BY RANGE (occurred_at);
-- (لا مفاتيح أجنبية: السجل يجب أن يبقى حتى بعد حذف الشخص أو المستأجر.)

CREATE TABLE audit.event_2026_12 PARTITION OF audit.event
    FOR VALUES FROM ('2026-12-01') TO ('2027-01-01');
CREATE INDEX audit_event_data_tenant_idx ON audit.event (data_tenant_id, occurred_at);

-- منع التعديل والحذف على مستوى قاعدة البيانات
CREATE FUNCTION audit.forbid_change() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    RAISE EXCEPTION 'audit.event is append-only';
END $$;
CREATE TRIGGER audit_event_append_only
    BEFORE UPDATE OR DELETE ON audit.event
    FOR EACH ROW EXECUTE FUNCTION audit.forbid_change();

-- ---------------------------------------------------------------------
-- 7) Outbox / Inbox  (platform) — القسم 11.5
-- ---------------------------------------------------------------------

CREATE TABLE platform.outbox (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    event_type       text NOT NULL,           -- EntitlementChanged
    schema_version   integer NOT NULL,
    aggregate_type   text NOT NULL,
    aggregate_id     uuid NOT NULL,
    aggregate_version integer NOT NULL,
    tenant_id        uuid,
    payload          jsonb NOT NULL,
    occurred_at      timestamptz NOT NULL DEFAULT now(),
    published_at     timestamptz
);
CREATE INDEX outbox_unpublished_idx ON platform.outbox (occurred_at) WHERE published_at IS NULL;

CREATE TABLE platform.inbox (
    event_id         uuid NOT NULL,
    consumer         text NOT NULL,
    processed_at     timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (event_id, consumer)
);

-- ---------------------------------------------------------------------
-- 8) أمان مستوى الصفوف (الحماية الثانية؛ القسم 11.1)
-- الجداول المرتبطة بمستأجر تُقيَّد بـ app.tenant_id الذي تضبطه طبقة الوصول
-- لكل طلب. أدوات الإدارة الداخلية تعمل بدور قاعدة بيانات منفصل له BYPASSRLS.
-- ---------------------------------------------------------------------

CREATE FUNCTION platform.current_tenant() RETURNS uuid LANGUAGE sql STABLE AS $$
    SELECT nullif(current_setting('app.tenant_id', true), '')::uuid
$$;

ALTER TABLE identity.profile         ENABLE ROW LEVEL SECURITY;
ALTER TABLE identity.role_assignment ENABLE ROW LEVEL SECURITY;
ALTER TABLE org.org_unit             ENABLE ROW LEVEL SECURITY;
ALTER TABLE org.function_setting     ENABLE ROW LEVEL SECURITY;
ALTER TABLE commerce.entitlement     ENABLE ROW LEVEL SECURITY;
ALTER TABLE notify.message           ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant_isolation ON identity.profile
    USING (tenant_id = platform.current_tenant());
CREATE POLICY tenant_isolation ON identity.role_assignment
    USING (tenant_id = platform.current_tenant());
CREATE POLICY tenant_isolation ON org.org_unit
    USING (tenant_id = platform.current_tenant());
CREATE POLICY tenant_isolation ON org.function_setting
    USING (tenant_id = platform.current_tenant());
CREATE POLICY tenant_isolation ON commerce.entitlement
    USING (tenant_id = platform.current_tenant());
CREATE POLICY tenant_isolation ON notify.message
    USING (tenant_id = platform.current_tenant());

-- علاقات الخدمة يراها الطرفان
ALTER TABLE sharing.service_relationship ENABLE ROW LEVEL SECURITY;
CREATE POLICY party_visibility ON sharing.service_relationship
    USING (platform.current_tenant() IN (client_tenant_id, provider_tenant_id));
