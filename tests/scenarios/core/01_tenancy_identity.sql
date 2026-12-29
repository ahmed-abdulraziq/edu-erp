\set ON_ERROR_STOP 1
SET client_min_messages = warning;
CREATE OR REPLACE FUNCTION pg_temp.expect_fail(label text, stmt text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  BEGIN EXECUTE stmt;
  EXCEPTION WHEN others THEN RAISE NOTICE 'PASS (rejected) %: %', label, SQLERRM; RETURN; END;
  RAISE EXCEPTION 'FAIL: % was accepted', label;
END $$;
SET client_min_messages = notice;

-- مؤسسات
INSERT INTO org.organization (id, kind, name, short_code, country_code, timezone) VALUES
 ('00000000-0000-0000-0000-0000000000a1','education_group','{"ar":"مجموعة النور"}','nour','EG','Africa/Cairo'),
 ('00000000-0000-0000-0000-0000000000a2','education_group','{"ar":"مجموعة الأمل"}','amal','EG','Africa/Cairo'),
 ('00000000-0000-0000-0000-0000000000b1','school','{"ar":"مدرسة أ"}','sch-a','EG','Africa/Cairo'),
 ('00000000-0000-0000-0000-0000000000b2','school','{"ar":"مدرسة ب"}','sch-b','EG','Africa/Cairo'),
 ('00000000-0000-0000-0000-0000000000c1','transport_company','{"ar":"شركة النقل ج"}','bus-c','EG','Africa/Cairo');
INSERT INTO org.tenant (id, organization_id, hosting_region, status) VALUES
 ('00000000-0000-0000-0000-0000000001a1','00000000-0000-0000-0000-0000000000a1','eg','active'),
 ('00000000-0000-0000-0000-0000000001b1','00000000-0000-0000-0000-0000000000b1','eg','active'),
 ('00000000-0000-0000-0000-0000000001b2','00000000-0000-0000-0000-0000000000b2','eg','active'),
 ('00000000-0000-0000-0000-0000000001c1','00000000-0000-0000-0000-0000000000c1','eg','active');

-- المدرسة أ في مجموعة النور، ثم تغادر وتنضم للأمل
INSERT INTO org.group_school_link (group_org_id, school_org_id, link_type, valid_from, valid_to) VALUES
 ('00000000-0000-0000-0000-0000000000a1','00000000-0000-0000-0000-0000000000b1','owned','2025-09-01','2027-01-01');
SELECT pg_temp.expect_fail('school in two groups at once',
 $q$INSERT INTO org.group_school_link (group_org_id, school_org_id, link_type, valid_from) VALUES
 ('00000000-0000-0000-0000-0000000000a2','00000000-0000-0000-0000-0000000000b1','managed','2026-10-01')$q$);
INSERT INTO org.group_school_link (group_org_id, school_org_id, link_type, valid_from) VALUES
 ('00000000-0000-0000-0000-0000000000a2','00000000-0000-0000-0000-0000000000b1','managed','2027-01-01');
SELECT pg_temp.expect_fail('detailed visibility without school approval',
 $q$INSERT INTO org.group_school_link (group_org_id, school_org_id, link_type, valid_from, student_data_visibility) VALUES
 ('00000000-0000-0000-0000-0000000000a1','00000000-0000-0000-0000-0000000000b2','owned','2026-01-01','detailed')$q$);

-- ولي أمر واحد، حساب واحد، ملفان في مدرستين
INSERT INTO identity.person (id, display_name) VALUES ('00000000-0000-0000-0000-0000000002d1','{"ar":"أحمد"}');
INSERT INTO identity.person (id, display_name) VALUES ('00000000-0000-0000-0000-0000000002d2','{"ar":"أحمد آخر"}');
INSERT INTO identity.person_identifier (person_id, kind, value_normalized, verified_at, is_primary)
 VALUES ('00000000-0000-0000-0000-0000000002d1','email','Parent@Example.com', now(), true);
SELECT pg_temp.expect_fail('same verified email on two persons (case-insensitive)',
 $q$INSERT INTO identity.person_identifier (person_id, kind, value_normalized, verified_at)
 VALUES ('00000000-0000-0000-0000-0000000002d2','email','parent@example.com', now())$q$);
SELECT pg_temp.expect_fail('login with unverified email',
 $q$INSERT INTO identity.person_identifier (person_id, kind, value_normalized)
 VALUES ('00000000-0000-0000-0000-0000000002d2','email','x@example.com')$q$);
-- unverified, not for login: allowed (contact only)
INSERT INTO identity.person_identifier (person_id, kind, value_normalized, usable_for_login)
 VALUES ('00000000-0000-0000-0000-0000000002d2','email','parent@example.com', false);
SELECT pg_temp.expect_fail('username without tenant scope',
 $q$INSERT INTO identity.person_identifier (person_id, kind, value_normalized) VALUES ('00000000-0000-0000-0000-0000000002d2','username','kid1')$q$);
INSERT INTO identity.person_identifier (person_id, kind, value_normalized, scope_tenant_id)
 VALUES ('00000000-0000-0000-0000-0000000002d2','username','kid1','00000000-0000-0000-0000-0000000001b1');

INSERT INTO identity.profile (id, person_id, tenant_id, kind, status) VALUES
 ('00000000-0000-0000-0000-0000000003f1','00000000-0000-0000-0000-0000000002d1','00000000-0000-0000-0000-0000000001b1','guardian','active'),
 ('00000000-0000-0000-0000-0000000003f2','00000000-0000-0000-0000-0000000002d1','00000000-0000-0000-0000-0000000001b2','guardian','active'),
 ('00000000-0000-0000-0000-0000000003f3','00000000-0000-0000-0000-0000000002d1','00000000-0000-0000-0000-0000000001b2','staff','active');
SELECT pg_temp.expect_fail('duplicate guardian profile in same tenant',
 $q$INSERT INTO identity.profile (person_id, tenant_id, kind) VALUES ('00000000-0000-0000-0000-0000000002d1','00000000-0000-0000-0000-0000000001b1','guardian')$q$);

-- أدوار: إسناد بنطاق حرم من مستأجر آخر يُرفض
INSERT INTO org.org_unit (id, tenant_id, kind, name, code) VALUES
 ('00000000-0000-0000-0000-0000000004a1','00000000-0000-0000-0000-0000000001b1','campus','{"ar":"فرع المعادي"}','maadi');
INSERT INTO identity.role (id, product, code, name, allowed_profile_kinds) VALUES
 ('00000000-0000-0000-0000-0000000005b1','sis','sis.registrar','{"ar":"مسجّل"}','{staff}');
SELECT pg_temp.expect_fail('role scope unit from another tenant',
 $q$INSERT INTO identity.role_assignment (tenant_id, profile_id, role_id, scope_unit_id) VALUES
 ('00000000-0000-0000-0000-0000000001b2','00000000-0000-0000-0000-0000000003f3','00000000-0000-0000-0000-0000000005b1','00000000-0000-0000-0000-0000000004a1')$q$);
SELECT pg_temp.expect_fail('profile/tenant mismatch in assignment',
 $q$INSERT INTO identity.role_assignment (tenant_id, profile_id, role_id) VALUES
 ('00000000-0000-0000-0000-0000000001b1','00000000-0000-0000-0000-0000000003f3','00000000-0000-0000-0000-0000000005b1')$q$);
INSERT INTO identity.role_assignment (tenant_id, profile_id, role_id) VALUES
 ('00000000-0000-0000-0000-0000000001b2','00000000-0000-0000-0000-0000000003f3','00000000-0000-0000-0000-0000000005b1');

-- اشتراكات: عقد مجموعة يغطي المدرسة أ. يغطي المدرسة عقد واحد في كل وقت
INSERT INTO commerce.customer_account (id, organization_id, billing_name, billing_address, currency) VALUES
 ('00000000-0000-0000-0000-0000000006c1','00000000-0000-0000-0000-0000000000a1','مجموعة النور','{}','EGP'),
 ('00000000-0000-0000-0000-0000000006c2','00000000-0000-0000-0000-0000000000b1','مدرسة أ','{}','EGP');
INSERT INTO commerce.plan (id, product, code, plan_version, name, billing_period, pricing_metric, status) VALUES
 ('00000000-0000-0000-0000-0000000007d1','sis','sis-standard',1,'{"ar":"قياسية"}','academic_year','enrolled_students','published');
INSERT INTO commerce.subscription (id, customer_account_id, product, plan_id, state, lifecycle_policy, current_period_start, current_period_end) VALUES
 ('00000000-0000-0000-0000-0000000008e1','00000000-0000-0000-0000-0000000006c1','sis','00000000-0000-0000-0000-0000000007d1','active','{}','2026-09-01','2027-08-31'),
 ('00000000-0000-0000-0000-0000000008e2','00000000-0000-0000-0000-0000000006c2','sis','00000000-0000-0000-0000-0000000007d1','active','{}','2026-09-01','2027-08-31'),
 ('00000000-0000-0000-0000-0000000008e3','00000000-0000-0000-0000-0000000006c1','sis','00000000-0000-0000-0000-0000000007d1','active','{}','2026-09-01','2027-08-31');
SELECT pg_temp.expect_fail('subscription for core product',
 $q$INSERT INTO commerce.subscription (customer_account_id, product, plan_id, state, lifecycle_policy, current_period_start, current_period_end) VALUES
 ('00000000-0000-0000-0000-0000000006c1','core','00000000-0000-0000-0000-0000000007d1','active','{}','2026-09-01','2027-08-31')$q$);
INSERT INTO commerce.subscription_coverage (subscription_id, tenant_id, product, source, valid_from) VALUES
 ('00000000-0000-0000-0000-0000000008e1','00000000-0000-0000-0000-0000000001b1','sis','group','2026-09-01');
SELECT pg_temp.expect_fail('own subscription beside the group contract that covers the school',
 $q$INSERT INTO commerce.subscription_coverage (subscription_id, tenant_id, product, source, valid_from) VALUES
 ('00000000-0000-0000-0000-0000000008e2','00000000-0000-0000-0000-0000000001b1','sis','own','2026-09-01')$q$);
SELECT pg_temp.expect_fail('two group subscriptions covering same school/product',
 $q$INSERT INTO commerce.subscription_coverage (subscription_id, tenant_id, product, source, valid_from) VALUES
 ('00000000-0000-0000-0000-0000000008e3','00000000-0000-0000-0000-0000000001b1','sis','group','2027-01-01')$q$);

-- علاقات الخدمة
INSERT INTO sharing.field_set VALUES ('transport_basic',1,'transport','{"ar":"النقل الأساسية"}',
 '{student.name,student.ref,student.grade,student.home_address,student.pickup_point,guardian.name,guardian.phone,student.safety_notes}');
INSERT INTO sharing.service_relationship (client_tenant_id, provider_tenant_id, field_set_code, field_set_version, billing_model, starts_on, status) VALUES
 ('00000000-0000-0000-0000-0000000001b1','00000000-0000-0000-0000-0000000001c1','transport_basic',1,'provider_bills_parents','2026-09-01','active'),
 ('00000000-0000-0000-0000-0000000001b2','00000000-0000-0000-0000-0000000001c1','transport_basic',1,'provider_bills_school','2026-09-01','active');
SELECT pg_temp.expect_fail('second overlapping active relationship same pair',
 $q$INSERT INTO sharing.service_relationship (client_tenant_id, provider_tenant_id, field_set_code, field_set_version, billing_model, starts_on, status) VALUES
 ('00000000-0000-0000-0000-0000000001b1','00000000-0000-0000-0000-0000000001c1','transport_basic',1,'provider_bills_school','2026-12-01','pending_approval')$q$);
-- draft overlapping is fine (negotiation)
INSERT INTO sharing.service_relationship (client_tenant_id, provider_tenant_id, field_set_code, field_set_version, billing_model, starts_on, status) VALUES
 ('00000000-0000-0000-0000-0000000001b1','00000000-0000-0000-0000-0000000001c1','transport_basic',1,'provider_bills_school','2026-12-01','draft');
SELECT pg_temp.expect_fail('school_owned with external provider',
 $q$INSERT INTO sharing.service_relationship (client_tenant_id, provider_tenant_id, field_set_code, field_set_version, billing_model, starts_on) VALUES
 ('00000000-0000-0000-0000-0000000001b2','00000000-0000-0000-0000-0000000001c1','transport_basic',1,'school_owned','2027-01-01')$q$);
INSERT INTO sharing.service_relationship (client_tenant_id, provider_tenant_id, field_set_code, field_set_version, billing_model, starts_on, status) VALUES
 ('00000000-0000-0000-0000-0000000001b2','00000000-0000-0000-0000-0000000001b2','transport_basic',1,'school_owned','2026-09-01','active');

-- تدقيق: إلحاق فقط
INSERT INTO audit.event (product, category, action, outcome, acting_tenant_id, data_tenant_id, occurred_at)
 VALUES ('transport','data_access','student.read','success','00000000-0000-0000-0000-0000000001c1','00000000-0000-0000-0000-0000000001b1','2026-12-17');
SELECT pg_temp.expect_fail('update audit event', $q$UPDATE audit.event SET outcome='denied'$q$);
SELECT pg_temp.expect_fail('delete audit event', $q$DELETE FROM audit.event$q$);

-- RLS: مستخدم التطبيق لا يرى إلا مستأجره
-- دور التطبيق edu_app من الترحيل V0012
SET ROLE edu_app;
SELECT set_config('app.tenant_id','00000000-0000-0000-0000-0000000001b1', false);
SELECT 'profiles visible to school A' AS check, count(*) FROM identity.profile;
SELECT 'relationships visible to school A', count(*) FROM sharing.service_relationship;
SELECT set_config('app.tenant_id','00000000-0000-0000-0000-0000000001c1', false);
SELECT 'relationships visible to transport C', count(*) FROM sharing.service_relationship;
SELECT set_config('app.tenant_id','', false);
SELECT 'profiles visible without tenant', count(*) FROM identity.profile;
RESET ROLE;
