-- core-data-model.sql baseline, part 5: sharing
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
