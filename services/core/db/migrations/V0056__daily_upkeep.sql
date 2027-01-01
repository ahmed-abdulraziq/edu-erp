-- عملان يوميان كانا يتوقفان، ظهرا في سجل الخدمة أثناء محاكاة العام واختبار الأحمال.

-- 1) تنظيف الجلسات المنتهية يحذف الأجهزة الموثوقة التي انتهت أيضًا، ولم يكن للخدمة أن تحذفها، فيُلغى التنظيف كله.
GRANT DELETE ON identity.trusted_device TO edu_app;

-- 2) أقسام سجل التدقيق: سطر كُتب في شهر بلا قسم ينتظر في القسم الاحتياطي، ووجوده هناك يمنع إنشاء قسم شهره،
--    فيتوقف الإنشاء والحذف بعد 36 شهرًا معًا، كل يوم. الآن ينتقل كل سطر إلى قسم شهره، ولا يتغير منه شيء.
--    القسم الاحتياطي يُفصل أثناء النقل: وهو مفصول لا يحرسه قيد الإلحاق، ولا تُنسخ حركته إلى المزوّد الثاني (السطور هناك فعلًا).
CREATE OR REPLACE FUNCTION audit.maintain(p_today date) RETURNS TABLE (change text, partition_name text)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
    v_month  date;
    v_name   text;
    v_from   timestamptz;
    v_until  timestamptz;
    v_moved  bigint;
    v_kept   bigint;
    v_late   date[];
    v_old    record;
BEGIN
    IF p_today > (now() AT TIME ZONE 'Asia/Riyadh')::date THEN
        RAISE EXCEPTION 'the audit log is never cut ahead of time';
    END IF;
    v_until := ((date_trunc('month', p_today) + interval '4 months')::date || ' 00:00:00+00')::timestamptz;
    IF EXISTS (SELECT 1 FROM audit.event_default WHERE occurred_at < v_until) THEN
        ALTER TABLE audit.event DETACH PARTITION audit.event_default;
        v_late := ARRAY(SELECT DISTINCT date_trunc('month', occurred_at AT TIME ZONE 'UTC')::date FROM audit.event_default WHERE occurred_at < v_until);
    END IF;
    FOR v_month IN SELECT (date_trunc('month', p_today) + make_interval(months => n))::date FROM generate_series(0, 3) n UNION SELECT unnest(v_late) ORDER BY 1 LOOP
        v_name := 'event_' || to_char(v_month, 'YYYY_MM');
        IF to_regclass('audit.' || v_name) IS NULL THEN
            v_from := (v_month || ' 00:00:00+00')::timestamptz;
            v_until := ((v_month + interval '1 month')::date || ' 00:00:00+00')::timestamptz;
            IF v_month = ANY (v_late) THEN
                EXECUTE format('CREATE TABLE audit.%I (LIKE audit.event INCLUDING ALL)', v_name);
                EXECUTE format('INSERT INTO audit.%I SELECT * FROM audit.event_default WHERE occurred_at >= $1 AND occurred_at < $2', v_name) USING v_from, v_until;
                GET DIAGNOSTICS v_moved = ROW_COUNT;
                DELETE FROM audit.event_default WHERE occurred_at >= v_from AND occurred_at < v_until;
                GET DIAGNOSTICS v_kept = ROW_COUNT;
                IF v_moved <> v_kept THEN
                    RAISE EXCEPTION 'the audit log keeps every line: % copied, % taken out', v_moved, v_kept;
                END IF;
                EXECUTE format('ALTER TABLE audit.event ATTACH PARTITION audit.%I FOR VALUES FROM (%L) TO (%L)', v_name, v_from, v_until);
                change := 'filled';
            ELSE
                EXECUTE format('CREATE TABLE audit.%I PARTITION OF audit.event FOR VALUES FROM (%L) TO (%L)', v_name, v_from, v_until);
                change := 'created';
            END IF;
            EXECUTE format('REVOKE ALL ON audit.%I FROM edu_app, edu_ops', v_name);
            partition_name := v_name; RETURN NEXT;
        END IF;
    END LOOP;
    IF v_late IS NOT NULL THEN
        ALTER TABLE audit.event ATTACH PARTITION audit.event_default DEFAULT;
    END IF;
    FOR v_old IN SELECT c.relname FROM pg_inherits i JOIN pg_class c ON c.oid = i.inhrelid
            WHERE i.inhparent = 'audit.event'::regclass AND c.relname ~ '^event_\d{4}_\d{2}$'
              AND to_date(substr(c.relname, 7), 'YYYY_MM') + interval '1 month' <= date_trunc('month', p_today) - interval '36 months' LOOP
        EXECUTE format('DROP TABLE audit.%I', v_old.relname);
        change := 'dropped'; partition_name := v_old.relname; RETURN NEXT;
    END LOOP;
END $$;
