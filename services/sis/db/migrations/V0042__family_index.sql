-- المرحلة 8 من 1ب: فهرس العائلات (phase1-ar.md، القسم 5.1). ترتيب الإخوة عبر مدارس المجموعة التي وافقت.
-- لكل طالب مسجّل الآن سطر لكل ولي أمر مسؤول ماليًا: معرّفاته، وترتيب صفه، وشهر ميلاده. لا اسم ولا صف باسمه ولا مبلغ.
-- تكتبه القاعدة في معاملة التسجيل والتسكين والخروج وربط ولي الأمر نفسها، فلا يتأخر عنها ولا ينساه مسار كتابة جديد.
-- والمدرسة لا تقرؤه: تسأل عن ترتيب طلابها هي، بعد أن يُكتب سؤالها في التدقيق.

-- من خرج من المدرسة يخرج من الفهرس: لا سطر معطّل يبقى فيه
DROP VIEW family.v_sibling_rank;
ALTER TABLE family.member DROP COLUMN active;
CREATE INDEX member_guardian ON family.member (tenant_id, guardian_person_id);
CREATE INDEX member_school ON family.member (school_tenant_id);
REVOKE ALL ON family.member FROM edu_app;

CREATE VIEW family.v_sibling_rank WITH (security_invoker = true) AS
SELECT tenant_id AS group_tenant_id, guardian_person_id, school_tenant_id, student_id,
       rank() OVER (PARTITION BY tenant_id, guardian_person_id ORDER BY grade_order DESC, birth_month, student_id) AS sibling_rank
FROM family.member;

-- المجموعة التي تشاركها المدرسة فهرسها الآن. مدرسة في التجربة لا تدخله: طلابها قد يكونون للتجربة.
CREATE FUNCTION family.group_of(p_school uuid) RETURNS uuid LANGUAGE sql STABLE SECURITY DEFINER SET search_path = '' AS $$
    SELECT l.group_tenant_id FROM ref.group_link l
    WHERE l.school_tenant_id = p_school AND l.family_index_opt_in AND NOT lifecycle.on_trial(p_school)
      AND l.valid_from <= (now() AT TIME ZONE 'Asia/Riyadh')::date AND (l.valid_to IS NULL OR l.valid_to > (now() AT TIME ZONE 'Asia/Riyadh')::date)
    ORDER BY l.valid_from DESC LIMIT 1
$$;

-- p_students فارغ: المدرسة كلها، حين توافق أو تتراجع أو تغادر أو يُفتح عام.
-- القفل: من يكتب طالبًا يمسكه مشتركًا، والمدرسة كلها تمسكه وحدها، فلا يفوتها طالب يُسجَّل في اللحظة نفسها.
-- وقفل الطالب يرتب تعديلين متزامنين عليه، فيكتب آخرهما ما يراه بعد أولهما.
CREATE FUNCTION family.sync(p_school uuid, p_students uuid[]) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
    v_group uuid;
BEGIN
    IF p_students IS NULL THEN
        PERFORM pg_advisory_xact_lock(hashtextextended('family:' || p_school::text, 0));
    ELSE
        PERFORM pg_advisory_xact_lock_shared(hashtextextended('family:' || p_school::text, 0));
    END IF;
    v_group := family.group_of(p_school);
    IF p_students IS NULL THEN
        DELETE FROM family.member m WHERE m.school_tenant_id = p_school AND m.tenant_id IS DISTINCT FROM v_group;
    END IF;
    IF v_group IS NULL THEN
        RETURN;
    END IF;
    IF p_students IS NOT NULL THEN
        PERFORM 1 FROM student.student s WHERE s.tenant_id = p_school AND s.id = ANY (p_students) ORDER BY s.id FOR NO KEY UPDATE;
    END IF;

    WITH enrolled AS MATERIALIZED (
        SELECT DISTINCT s.id AS student_id, g.guardian_person_id, gr.grade_order, date_trunc('month', s.birth_date)::date AS birth_month
        FROM student.enrollment e
        JOIN academic.academic_year y ON y.tenant_id = e.tenant_id AND y.id = e.academic_year_id AND y.status = 'open'
        JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id AND p.valid_to IS NULL
        JOIN academic.grade gr ON gr.tenant_id = p.tenant_id AND gr.id = p.grade_id
        JOIN student.student s ON s.tenant_id = e.tenant_id AND s.id = e.student_id
        JOIN student.guardian_link g ON g.tenant_id = s.tenant_id AND g.student_id = s.id AND g.is_financially_responsible AND g.valid_to IS NULL
        WHERE e.tenant_id = p_school AND e.ended_on IS NULL AND (p_students IS NULL OR e.student_id = ANY (p_students))
    ), gone AS (
        DELETE FROM family.member m WHERE m.tenant_id = v_group AND m.school_tenant_id = p_school AND (p_students IS NULL OR m.student_id = ANY (p_students))
            AND NOT EXISTS (SELECT 1 FROM enrolled n WHERE n.student_id = m.student_id AND n.guardian_person_id = m.guardian_person_id)
    )
    INSERT INTO family.member AS m (tenant_id, school_tenant_id, student_id, guardian_person_id, grade_order, birth_month)
    SELECT v_group, p_school, n.student_id, n.guardian_person_id, n.grade_order, n.birth_month FROM enrolled n
    ON CONFLICT (tenant_id, school_tenant_id, student_id, guardian_person_id) DO UPDATE SET grade_order = EXCLUDED.grade_order, birth_month = EXCLUDED.birth_month, updated_at = now()
        WHERE (m.grade_order, m.birth_month) IS DISTINCT FROM (EXCLUDED.grade_order, EXCLUDED.birth_month);
END $$;

-- ---------------------------------------------------------------------
-- ما يغيّر الفهرس
-- ---------------------------------------------------------------------
CREATE FUNCTION family.follow_students() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
    v record;
BEGIN
    FOR v IN SELECT c.tenant_id, array_agg(DISTINCT c.student_id) AS students FROM changed c GROUP BY c.tenant_id LOOP
        CONTINUE WHEN current_setting('app.purge_tenant', true) = v.tenant_id::text; -- المدرسة كلها تُحذف
        PERFORM family.sync(v.tenant_id, v.students);
    END LOOP;
    RETURN NULL;
END $$;
CREATE FUNCTION family.follow_placements() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
    v record;
BEGIN
    FOR v IN SELECT e.tenant_id, array_agg(DISTINCT e.student_id) AS students FROM changed c JOIN student.enrollment e ON e.tenant_id = c.tenant_id AND e.id = c.enrollment_id GROUP BY e.tenant_id LOOP
        PERFORM family.sync(v.tenant_id, v.students);
    END LOOP;
    RETURN NULL;
END $$;
-- صف واحد: تاريخ ميلاد عُدّل
CREATE FUNCTION family.follow_student() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
BEGIN
    PERFORM family.sync(NEW.tenant_id, ARRAY[NEW.id]);
    RETURN NULL;
END $$;
-- المدرسة كلها. اسم عمود المدرسة يختلف بين الجداول.
CREATE FUNCTION family.follow_school() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
BEGIN
    PERFORM family.sync((to_jsonb(NEW) ->> TG_ARGV[0])::uuid, NULL);
    RETURN NULL;
END $$;

CREATE TRIGGER family_link_new AFTER INSERT ON student.guardian_link REFERENCING NEW TABLE AS changed FOR EACH STATEMENT EXECUTE FUNCTION family.follow_students();
CREATE TRIGGER family_link_changed AFTER UPDATE ON student.guardian_link REFERENCING NEW TABLE AS changed FOR EACH STATEMENT EXECUTE FUNCTION family.follow_students();
CREATE TRIGGER family_link_removed AFTER DELETE ON student.guardian_link REFERENCING OLD TABLE AS changed FOR EACH STATEMENT EXECUTE FUNCTION family.follow_students();
CREATE TRIGGER family_enrollment_changed AFTER UPDATE ON student.enrollment REFERENCING NEW TABLE AS changed FOR EACH STATEMENT EXECUTE FUNCTION family.follow_students();
CREATE TRIGGER family_placement_new AFTER INSERT ON student.placement REFERENCING NEW TABLE AS changed FOR EACH STATEMENT EXECUTE FUNCTION family.follow_placements();
CREATE TRIGGER family_placement_changed AFTER UPDATE ON student.placement REFERENCING NEW TABLE AS changed FOR EACH STATEMENT EXECUTE FUNCTION family.follow_placements();
CREATE TRIGGER family_birth_date AFTER UPDATE OF birth_date ON student.student FOR EACH ROW WHEN (OLD.birth_date IS DISTINCT FROM NEW.birth_date) EXECUTE FUNCTION family.follow_student();
CREATE TRIGGER family_year AFTER UPDATE OF status ON academic.academic_year FOR EACH ROW WHEN (OLD.status IS DISTINCT FROM NEW.status) EXECUTE FUNCTION family.follow_school('tenant_id');
CREATE TRIGGER family_grade AFTER UPDATE OF grade_order ON academic.grade FOR EACH ROW WHEN (OLD.grade_order IS DISTINCT FROM NEW.grade_order) EXECUTE FUNCTION family.follow_school('tenant_id');
CREATE TRIGGER family_shared AFTER INSERT OR UPDATE ON ref.group_link FOR EACH ROW EXECUTE FUNCTION family.follow_school('school_tenant_id');
CREATE TRIGGER family_trial_over AFTER UPDATE OF cleared_at ON lifecycle.trial FOR EACH ROW WHEN (OLD.cleared_at IS NULL AND NEW.cleared_at IS NOT NULL) EXECUTE FUNCTION family.follow_school('tenant_id');

SELECT family.sync(l.school_tenant_id, NULL) FROM ref.group_link l WHERE l.family_index_opt_in;

-- ---------------------------------------------------------------------
-- السؤال. الدالتان الموجودتان تجيبان من الفهرس لمن هو فيه، ولمن ليس فيه من مدرسته وحدها كما كانتا.
-- ---------------------------------------------------------------------
-- تفتح السؤال لهذه المعاملة، وتعيد المجموعة إن كانت المدرسة في فهرسها. first: يُكتب سطر التدقيق مرة لكل معاملة.
-- الجواب محفوظ للمعاملة كلها: مدرسة وافقت بعد السؤال بلحظة لا يتغير ترتيب من يُقرأ الآن في منتصفه.
CREATE FUNCTION family.ask(OUT group_tenant_id uuid, OUT first boolean) LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
BEGIN
    group_tenant_id := family.group_of(platform.current_tenant());
    first := group_tenant_id IS NOT NULL AND coalesce(current_setting('app.family_asked', true), '') <> group_tenant_id::text;
    PERFORM set_config('app.family_asked', coalesce(group_tenant_id::text, 'own school'), true);
END $$;

-- سؤال بلا سطر تدقيق خطأ في البرنامج، فلا يُجاب
CREATE FUNCTION family.answering() RETURNS uuid LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = '' AS $$
DECLARE
    v_group uuid := family.group_of(platform.current_tenant());
    v_asked text := coalesce(current_setting('app.family_asked', true), '');
BEGIN
    IF v_group IS NOT NULL AND v_asked = '' THEN
        RAISE EXCEPTION 'the family index was asked without an audit line (family.ask)';
    END IF;
    RETURN CASE WHEN v_group::text = v_asked THEN v_group END;
END $$;

CREATE OR REPLACE FUNCTION student.sibling_ranks() RETURNS TABLE (guardian_person_id uuid, student_id uuid, sibling_rank integer)
LANGUAGE plpgsql STABLE SECURITY DEFINER ROWS 3000 SET search_path = '' AS $$
DECLARE
    v_group uuid := family.answering();
BEGIN
    IF v_group IS NULL THEN
        RETURN QUERY SELECT r.guardian_person_id, r.student_id, r.sibling_rank::int FROM student.v_sibling_rank r WHERE r.tenant_id = platform.current_tenant();
    ELSE
        RETURN QUERY SELECT r.guardian_person_id, r.student_id, r.sibling_rank::int FROM family.v_sibling_rank r
            WHERE r.group_tenant_id = v_group AND r.school_tenant_id = platform.current_tenant();
    END IF;
END $$;

CREATE OR REPLACE FUNCTION student.sibling_rank(p_student uuid, p_guardian uuid) RETURNS integer LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = '' AS $$
DECLARE
    v_group uuid := family.answering();
BEGIN
    IF v_group IS NOT NULL THEN
        RETURN (SELECT r.sibling_rank::int FROM family.v_sibling_rank r
                WHERE r.group_tenant_id = v_group AND r.guardian_person_id = p_guardian AND r.school_tenant_id = platform.current_tenant() AND r.student_id = p_student);
    END IF;
    RETURN (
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
        SELECT r.sibling_rank::int FROM ranked r WHERE r.student_id = p_student);
END $$;

REVOKE ALL ON ALL FUNCTIONS IN SCHEMA family FROM PUBLIC;
GRANT USAGE ON SCHEMA family TO edu_app;
GRANT EXECUTE ON FUNCTION family.ask() TO edu_app;
