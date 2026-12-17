\set ON_ERROR_STOP 1
SET client_min_messages = warning;
CREATE OR REPLACE FUNCTION pg_temp.expect_fail(label text, stmt text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  BEGIN EXECUTE stmt;
  EXCEPTION WHEN others THEN RAISE NOTICE 'PASS (rejected) %: %', label, SQLERRM; RETURN; END;
  RAISE EXCEPTION 'FAIL: % was accepted', label;
END $$;
SET client_min_messages = notice;
INSERT INTO org.tenant_policy (tenant_id) VALUES ('00000000-0000-0000-0000-0000000001b1');
SELECT 'default min grade', student_login_min_grade FROM org.tenant_policy;
SELECT pg_temp.expect_fail('min grade out of range', $q$INSERT INTO org.tenant_policy VALUES ('00000000-0000-0000-0000-0000000001b2', 20)$q$);
-- قالب في مستأجر المجموعة ونسخة في المدرسة ب
INSERT INTO identity.role (id, tenant_id, product, code, name, allowed_profile_kinds, is_template) VALUES
 ('00000000-0000-0000-0000-0000000005b2','00000000-0000-0000-0000-0000000001a1','sis','academic_supervisor','{"ar":"مشرف أكاديمي"}','{staff}',true);
INSERT INTO identity.role (id, tenant_id, product, code, name, allowed_profile_kinds, template_role_id, template_version) VALUES
 ('00000000-0000-0000-0000-0000000005b3','00000000-0000-0000-0000-0000000001b2','sis','academic_supervisor','{"ar":"مشرف أكاديمي"}','{staff}','00000000-0000-0000-0000-0000000005b2',1);
SELECT pg_temp.expect_fail('second copy of same template in same school',
 $q$INSERT INTO identity.role (tenant_id, product, code, name, allowed_profile_kinds, template_role_id, template_version) VALUES
 ('00000000-0000-0000-0000-0000000001b2','sis','academic_supervisor_2','{"ar":"x"}','{staff}','00000000-0000-0000-0000-0000000005b2',1)$q$);
SELECT pg_temp.expect_fail('system template without tenant',
 $q$INSERT INTO identity.role (product, code, name, allowed_profile_kinds, is_template) VALUES ('sis','t','{"ar":"x"}','{staff}',true)$q$);
SELECT pg_temp.expect_fail('assigning a template role',
 $q$INSERT INTO identity.role_assignment (tenant_id, profile_id, role_id) VALUES
 ('00000000-0000-0000-0000-0000000001b2','00000000-0000-0000-0000-0000000003f3','00000000-0000-0000-0000-0000000005b2')$q$);
INSERT INTO identity.role_assignment (tenant_id, profile_id, role_id) VALUES
 ('00000000-0000-0000-0000-0000000001b2','00000000-0000-0000-0000-0000000003f3','00000000-0000-0000-0000-0000000005b3');
SELECT 'copy assigned ok';
