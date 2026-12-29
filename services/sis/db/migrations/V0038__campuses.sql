-- المرحلة 8 من 1ب: فروع المدرسة بأسمائها (نسخة مرجعية من النواة)، وما يحتاج رؤية المدرسة كلها من عمل موظف الفرع.
CREATE TABLE ref.campus (
    tenant_id  uuid     NOT NULL,
    id         uuid     NOT NULL,             -- org_unit في النواة
    code       text     NOT NULL,
    name       jsonb    NOT NULL,
    sort_order smallint NOT NULL,
    PRIMARY KEY (tenant_id, id)
);
ALTER TABLE ref.campus ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON ref.campus USING (tenant_id = platform.current_tenant());
GRANT SELECT, INSERT, UPDATE, DELETE ON ref.campus TO edu_app;

-- هوية مسجَّلة في المدرسة، ولو في فرع لا يراه السائل: يُرفض التسجيل قبل أن يُنشأ له ملف في النواة. نعم أو لا، بلا اسم ولا فرع.
CREATE FUNCTION student.id_taken(p_type text, p_number text) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = '' AS $$
    SELECT EXISTS (SELECT 1 FROM student.student s WHERE s.tenant_id = platform.current_tenant() AND s.id_type = p_type AND s.id_number = p_number)
$$;
-- رقم الخزينة ثابت للموظف وفريد في المدرسة كلها
CREATE FUNCTION fees.next_till(p_cashier uuid) RETURNS integer LANGUAGE sql VOLATILE SECURITY DEFINER SET search_path = '' AS $$
    SELECT coalesce((SELECT max(till_number) FROM fees.cash_session WHERE tenant_id = platform.current_tenant() AND cashier_profile_id = p_cashier),
                    (SELECT coalesce(max(till_number), 0) + 1 FROM fees.cash_session WHERE tenant_id = platform.current_tenant()))::int
$$;
REVOKE ALL ON FUNCTION student.id_taken(text, text), fees.next_till(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION student.id_taken(text, text), fees.next_till(uuid) TO edu_app;

-- نقل طلب قبول إلى فرع آخر خطوة في مساره
ALTER TABLE admission.step DROP CONSTRAINT step_kind_check;
ALTER TABLE admission.step ADD CONSTRAINT step_kind_check
    CHECK (kind IN ('submitted', 'resubmitted', 'returned', 'meeting', 'attended', 'absent', 'waitlisted', 'accepted', 'confirmed', 'declined', 'withdrawn', 'registered', 'campus'));
