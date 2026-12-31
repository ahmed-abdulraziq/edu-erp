-- المرحلة 9 من 1ب: ما يعرف به البشر السجل في سطر التدقيق: رقم الطالب ورقم الفاتورة، لا معرّف داخلي.
-- الأرقام وحدها، ولا أسماء: السطر يبقى ثلاث سنوات بعد حذف صاحبه. يستدعيها AuditTrail في معاملة العمل نفسها.
CREATE FUNCTION platform.audit_label(p_type text, p_id text) RETURNS text LANGUAGE plpgsql STABLE SET search_path = pg_catalog, pg_temp AS $$
DECLARE
    v_id uuid;
BEGIN
    IF p_id !~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' THEN
        RETURN NULL;
    END IF;
    v_id := p_id::uuid;
    RETURN CASE p_type
        WHEN 'student' THEN (SELECT s.student_number FROM student.student s WHERE s.id = v_id)
        WHEN 'student.student' THEN (SELECT s.student_number FROM student.student s WHERE s.id = v_id)
        WHEN 'students' THEN (SELECT s.student_number FROM student.student s WHERE s.id = v_id) -- باب الطلاب، فتحه موظف المجموعة على طالب بعينه
        WHEN 'invoice' THEN (SELECT i.number FROM fees.invoice i WHERE i.id = v_id)
        WHEN 'credit_note' THEN (SELECT n.number FROM fees.credit_note n WHERE n.id = v_id)
        WHEN 'payment' THEN (SELECT p.receipt_number FROM fees.payment p WHERE p.id = v_id)
        WHEN 'refund' THEN (SELECT r.number FROM fees.refund r WHERE r.id = v_id)
        WHEN 'document' THEN (SELECT d.number FROM documents.document d WHERE d.id = v_id)
        WHEN 'admission.application' THEN (SELECT a.number FROM admission.application a WHERE a.id = v_id)
        WHEN 'section' THEN (SELECT x.code FROM academic.section x WHERE x.id = v_id)
    END;
END $$;
