-- sis-data-model.sql baseline, part 10: platform_outbox_inbox
-- ---------------------------------------------------------------------
-- 8) Outbox / Inbox  (platform)
-- ---------------------------------------------------------------------

CREATE TABLE platform.outbox (
    id               uuid PRIMARY KEY,        -- event_id (UUIDv7)
    event_type       text NOT NULL,
    schema_version   integer NOT NULL,
    aggregate_type   text NOT NULL,
    aggregate_id     text NOT NULL,
    aggregate_version integer NOT NULL,
    tenant_id        uuid NOT NULL,
    correlation_id   uuid NOT NULL,
    traceparent      text NOT NULL,
    payload          jsonb NOT NULL,          -- data
    occurred_at      timestamptz NOT NULL DEFAULT now(),
    published_at     timestamptz
);
CREATE INDEX outbox_unpublished ON platform.outbox (occurred_at) WHERE published_at IS NULL;

CREATE TABLE platform.inbox (
    event_id         uuid NOT NULL,
    consumer         text NOT NULL,
    processed_at     timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (event_id, consumer)
);
