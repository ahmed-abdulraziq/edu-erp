-- الشريحة 1ب، المرحلة 4: تقويم المدرسة.
-- يوم الدراسة: داخل فصل (أو داخل العام إن لم تُدخل المدرسة فصوله)، وليس جمعة ولا سبتًا، ولا إجازة هنا.
-- القاعدة واحدة لكل من يسأل: التذكير، والشعب المتأخرة، وأيام العام التي يُقاس بها الغياب.
CREATE TABLE academic.holiday (
    id                uuid PRIMARY KEY,
    tenant_id         uuid NOT NULL,
    academic_year_id  uuid NOT NULL,
    name              jsonb NOT NULL,
    kind              text NOT NULL CHECK (kind IN ('official', 'school')),
    starts_on         date NOT NULL,
    ends_on           date NOT NULL,           -- آخر يوم فيها
    created_by        uuid NOT NULL,
    created_at        timestamptz NOT NULL DEFAULT now(),
    updated_at        timestamptz,
    UNIQUE (tenant_id, id),
    FOREIGN KEY (tenant_id, academic_year_id) REFERENCES academic.academic_year(tenant_id, id),
    CHECK (ends_on >= starts_on AND ends_on - starts_on < 100),
    CONSTRAINT holiday_no_overlap EXCLUDE USING gist (tenant_id WITH =, daterange(starts_on, ends_on, '[]') WITH &&)
);
ALTER TABLE academic.holiday ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON academic.holiday USING (tenant_id = platform.current_tenant());
GRANT SELECT, INSERT, UPDATE, DELETE ON academic.holiday TO edu_app;

-- أيام الدراسة في عام كامل، ما مضى منها وما بقي. بصلاحية من يناديها، فعزل المدارس يسري عليها.
CREATE FUNCTION academic.school_days(p_year uuid) RETURNS TABLE (day date, term_id uuid)
LANGUAGE sql STABLE SET search_path = pg_catalog, pg_temp AS $$
    SELECT d::date, t.id
    FROM academic.academic_year y
    CROSS JOIN LATERAL generate_series(y.starts_on::timestamp, y.ends_on::timestamp, interval '1 day') AS g (d)
    LEFT JOIN academic.term t ON t.tenant_id = y.tenant_id AND t.academic_year_id = y.id AND d::date BETWEEN t.starts_on AND t.ends_on
    WHERE y.id = p_year AND extract(isodow FROM d) NOT IN (5, 6)
      AND (t.id IS NOT NULL OR NOT EXISTS (SELECT 1 FROM academic.term x WHERE x.tenant_id = y.tenant_id AND x.academic_year_id = y.id))
      AND NOT EXISTS (SELECT 1 FROM academic.holiday h WHERE h.tenant_id = y.tenant_id AND d::date BETWEEN h.starts_on AND h.ends_on)
$$;

-- الغياب وحده يُعدّ على العام كله، وهو قليل من كل ما يُسجَّل.
CREATE INDEX entry_absent ON attendance.entry (tenant_id, student_id) INCLUDE (session_id) WHERE status = 'absent';

-- التذكير الآلي: مغلق حتى تفعّله المدرسة، فكل تذكير رسالة نصية من باقتها. ومرة واحدة لكل شعبة في اليوم.
ALTER TABLE attendance.settings
    ADD COLUMN auto_remind boolean NOT NULL DEFAULT false,
    ADD COLUMN auto_remind_after smallint NOT NULL DEFAULT 15 CHECK (auto_remind_after BETWEEN 5 AND 120);
ALTER TABLE attendance.reminder ALTER COLUMN requested_by DROP NOT NULL;    -- فارغ: أرسله النظام في موعده

CREATE FUNCTION attendance.auto_remind_tenants() RETURNS TABLE (tenant_id uuid)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT s.tenant_id FROM attendance.settings s
    WHERE s.auto_remind AND EXISTS (SELECT 1 FROM ref.entitlement e WHERE e.tenant_id = s.tenant_id AND e.feature_code = 'sis.attendance' AND e.enabled
                                    AND e.lifecycle_state IN ('trial', 'active', 'grace'))
$$;
REVOKE ALL ON FUNCTION attendance.auto_remind_tenants() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION attendance.auto_remind_tenants() TO edu_app;
