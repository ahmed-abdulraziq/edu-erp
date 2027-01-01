-- المرحلة 8 من 1ب: حساب الأسرة التي لها أبناء في فرعين، كما يراه موظف فرع واحد.
-- الحساب والفاتورة واحدان لولي الأمر، فيراهما كاملين، ولا يرى اسم الابن الذي في الفرع الآخر ولا رقمه.

-- ما طُبع على الفاتورة يحفظ أسماء كل طلابها. من ليس من طلاب الفرع يُستبدل اسمه.
CREATE FUNCTION fees.hide_other_campuses(p_snapshot jsonb) RETURNS jsonb LANGUAGE sql STABLE AS $$
    SELECT jsonb_set(p_snapshot, '{students}', coalesce((
        SELECT jsonb_agg(CASE WHEN s.id IS NOT NULL THEN c.entry
                              ELSE jsonb_build_object('id', c.entry->'id', 'name', jsonb_build_object('ar', 'طالب في فرع آخر', 'en', 'Student at another campus'), 'number', '', 'hidden', true) END ORDER BY c.position)
        FROM jsonb_array_elements(p_snapshot->'students') WITH ORDINALITY AS c (entry, position) LEFT JOIN student.student s ON s.id = (c.entry->>'id')::uuid), '[]'))
$$;

-- الاسم الذي تقرؤه الشاشات. منفصلة عن سابقتها ليدمجها المخطِّط في الاستعلام: من يرى المدرسة كلها لا يدفع شيئًا.
CREATE FUNCTION fees.shown(p_snapshot jsonb) RETURNS jsonb LANGUAGE sql STABLE AS $$
    SELECT CASE WHEN platform.current_campuses() IS NULL THEN p_snapshot ELSE fees.hide_other_campuses(p_snapshot) END
$$;

-- ترتيب الإخوة على الأسرة كلها: فاتورة يصدرها فرع تأخذ خصم الثاني ولو كان الأول في فرع آخر. لا تعيد اسمًا ولا هوية.
CREATE FUNCTION student.sibling_ranks() RETURNS TABLE (guardian_person_id uuid, student_id uuid, sibling_rank integer)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = '' ROWS 3000 AS $$
    SELECT r.guardian_person_id, r.student_id, r.sibling_rank::int FROM student.v_sibling_rank r WHERE r.tenant_id = platform.current_tenant()
$$;

-- ولطالب واحد: على أسرته وحدها لا على المدرسة كلها. MATERIALIZED كي تُحسب كل خطوة مرة واحدة أيًا كانت إحصاءات القاعدة.
CREATE FUNCTION student.sibling_rank(p_student uuid, p_guardian uuid) RETURNS integer LANGUAGE sql STABLE SECURITY DEFINER SET search_path = '' AS $$
    WITH family AS MATERIALIZED (
        SELECT DISTINCT g.tenant_id, g.student_id FROM student.guardian_link g
        WHERE g.tenant_id = platform.current_tenant() AND g.guardian_person_id = p_guardian AND g.is_financially_responsible AND g.valid_to IS NULL
    ), ranked AS MATERIALIZED (
        SELECT f.student_id, rank() OVER (ORDER BY gr.grade_order DESC, s.birth_date, s.id) AS sibling_rank
        FROM family f JOIN student.student s ON s.tenant_id = f.tenant_id AND s.id = f.student_id
        JOIN student.enrollment e ON e.tenant_id = s.tenant_id AND e.student_id = s.id AND e.ended_on IS NULL
        JOIN academic.academic_year y ON y.tenant_id = e.tenant_id AND y.id = e.academic_year_id AND y.status = 'open'
        JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id AND p.valid_to IS NULL
        JOIN academic.grade gr ON gr.tenant_id = p.tenant_id AND gr.id = p.grade_id
    )
    SELECT r.sibling_rank::int FROM ranked r WHERE r.student_id = p_student
$$;

REVOKE ALL ON FUNCTION student.sibling_ranks(), student.sibling_rank(uuid, uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION student.sibling_ranks(), student.sibling_rank(uuid, uuid), fees.hide_other_campuses(jsonb), fees.shown(jsonb) TO edu_app;

-- صف شعبة في فرع آخر: من انتقل إلى هذا الفرع يبقى حضوره القديم محسوبًا في صفه، وإن لم تُرَ شعبته السابقة.
CREATE FUNCTION academic.grade_of_section(p_section uuid) RETURNS uuid LANGUAGE sql STABLE SECURITY DEFINER SET search_path = '' AS $$
    SELECT s.grade_id FROM academic.section s WHERE s.tenant_id = platform.current_tenant() AND s.id = p_section
$$;
REVOKE ALL ON FUNCTION academic.grade_of_section(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION academic.grade_of_section(uuid) TO edu_app;
