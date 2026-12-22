-- المرحلة 3 من الأساس: الـ Outbox كما في غلاف كتالوج الأحداث (1.1)، ودور الناقل.

-- الغلاف كاملًا: معرّف السجل نص (مثل "<tenant>:sis" للقطة الصلاحيات)، ومعرّف العملية، وسياق التتبع، ومفتاح التوجيه.
-- الجدول فارغ: لم يُنشر حدث قبل هذه المرحلة.
ALTER TABLE platform.outbox
    ALTER COLUMN aggregate_id TYPE text,
    ADD COLUMN correlation_id uuid NOT NULL,
    ADD COLUMN traceparent    text NOT NULL,
    ADD COLUMN routing_key    text NOT NULL;

-- دور الناقل: يقرأ الـ Outbox ويعلّم المنشور، ولا شيء غيره. يرى صفوف كل المستأجرين بسياسة خاصة به،
-- بلا BYPASSRLS. دور الدخول (edu_core_relay) من db/bootstrap.
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'edu_relay') THEN
        CREATE ROLE edu_relay NOLOGIN NOSUPERUSER NOBYPASSRLS;
    END IF;
END $$;
GRANT USAGE ON SCHEMA platform TO edu_relay;
GRANT SELECT, UPDATE (published_at) ON platform.outbox TO edu_relay;
CREATE POLICY relay_reads_all ON platform.outbox FOR ALL TO edu_relay USING (true);

-- إصدار لقطة الصلاحيات لكل مستأجر ومنتج (aggregate.version في EntitlementChanged):
-- المستهلك لا يطبّق لقطة أقدم مما طبّقه.
CREATE TABLE commerce.entitlement_set (
    tenant_id        uuid NOT NULL REFERENCES org.tenant(id),
    product          identity.product_code NOT NULL,
    version          integer NOT NULL,
    PRIMARY KEY (tenant_id, product)
);
ALTER TABLE commerce.entitlement_set ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON commerce.entitlement_set
    USING (tenant_id = platform.current_tenant());
GRANT SELECT, INSERT, UPDATE ON commerce.entitlement_set TO edu_app;
