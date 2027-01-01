-- النسخة الحية لدى المزوّد الثاني (docs/launch-readiness-ar.md، القسم 6؛ وscripts/region-copy.sh).

-- أرقام فواتيرنا التي تُركت عمدًا بعد فقدان المنطقة: قد تكون صدرت في الدقائق المفقودة
ALTER TABLE commerce.document_series ADD COLUMN skipped int8multirange NOT NULL DEFAULT '{}';

-- مرة واحدة، بعد أن تصير النسخة هي الأصل وقبل تشغيل الخدمات. يستدعيها دور الترحيل وحده
CREATE FUNCTION platform.after_region_loss(p_republish interval DEFAULT interval '1 day') RETURNS TABLE (step text, changed bigint)
LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE
    v_column record;
    v_last   bigint;
BEGIN
    -- العدادات الداخلية لا تنتقل بالنسخ المنطقي
    step := 'sequences'; changed := 0;
    FOR v_column IN SELECT s.oid::regclass AS name, d.refobjid::regclass AS of, a.attname FROM pg_class s
            JOIN pg_depend d ON d.objid = s.oid AND d.classid = 'pg_class'::regclass AND d.deptype IN ('a', 'i') AND d.refobjsubid > 0
            JOIN pg_attribute a ON a.attrelid = d.refobjid AND a.attnum = d.refobjsubid WHERE s.relkind = 'S' LOOP
        EXECUTE format('SELECT coalesce(max(%I), 0) FROM %s', v_column.attname, v_column.of) INTO v_last;
        PERFORM setval(v_column.name, v_last + 1000);
        changed := changed + 1;
    END LOOP;
    RETURN NEXT;

    -- الترقيم يقفز إلى عشرة الآلاف التالية: أكبر من أي ما يصدر في ربع ساعة
    step := 'document_series';
    UPDATE commerce.document_series d SET next_number = n.next, skipped = d.skipped + int8multirange(int8range(d.next_number, n.next))
        FROM (SELECT code, fiscal_year, (next_number / 10000 + 1) * 10000 + 1 AS next FROM commerce.document_series) n
        WHERE n.code = d.code AND n.fiscal_year = d.fiscal_year AND d.fiscal_year >= extract(year FROM now())::int - 1;
    GET DIAGNOSTICS changed = ROW_COUNT;
    RETURN NEXT;

    -- الوسيط ضاع بما فيه، والقاعدتان قد تقفان عند لحظتين: تُنشر أحداث اليوم الأخير كلها ثانية، ومن عالج حدثًا يتجاهله
    step := 'outbox';
    UPDATE platform.outbox SET published_at = NULL
        WHERE published_at IS NOT NULL AND occurred_at > (SELECT max(occurred_at) FROM platform.outbox) - p_republish;
    GET DIAGNOSTICS changed = ROW_COUNT;
    RETURN NEXT;
END $$;
REVOKE ALL ON FUNCTION platform.after_region_loss(interval) FROM PUBLIC;
