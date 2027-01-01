-- الشريحة 1أ، المرحلة 2: قراءة الاستخدام اليومية من المنتجات (reportUsage في عقد النواة).
-- commerce.usage_snapshot مغلق على دور التطبيق عمدًا (V0012): فوترة المنصة لا يقرؤها طلب مدرسة.
-- هذه الدالة تفتح كتابة قراءة واحدة لمستأجر المعاملة وحده، ولا تكشف شيئًا. إعادة الإرسال لليوم نفسه تستبدل.
CREATE FUNCTION commerce.report_usage(p_metric commerce.usage_metric, p_measured_on date, p_value numeric, p_product identity.product_code)
RETURNS boolean
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE v_tenant uuid := platform.current_tenant();
BEGIN
    IF v_tenant IS NULL OR NOT EXISTS (SELECT 1 FROM org.tenant WHERE id = v_tenant) THEN
        RETURN false;
    END IF;
    INSERT INTO commerce.usage_snapshot (tenant_id, metric, measured_on, value, reported_by)
    VALUES (v_tenant, p_metric, p_measured_on, p_value, p_product)
    ON CONFLICT (tenant_id, metric, measured_on)
        DO UPDATE SET value = EXCLUDED.value, reported_by = EXCLUDED.reported_by, received_at = now();
    RETURN true;
END $$;
REVOKE ALL ON FUNCTION commerce.report_usage(commerce.usage_metric, date, numeric, identity.product_code) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION commerce.report_usage(commerce.usage_metric, date, numeric, identity.product_code) TO edu_app;
