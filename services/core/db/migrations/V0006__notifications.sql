-- core-data-model.sql baseline, part 6: notifications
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
