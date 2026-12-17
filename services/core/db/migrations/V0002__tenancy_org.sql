-- core-data-model.sql baseline, part 2: tenancy_org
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
