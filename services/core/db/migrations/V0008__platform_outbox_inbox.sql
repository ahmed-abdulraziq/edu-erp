-- core-data-model.sql baseline, part 8: platform_outbox_inbox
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
