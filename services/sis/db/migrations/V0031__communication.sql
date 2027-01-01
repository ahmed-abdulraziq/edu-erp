-- الشريحة 1ب، المرحلة 4: رسائل المدرسة وإعلاناتها. الإرسال نفسه وسجله عند النواة، وهنا من كتب ماذا ولمن، ومن وصلته.
CREATE SCHEMA comms;
GRANT USAGE ON SCHEMA comms TO edu_app;

CREATE TABLE comms.broadcast (
    id               uuid PRIMARY KEY,
    tenant_id        uuid NOT NULL,
    request_id       uuid NOT NULL,                 -- من الشاشة: ضغطتان على «إرسال» رسالة واحدة
    title            text NOT NULL CHECK (length(title) BETWEEN 1 AND 100),
    title_en         text CHECK (length(title_en) BETWEEN 1 AND 100),
    body             text NOT NULL CHECK (length(body) BETWEEN 1 AND 1000),
    body_en          text CHECK (length(body_en) BETWEEN 1 AND 1000),
    audience         text NOT NULL CHECK (audience IN ('all', 'grades', 'sections', 'students')),
    audience_ids     uuid[] NOT NULL DEFAULT '{}',
    both_guardians   boolean NOT NULL,
    sms              text NOT NULL CHECK (sms IN ('none', 'not_joined', 'all')),
    students         integer NOT NULL,
    recipients       integer NOT NULL CHECK (recipients > 0),
    sms_expected     integer NOT NULL DEFAULT 0,    -- كما عُرضت قبل الإرسال
    cost_accepted    numeric(12, 2) NOT NULL DEFAULT 0,
    created_by       uuid NOT NULL,
    created_at       timestamptz NOT NULL DEFAULT now(),
    finished_at      timestamptz,                   -- فارغ: ما زالت تُرسل
    reads_synced_at  timestamptz,
    UNIQUE (tenant_id, id),
    UNIQUE (tenant_id, request_id),
    CHECK ((audience = 'all') = (audience_ids = '{}'))
);
CREATE INDEX broadcast_latest ON comms.broadcast (tenant_id, created_at DESC);

-- سطر لكل ولي أمر، ولو كان له أكثر من ابن في الرسالة.
CREATE TABLE comms.recipient (
    id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id           uuid NOT NULL,
    broadcast_id        uuid NOT NULL,
    guardian_profile_id uuid NOT NULL,
    student_ids         uuid[] NOT NULL,
    joined              boolean NOT NULL,           -- دخل التطبيق قبل الرسالة
    sms                 boolean NOT NULL,           -- طُلبت له رسالة نصية
    sms_expected        smallint NOT NULL DEFAULT 0,
    status              text NOT NULL DEFAULT 'waiting' CHECK (status IN ('waiting', 'done', 'failed')),
    attempts            smallint NOT NULL DEFAULT 0,
    next_attempt_at     timestamptz NOT NULL DEFAULT now(),
    in_app_id           uuid,                       -- رسالته في سجل النواة، ومنها تُعرف القراءة
    muted               boolean NOT NULL DEFAULT false,
    sms_status          text CHECK (sms_status IN ('sent', 'failed', 'muted', 'no_phone')),
    sms_parts           smallint NOT NULL DEFAULT 0,
    sent_at             timestamptz,
    read_at             timestamptz,
    error               text,
    UNIQUE (tenant_id, broadcast_id, guardian_profile_id),
    FOREIGN KEY (tenant_id, broadcast_id) REFERENCES comms.broadcast (tenant_id, id)
);
CREATE INDEX recipient_waiting ON comms.recipient (tenant_id, next_attempt_at) WHERE status = 'waiting';

CREATE TABLE comms.announcement (
    id               uuid PRIMARY KEY,
    tenant_id        uuid NOT NULL,
    title            text NOT NULL CHECK (length(title) BETWEEN 1 AND 100),
    title_en         text CHECK (length(title_en) BETWEEN 1 AND 100),
    body             text NOT NULL CHECK (length(body) BETWEEN 1 AND 1000),
    body_en          text CHECK (length(body_en) BETWEEN 1 AND 1000),
    audience         text NOT NULL CHECK (audience IN ('all', 'grades', 'sections')),
    audience_ids     uuid[] NOT NULL DEFAULT '{}',
    campus_unit_ids  uuid[],                        -- فروع من كتبه إن كان نطاقه فروعًا بعينها
    for_guardians    boolean NOT NULL,
    for_students     boolean NOT NULL,
    starts_on        date NOT NULL,
    ends_on          date NOT NULL,                 -- آخر يوم يظهر فيه
    created_by       uuid NOT NULL,
    created_at       timestamptz NOT NULL DEFAULT now(),
    updated_at       timestamptz,
    UNIQUE (tenant_id, id),
    CHECK (ends_on >= starts_on),
    CHECK (for_guardians OR for_students),
    CHECK ((audience = 'all') = (audience_ids = '{}'))
);
CREATE INDEX announcement_shown ON comms.announcement (tenant_id, ends_on);

ALTER TABLE comms.broadcast ENABLE ROW LEVEL SECURITY;
ALTER TABLE comms.recipient ENABLE ROW LEVEL SECURITY;
ALTER TABLE comms.announcement ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON comms.broadcast USING (tenant_id = platform.current_tenant());
CREATE POLICY tenant_isolation ON comms.recipient USING (tenant_id = platform.current_tenant());
CREATE POLICY tenant_isolation ON comms.announcement USING (tenant_id = platform.current_tenant());
GRANT SELECT, INSERT, UPDATE ON comms.broadcast, comms.recipient TO edu_app;
GRANT SELECT, INSERT, UPDATE, DELETE ON comms.announcement TO edu_app;

CREATE FUNCTION comms.waiting_tenants(p_now timestamptz) RETURNS TABLE (tenant_id uuid)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT DISTINCT r.tenant_id FROM comms.recipient r WHERE r.status = 'waiting' AND r.next_attempt_at <= p_now
$$;
REVOKE ALL ON FUNCTION comms.waiting_tenants(timestamptz) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION comms.waiting_tenants(timestamptz) TO edu_app;
