-- core-data-model.sql baseline, part 3: identity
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
