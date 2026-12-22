-- المرحلة 5 من الأساس: تدوير مفتاح الحقول الصحية.
-- مهمة التدوير تعمل لكل المدارس، وسياسات المستأجر تمنعها من رؤية صفوف غير مستأجرها.
-- هذه الدالة تعطيها مواضع الصفوف التي بمفتاح أقدم فقط (المستأجر والطالب)، لا محتواها؛
-- ثم تفتح معاملة بمستأجر كل صف لتعيد تشفيره.

CREATE FUNCTION student.health_records_to_rotate(p_current_version smallint, p_limit integer)
RETURNS TABLE (tenant_id uuid, student_id uuid)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT h.tenant_id, h.student_id
    FROM student.health_record h
    WHERE h.key_version <> p_current_version
    ORDER BY h.tenant_id, h.student_id
    LIMIT p_limit
$$;
REVOKE ALL ON FUNCTION student.health_records_to_rotate(smallint, integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION student.health_records_to_rotate(smallint, integer) TO edu_app;

-- الإصدار الافتراضي 1 كان يسمح بصف لا يذكر مفتاحه؛ التطبيق يكتبه دائمًا من الآن.
ALTER TABLE student.health_record ALTER COLUMN key_version DROP DEFAULT,
    ADD CONSTRAINT health_record_key_version_positive CHECK (key_version > 0);

COMMENT ON COLUMN student.health_record.allergies_enc IS
    'AES-256-GCM بمفتاح الإصدار key_version، مربوط بالمستأجر والطالب واسم الحقل. المفاتيح خارج القاعدة.';
