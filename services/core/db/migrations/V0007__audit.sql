-- core-data-model.sql baseline, part 7: audit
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
