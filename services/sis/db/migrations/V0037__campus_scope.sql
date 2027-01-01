-- المرحلة 8 من 1ب، الجزء الأول: قصر الموظف على فرع، تفرضه القاعدة لا كل شاشة على حدة.
--
-- الطلب المقصور على فروع يبدأ معاملته بدور edu_campus وبقائمة فروعه في app.campuses (TenantDataSource)، وعليه
-- سياسات RESTRICTIVE تُضاف إلى عزل المستأجر. من يرى المدرسة كلها، والوظائف الخلفية، يبقون على edu_app بلا أثر على
-- خططهم. وما لم تُضبط قائمة الفروع فلا يُرى شيء.

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'edu_campus') THEN
        BEGIN
            CREATE ROLE edu_campus NOLOGIN NOSUPERUSER NOBYPASSRLS IN ROLE edu_app;
        EXCEPTION WHEN duplicate_object OR unique_violation THEN NULL; -- قاعدتان في عنقود واحد تُرحَّلان معًا
        END;
    END IF;
    -- بلا وراثة: سياسات الفرع لا تسري على دور الخدمة إلا حين يتحول إليه صراحةً. محليًا وفي السحابة يمنحه أيضًا
    -- db/bootstrap وdb/cloud/beforeMigrate.sql.
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'edu_sis_app') AND NOT pg_has_role('edu_sis_app', 'edu_campus', 'SET') THEN
        GRANT edu_campus TO edu_sis_app WITH INHERIT FALSE, SET TRUE;
    END IF;
END $$;

CREATE FUNCTION platform.current_campuses() RETURNS uuid[] LANGUAGE sql STABLE PARALLEL SAFE AS $$
    SELECT string_to_array(nullif(current_setting('app.campuses', true), ''), ',')::uuid[]
$$;
CREATE FUNCTION platform.current_profile() RETURNS uuid LANGUAGE sql STABLE PARALLEL SAFE AS $$
    SELECT nullif(current_setting('app.profile_id', true), '')::uuid
$$;
GRANT EXECUTE ON FUNCTION platform.current_campuses(), platform.current_profile() TO edu_app;

-- ---------------------------------------------------------------------
-- فرع الطالب الحالي: عمود على ملفه تتبعه القاعدة من آخر توزيع له، فتقرأه السياسة مباشرة.
-- سجل الطالب كله لفرعه الحالي، ولو درس قبله في فرع آخر: كشف درجاته وحضوره لا ينقصان بانتقاله.
-- ---------------------------------------------------------------------
ALTER TABLE student.student ADD COLUMN campus_unit_id uuid;
COMMENT ON COLUMN student.student.campus_unit_id IS 'الفرع الحالي، من آخر توزيع. فارغ: مدرسة بلا فروع، أو طالب لم يُوزَّع بعد.';

CREATE FUNCTION student.follow_campus() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
BEGIN
    UPDATE student.student s SET campus_unit_id = c.campus_unit_id
    FROM (SELECT DISTINCT ON (e.tenant_id, e.student_id) e.tenant_id, e.student_id, p.campus_unit_id
          FROM (SELECT DISTINCT n.tenant_id, n.student_id FROM changed x JOIN student.enrollment n ON n.tenant_id = x.tenant_id AND n.id = x.enrollment_id) t
          JOIN student.enrollment e ON e.tenant_id = t.tenant_id AND e.student_id = t.student_id
          JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id
          ORDER BY e.tenant_id, e.student_id, p.valid_from DESC) c
    WHERE s.tenant_id = c.tenant_id AND s.id = c.student_id AND s.campus_unit_id IS DISTINCT FROM c.campus_unit_id;
    RETURN NULL;
END $$;
CREATE TRIGGER follow_campus_new AFTER INSERT ON student.placement REFERENCING NEW TABLE AS changed FOR EACH STATEMENT EXECUTE FUNCTION student.follow_campus();
CREATE TRIGGER follow_campus_moved AFTER UPDATE ON student.placement REFERENCING NEW TABLE AS changed FOR EACH STATEMENT EXECUTE FUNCTION student.follow_campus();

-- شعبة انتقلت إلى فرع آخر: ينتقل معها طلابها الحاليون
CREATE FUNCTION student.follow_section() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
BEGIN
    UPDATE student.placement p SET campus_unit_id = NEW.campus_unit_id
        WHERE p.tenant_id = NEW.tenant_id AND p.section_id = NEW.id AND p.valid_to IS NULL AND p.campus_unit_id IS DISTINCT FROM NEW.campus_unit_id;
    RETURN NULL;
END $$;
CREATE TRIGGER follow_section AFTER UPDATE OF campus_unit_id ON academic.section FOR EACH ROW WHEN (OLD.campus_unit_id IS DISTINCT FROM NEW.campus_unit_id)
    EXECUTE FUNCTION student.follow_section();

UPDATE student.placement p SET campus_unit_id = s.campus_unit_id FROM academic.section s
    WHERE s.tenant_id = p.tenant_id AND s.id = p.section_id AND p.valid_to IS NULL AND p.campus_unit_id IS DISTINCT FROM s.campus_unit_id;
UPDATE student.student s SET campus_unit_id = c.campus_unit_id
    FROM (SELECT DISTINCT ON (e.tenant_id, e.student_id) e.tenant_id, e.student_id, p.campus_unit_id
          FROM student.enrollment e JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id
          ORDER BY e.tenant_id, e.student_id, p.valid_from DESC) c
    WHERE s.tenant_id = c.tenant_id AND s.id = c.student_id AND s.campus_unit_id IS DISTINCT FROM c.campus_unit_id;
CREATE INDEX student_campus ON student.student (tenant_id, campus_unit_id) WHERE campus_unit_id IS NOT NULL;

-- ---------------------------------------------------------------------
-- ما لا صف يدل على فرعه يحمل فروع من كتبه، تُكتب وحدها. فارغ: كتبه من يرى المدرسة كلها.
-- ---------------------------------------------------------------------
ALTER TABLE fees.cash_session ADD COLUMN campus_unit_ids uuid[] DEFAULT platform.current_campuses();
ALTER TABLE documents.batch ADD COLUMN campus_unit_ids uuid[] DEFAULT platform.current_campuses();
ALTER TABLE comms.broadcast ADD COLUMN campus_unit_ids uuid[] DEFAULT platform.current_campuses();

-- القبول: يختار ولي الأمر الفرع، ولكل فرع مقاعده
ALTER TABLE admission.application ADD COLUMN campus_unit_id uuid;
CREATE INDEX application_campus ON admission.application (tenant_id, campus_unit_id) WHERE campus_unit_id IS NOT NULL;
ALTER TABLE admission.deletion ADD COLUMN campus_unit_id uuid;
ALTER TABLE admission.seats ADD COLUMN campus_unit_id uuid;
ALTER TABLE admission.seats DROP CONSTRAINT seats_pkey;
CREATE UNIQUE INDEX seats_one ON admission.seats (tenant_id, academic_year_id, grade_id, gender, campus_unit_id) NULLS NOT DISTINCT;

-- ---------------------------------------------------------------------
-- السياسات. الطالب أصلها، ثم وليّ أمره، ثم الشعبة. كل جدول بيانات له سطر هنا أو سبب في اختبار القاعدة
-- (tests/EduErp.Database.Tests/CampusScopeTests.cs) لبقائه بلا سياسة.
-- ---------------------------------------------------------------------
CREATE POLICY campus_scope ON student.student AS RESTRICTIVE TO edu_campus USING (campus_unit_id = ANY (platform.current_campuses()));
CREATE POLICY campus_scope ON academic.section AS RESTRICTIVE TO edu_campus USING (campus_unit_id = ANY (platform.current_campuses()));

DO $$
DECLARE
    t text;
    student_rows text[] := ARRAY['student.enrollment', 'student.guardian_link', 'student.status_history', 'student.health_record', 'student.portal_account', 'student.rollover_exception',
        'attendance.entry', 'attendance.notice', 'assessment.conduct', 'assessment.correction', 'assessment.notice', 'assessment.prior_year', 'assessment.result', 'assessment.retake', 'assessment.score',
        'assessment.volunteer_work', 'documents.document', 'documents.request', 'documents.batch_item', 'fees.billed_installment'];
    -- حساب ولي الأمر واحد وفاتورته واحدة: من له ابن في الفرع يُرى حسابه كله، ولا يُرى اسم ابنه في الفرع الآخر
    guardian_rows text[] := ARRAY['fees.guardian_balance', 'fees.invoice', 'fees.checkout', 'fees.credit_refund', 'fees.guardian_message'];
    -- ما يُجمع للمدرسة كلها أو يُدار لها
    whole_school text[] := ARRAY['fees.issue_run', 'fees.reconciliation', 'fees.reconciliation_difference', 'fees.gateway_day', 'student.import_batch', 'student.import_row', 'student.rollover',
        'student.usage_report', 'lifecycle.export', 'lifecycle.deletion', 'lifecycle.deletion_file', 'family.member'];
BEGIN
    FOREACH t IN ARRAY student_rows LOOP
        EXECUTE format('CREATE POLICY campus_scope ON %s AS RESTRICTIVE TO edu_campus USING (EXISTS (SELECT 1 FROM student.student s WHERE s.id = student_id))', t);
    END LOOP;
    FOREACH t IN ARRAY guardian_rows LOOP
        EXECUTE format('CREATE POLICY campus_scope ON %s AS RESTRICTIVE TO edu_campus USING (EXISTS (SELECT 1 FROM student.guardian_link g WHERE g.guardian_profile_id = %s.guardian_profile_id))', t, t);
    END LOOP;
    FOREACH t IN ARRAY whole_school LOOP
        EXECUTE format('CREATE POLICY campus_scope ON %s AS RESTRICTIVE TO edu_campus USING (false)', t);
    END LOOP;
END $$;

CREATE POLICY campus_scope ON student.placement AS RESTRICTIVE TO edu_campus USING (EXISTS (SELECT 1 FROM student.enrollment e WHERE e.id = enrollment_id));
CREATE POLICY campus_scope ON fees.student_discount AS RESTRICTIVE TO edu_campus USING (EXISTS (SELECT 1 FROM student.enrollment e WHERE e.id = enrollment_id));

-- الشعبة لفرعها، ومعها شعبة درس فيها طالب انتقل إلى الفرع: بلا جلساتها ينقص حضوره ونتائجه
CREATE POLICY campus_scope ON attendance.session AS RESTRICTIVE TO edu_campus
    USING (EXISTS (SELECT 1 FROM academic.section c WHERE c.id = section_id) OR EXISTS (SELECT 1 FROM student.placement p WHERE p.section_id = attendance.session.section_id));
CREATE POLICY campus_scope ON assessment.sheet AS RESTRICTIVE TO edu_campus
    USING (EXISTS (SELECT 1 FROM academic.section c WHERE c.id = section_id) OR EXISTS (SELECT 1 FROM student.placement p WHERE p.section_id = assessment.sheet.section_id));
CREATE POLICY campus_scope ON assessment.release AS RESTRICTIVE TO edu_campus
    USING (EXISTS (SELECT 1 FROM academic.section c WHERE c.id = section_id) OR EXISTS (SELECT 1 FROM student.placement p WHERE p.section_id = assessment.release.section_id));
CREATE POLICY campus_scope ON academic.teaching_assignment AS RESTRICTIVE TO edu_campus USING (EXISTS (SELECT 1 FROM academic.section c WHERE c.id = section_id));
CREATE POLICY campus_scope ON attendance.reminder AS RESTRICTIVE TO edu_campus USING (EXISTS (SELECT 1 FROM academic.section c WHERE c.id = section_id));

-- الخزينة لفرع صاحبها. والدفعة تُرى مع خزينتها ولو انتقل ابن من دفعها، فلا ينقص مجموع خزينة أُقفلت
CREATE POLICY campus_scope ON fees.cash_session AS RESTRICTIVE TO edu_campus USING (campus_unit_ids <@ platform.current_campuses() OR cashier_profile_id = platform.current_profile());
CREATE POLICY campus_scope ON fees.payment AS RESTRICTIVE TO edu_campus
    USING (EXISTS (SELECT 1 FROM student.guardian_link g WHERE g.guardian_profile_id = fees.payment.guardian_profile_id) OR EXISTS (SELECT 1 FROM fees.cash_session c WHERE c.id = cash_session_id));
CREATE POLICY campus_scope ON fees.refund AS RESTRICTIVE TO edu_campus
    USING (EXISTS (SELECT 1 FROM student.guardian_link g WHERE g.guardian_profile_id = fees.refund.guardian_profile_id) OR EXISTS (SELECT 1 FROM fees.cash_session c WHERE c.id = cash_session_id));
CREATE POLICY campus_scope ON fees.invoice_line AS RESTRICTIVE TO edu_campus USING (EXISTS (SELECT 1 FROM fees.invoice i WHERE i.id = invoice_id));
CREATE POLICY campus_scope ON fees.invoice_link AS RESTRICTIVE TO edu_campus USING (EXISTS (SELECT 1 FROM fees.invoice i WHERE i.id = invoice_id));
CREATE POLICY campus_scope ON fees.credit_note AS RESTRICTIVE TO edu_campus USING (EXISTS (SELECT 1 FROM fees.invoice i WHERE i.id = invoice_id));
CREATE POLICY campus_scope ON fees.credit_note_line AS RESTRICTIVE TO edu_campus USING (EXISTS (SELECT 1 FROM fees.credit_note n WHERE n.id = credit_note_id));
CREATE POLICY campus_scope ON fees.document_correction AS RESTRICTIVE TO edu_campus
    USING (EXISTS (SELECT 1 FROM fees.invoice i WHERE i.id = invoice_id) OR EXISTS (SELECT 1 FROM fees.credit_note n WHERE n.id = credit_note_id));
CREATE POLICY campus_scope ON fees.allocation AS RESTRICTIVE TO edu_campus
    USING (EXISTS (SELECT 1 FROM fees.invoice i WHERE i.id = invoice_id) OR EXISTS (SELECT 1 FROM fees.payment p WHERE p.id = payment_id));

CREATE POLICY campus_scope ON documents.batch AS RESTRICTIVE TO edu_campus USING (campus_unit_ids <@ platform.current_campuses());
CREATE POLICY campus_scope ON documents.signatory AS RESTRICTIVE TO edu_campus USING (campus_unit_id IS NULL OR campus_unit_id = ANY (platform.current_campuses()));
CREATE POLICY campus_scope ON documents.check_count AS RESTRICTIVE TO edu_campus USING (EXISTS (SELECT 1 FROM documents.document d WHERE d.id = document_id));
CREATE POLICY campus_scope ON comms.broadcast AS RESTRICTIVE TO edu_campus USING (campus_unit_ids <@ platform.current_campuses());
-- المستلمون يُدرجون مع رسالتهم في أمر واحد، فلا تُرى الرسالة بعد عند فحص الصف الجديد
CREATE POLICY campus_scope ON comms.recipient AS RESTRICTIVE TO edu_campus USING (EXISTS (SELECT 1 FROM comms.broadcast b WHERE b.id = broadcast_id))
    WITH CHECK (true);
-- إعلان المدرسة كلها يراه الفرع ولا يكتبه
CREATE POLICY campus_scope ON comms.announcement AS RESTRICTIVE TO edu_campus
    USING (campus_unit_ids IS NULL OR campus_unit_ids && platform.current_campuses()) WITH CHECK (campus_unit_ids <@ platform.current_campuses());

CREATE POLICY campus_scope ON admission.application AS RESTRICTIVE TO edu_campus USING (campus_unit_id = ANY (platform.current_campuses()));
CREATE POLICY campus_scope ON admission.deletion AS RESTRICTIVE TO edu_campus USING (campus_unit_id = ANY (platform.current_campuses()));
CREATE POLICY campus_scope ON admission.seats AS RESTRICTIVE TO edu_campus USING (campus_unit_id = ANY (platform.current_campuses()));
CREATE POLICY campus_scope ON admission.attachment AS RESTRICTIVE TO edu_campus USING (EXISTS (SELECT 1 FROM admission.application a WHERE a.id = application_id));
CREATE POLICY campus_scope ON admission.meeting AS RESTRICTIVE TO edu_campus USING (EXISTS (SELECT 1 FROM admission.application a WHERE a.id = application_id));
CREATE POLICY campus_scope ON admission.step AS RESTRICTIVE TO edu_campus USING (EXISTS (SELECT 1 FROM admission.application a WHERE a.id = application_id));

-- حد التجربة للمدرسة كلها، أيًا كان من يسجّل
ALTER FUNCTION student.check_limit() SECURITY DEFINER;
ALTER FUNCTION student.check_limit() SET search_path = '';
