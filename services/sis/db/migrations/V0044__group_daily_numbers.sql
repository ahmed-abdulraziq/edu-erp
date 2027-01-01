-- المرحلة 8 من 1ب: مجاميع يومية ترسلها كل مدرسة إلى مجموعتها. أعداد ومبالغ فقط: لا اسم ولا معرّف طالب ولا ولي أمر.
-- صاحب الصفوف المجموعة (tenant_id)، فلا تراها مدرسة أخرى ولا المدرسة نفسها. وتبقى عند المجموعة بعد أن تغادرها المدرسة: ما كانت أعدادها يومها.
-- الأعداد من كود تقارير المدرسة نفسه، فهي تساويها. وما لا تشمله باقة المدرسة فارغ، لا صفر.

CREATE TABLE groups.school_day (
    tenant_id            uuid        NOT NULL,
    school_tenant_id     uuid        NOT NULL,
    day                  date        NOT NULL,
    taken_at             timestamptz NOT NULL,
    school_name          jsonb       NOT NULL,
    academic_year        text,
    -- الطلاب
    sections             int         NOT NULL,
    capacity             int,
    enrolled             int         NOT NULL,
    male                 int         NOT NULL,
    female               int         NOT NULL,
    saudi                int         NOT NULL,
    other                int         NOT NULL,
    unplaced             int         NOT NULL,
    withdrawn            int         NOT NULL,
    transferred          int         NOT NULL,
    left_this_month      int         NOT NULL,
    -- حضور اليوم: للشعب المسجلة وحدها
    is_school_day        boolean,
    attendance_sections  int,
    recorded_sections    int,
    recorded_students    int,
    attended             int,
    absent               int,
    late                 int,
    excused              int,
    -- رسوم العام كله، والمتأخر ومعه الأرصدة الافتتاحية
    billed               numeric(14, 2),
    collected            numeric(14, 2),
    not_due              numeric(14, 2),
    overdue              numeric(14, 2),
    overdue_guardians    int,
    -- القبول لآخر عام فُتح له التقديم
    admission_year       text,
    admission_opens_on   date,
    admission_closes_on  date,
    applications         int,
    waitlisted           int,
    accepted             int,
    registered           int,
    closed               int,
    seats                int,
    seats_left           int,
    PRIMARY KEY (tenant_id, school_tenant_id, day)
);
CREATE INDEX school_day_by_day ON groups.school_day (tenant_id, day);

CREATE TABLE groups.school_day_stage (
    tenant_id        uuid     NOT NULL,
    school_tenant_id uuid     NOT NULL,
    day              date     NOT NULL,
    stage_code       text     NOT NULL,
    stage_name       jsonb    NOT NULL,
    stage_order      smallint NOT NULL,
    capacity         int,
    enrolled         int      NOT NULL,
    male             int      NOT NULL,
    female           int      NOT NULL,
    saudi            int      NOT NULL,
    other            int      NOT NULL,
    PRIMARY KEY (tenant_id, school_tenant_id, day, stage_code),
    FOREIGN KEY (tenant_id, school_tenant_id, day) REFERENCES groups.school_day (tenant_id, school_tenant_id, day) ON DELETE CASCADE
);

CREATE TABLE groups.school_day_installment (
    tenant_id         uuid          NOT NULL,
    school_tenant_id  uuid          NOT NULL,
    day               date          NOT NULL,
    seq               smallint      NOT NULL,
    due_on            date          NOT NULL,
    billed            numeric(14, 2) NOT NULL,
    collected         numeric(14, 2) NOT NULL,
    not_due           numeric(14, 2) NOT NULL,
    overdue           numeric(14, 2) NOT NULL,
    PRIMARY KEY (tenant_id, school_tenant_id, day, seq),
    FOREIGN KEY (tenant_id, school_tenant_id, day) REFERENCES groups.school_day (tenant_id, school_tenant_id, day) ON DELETE CASCADE
);

-- كل يوم من العام كما هو في تقرير الحضور الآن: تصحيح يوم سابق يصل هنا
CREATE TABLE groups.attendance_day (
    tenant_id        uuid NOT NULL,
    school_tenant_id uuid NOT NULL,
    day              date NOT NULL,
    sheets           int  NOT NULL,
    entries          int  NOT NULL,
    present          int  NOT NULL,
    absent           int  NOT NULL,
    late             int  NOT NULL,
    excused          int  NOT NULL,
    PRIMARY KEY (tenant_id, school_tenant_id, day)
);

-- متى أرسلت كل مدرسة: المهلة تمنع نسختين من الخدمة أن تحسبا المدرسة نفسها معًا
CREATE TABLE groups.feed (
    tenant_id        uuid NOT NULL,
    school_tenant_id uuid NOT NULL,
    leased_until     timestamptz,
    sent_at          timestamptz,
    full_on          date,
    PRIMARY KEY (tenant_id, school_tenant_id)
);

DO $$
DECLARE t text;
BEGIN
    FOREACH t IN ARRAY ARRAY['school_day', 'school_day_stage', 'school_day_installment', 'attendance_day', 'feed'] LOOP
        EXECUTE format('ALTER TABLE groups.%I ENABLE ROW LEVEL SECURITY', t);
        EXECUTE format('CREATE POLICY tenant_isolation ON groups.%I USING (tenant_id = platform.current_tenant()) WITH CHECK (tenant_id = platform.current_tenant())', t);
        EXECUTE format('CREATE POLICY campus_scope ON groups.%I AS RESTRICTIVE TO edu_campus USING (false)', t);
        EXECUTE format('GRANT SELECT, INSERT, UPDATE, DELETE ON groups.%I TO edu_app', t);
    END LOOP;
END $$;

-- من ترسل الآن: مدرسة رابطها سارٍ، ليست في التجربة (فواتيرها فيها ليست حقيقية)، ولم توقف. ومن غادرت لا ترسل شيئًا بعدها.
CREATE FUNCTION groups.senders() RETURNS TABLE (group_tenant_id uuid, school_tenant_id uuid)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT l.group_tenant_id, l.school_tenant_id FROM ref.group_link l JOIN ref.organization o ON o.tenant_id = l.school_tenant_id
    WHERE l.valid_from <= (now() AT TIME ZONE 'Asia/Riyadh')::date AND (l.valid_to IS NULL OR l.valid_to > (now() AT TIME ZONE 'Asia/Riyadh')::date)
      AND NOT lifecycle.on_trial(l.school_tenant_id)
      AND NOT EXISTS (SELECT 1 FROM ref.entitlement e WHERE e.tenant_id = l.school_tenant_id AND e.lifecycle_state NOT IN ('trial', 'active', 'grace', 'read_only'))
$$;
REVOKE ALL ON FUNCTION groups.senders() FROM PUBLIC;

-- يأخذ مدرسة واحدة حان دورها (آخر إرسالها عند p_before أو قبله) ويمسكها للمهلة. p_group للاختبار: مجموعة بعينها. since: ما تغيّر بعده، وفارغ: احسب العام كله.
CREATE FUNCTION groups.take_due(p_before timestamptz, p_lease interval, p_group uuid)
RETURNS TABLE (group_tenant_id uuid, school_tenant_id uuid, since timestamptz)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
#variable_conflict use_column
BEGIN
    INSERT INTO groups.feed AS f (tenant_id, school_tenant_id)
        SELECT s.group_tenant_id, s.school_tenant_id FROM groups.senders() s WHERE p_group IS NULL OR s.group_tenant_id = p_group ON CONFLICT DO NOTHING;
    RETURN QUERY
        WITH next AS (
            SELECT f.tenant_id, f.school_tenant_id FROM groups.feed f JOIN groups.senders() s ON s.group_tenant_id = f.tenant_id AND s.school_tenant_id = f.school_tenant_id
            WHERE (p_group IS NULL OR f.tenant_id = p_group) AND (f.sent_at IS NULL OR f.sent_at <= p_before) AND (f.leased_until IS NULL OR f.leased_until < clock_timestamp())
            ORDER BY f.sent_at NULLS FIRST LIMIT 1 FOR UPDATE OF f SKIP LOCKED)
        UPDATE groups.feed f SET leased_until = clock_timestamp() + p_lease FROM next n WHERE f.tenant_id = n.tenant_id AND f.school_tenant_id = n.school_tenant_id
        RETURNING f.tenant_id, f.school_tenant_id, CASE WHEN f.full_on = (now() AT TIME ZONE 'Asia/Riyadh')::date THEN f.sent_at END;
END $$;
REVOKE ALL ON FUNCTION groups.take_due(timestamptz, interval, uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION groups.take_due(timestamptz, interval, uuid) TO edu_app;

-- مدارس المجموعة الآن، وهل تصل أرقامها: sending، أو trial (في التجربة، فلا تُحسب)، أو stopped (أوقف اشتراكها، فآخر ما وصل هو المعروض).
CREATE FUNCTION groups.linked() RETURNS TABLE (school_tenant_id uuid, name jsonb, detailed boolean, state text)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT g.school_tenant_id, g.name, g.detailed,
           CASE WHEN lifecycle.on_trial(g.school_tenant_id) THEN 'trial' WHEN EXISTS (SELECT 1 FROM groups.senders() s WHERE s.school_tenant_id = g.school_tenant_id) THEN 'sending' ELSE 'stopped' END
    FROM ref.group_schools() g
$$;
REVOKE ALL ON FUNCTION groups.linked() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION groups.linked() TO edu_app;
