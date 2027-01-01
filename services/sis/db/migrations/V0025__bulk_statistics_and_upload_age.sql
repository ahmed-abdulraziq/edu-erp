-- الشريحة 1أ، المرحلة 7: إحصاءات القاعدة بعد الكتابات الكبيرة (وجده اختبار الأحمال).
--
-- مدرسة تستورد 3,000 طالب أو تُصدر قسطًا لهم لا تعرفها إحصاءات القاعدة حتى يمر التحليل الآلي، وهو ينتظر أن يتغير عُشر
-- الجدول كله: مع مئة مدرسة قد لا يأتي أيامًا. وحتى يأتي يقدّر المخطِّط المدرسة بصف واحد، فيختار حلقات متداخلة على
-- آلاف الصفوف: قائمة الطلاب ثوانٍ بدل أجزاء من الثانية. الدالة تحلّل جداول العمل الكبير في معاملته نفسها، قبل
-- اعتمادها، فأول من يفتح شاشة بعدها يجد إحصاءات صحيحة. وهي SECURITY DEFINER لأن التحليل لمالك الجدول وحده.
CREATE FUNCTION platform.refresh_statistics(p_area text) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog AS $$
BEGIN
    IF p_area = 'students' THEN
        ANALYZE student.student, student.guardian_link, student.enrollment, student.placement, student.status_history, academic.section;
    ELSIF p_area = 'billing' THEN
        ANALYZE fees.invoice, fees.invoice_line, fees.billed_installment, fees.invoice_link, fees.guardian_message, fees.guardian_balance, einvoice.zatca_document;
    ELSE
        RAISE EXCEPTION 'unknown area %', p_area;
    END IF;
END $$;
REVOKE ALL ON FUNCTION platform.refresh_statistics(text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION platform.refresh_statistics(text) TO edu_app;

-- وما ينمو بالتدريج (حضور، ودفعات، وأحداث) يُحلَّل بعد تغيّر 2% لا 10%.
DO $$
DECLARE t text;
BEGIN
    FOREACH t IN ARRAY ARRAY['student.student', 'student.guardian_link', 'student.enrollment', 'student.placement', 'attendance.session', 'attendance.entry',
        'attendance.notice', 'fees.invoice', 'fees.invoice_line', 'fees.payment', 'fees.allocation', 'fees.guardian_balance', 'fees.guardian_message',
        'einvoice.zatca_document', 'ref.profile', 'ref.person', 'platform.outbox', 'platform.inbox'] LOOP
        EXECUTE format('ALTER TABLE %s SET (autovacuum_analyze_scale_factor = 0.02, autovacuum_analyze_threshold = 500)', t);
    END LOOP;
END $$;

-- عمر أقدم مستند لم يُبلَّغ، لكل المدارس معًا: مقياس تنبيه «99% خلال ساعة». لا يعيد إلا رقمًا.
CREATE FUNCTION einvoice.oldest_waiting_seconds() RETURNS double precision
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT coalesce(extract(epoch FROM now() - min(coalesce(i.issued_at, c.issued_at))), 0)::double precision
    FROM einvoice.zatca_document d
    LEFT JOIN fees.invoice i ON i.tenant_id = d.tenant_id AND i.id = d.invoice_id
    LEFT JOIN fees.credit_note c ON c.tenant_id = d.tenant_id AND c.id = d.credit_note_id
    WHERE d.status = 'pending'
$$;
REVOKE ALL ON FUNCTION einvoice.oldest_waiting_seconds() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION einvoice.oldest_waiting_seconds() TO edu_app;
