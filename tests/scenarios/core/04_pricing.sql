-- خطتا الاختبار بإصدار 99 حتى لا تتعارضا مع الكتالوج المبذور في V0010
SET client_min_messages = warning;
CREATE OR REPLACE FUNCTION pg_temp.expect_fail(label text, stmt text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  BEGIN EXECUTE stmt; SET CONSTRAINTS ALL IMMEDIATE;
  EXCEPTION WHEN others THEN SET CONSTRAINTS ALL DEFERRED; RAISE NOTICE 'PASS (rejected) %: %', label, SQLERRM; RETURN; END;
  RAISE EXCEPTION 'FAIL: % was accepted', label;
END $$;
SET client_min_messages = notice;

-- خطتا إدارة الطلاب المقترحتان (ريال، قبل الضريبة، لكل طالب مسجّل في العام الدراسي)
BEGIN;
INSERT INTO commerce.plan (id, product, code, plan_version, name, billing_period, pricing_metric, status) VALUES
 ('0a000000-0000-0000-0000-000000000001','sis','sis-essentials',99,'{"ar":"الأساسية"}','academic_year','enrolled_students','published'),
 ('0a000000-0000-0000-0000-000000000002','sis','sis-complete',99,'{"ar":"المتكاملة"}','academic_year','enrolled_students','published');
INSERT INTO commerce.plan_price (plan_id, currency, tier_mode, minimum_charge) VALUES
 ('0a000000-0000-0000-0000-000000000001','SAR','graduated',6000),
 ('0a000000-0000-0000-0000-000000000002','SAR','graduated',9000);
INSERT INTO commerce.plan_price_tier (plan_id, currency, from_quantity, to_quantity, unit_price) VALUES
 ('0a000000-0000-0000-0000-000000000001','SAR',0,500,30), ('0a000000-0000-0000-0000-000000000001','SAR',500,1500,25), ('0a000000-0000-0000-0000-000000000001','SAR',1500,NULL,20),
 ('0a000000-0000-0000-0000-000000000002','SAR',0,500,45), ('0a000000-0000-0000-0000-000000000002','SAR',500,1500,38), ('0a000000-0000-0000-0000-000000000002','SAR',1500,NULL,30);
COMMIT;

\echo '--- prices (SAR / academic year, before VAT) ---'
SELECT q AS students,
       commerce.price_for('0a000000-0000-0000-0000-000000000001','SAR',q) AS essentials,
       round(commerce.price_for('0a000000-0000-0000-0000-000000000001','SAR',q)/q, 2) AS per_student_e,
       commerce.price_for('0a000000-0000-0000-0000-000000000002','SAR',q) AS complete,
       round(commerce.price_for('0a000000-0000-0000-0000-000000000002','SAR',q)/q, 2) AS per_student_c
FROM unnest(ARRAY[150, 400, 600, 1200, 3000]) q;

\echo '--- group of three schools priced on pooled 2000 students, split by share ---'
WITH s(school, n) AS (VALUES ('A', 600), ('B', 900), ('C', 500)),
     t AS (SELECT commerce.price_for('0a000000-0000-0000-0000-000000000001','SAR', sum(n)) AS total, sum(n) AS n FROM s)
SELECT school, s.n, round(t.total * s.n / t.n, 2) AS share,
       commerce.price_for('0a000000-0000-0000-0000-000000000001','SAR', s.n) AS alone
FROM s, t ORDER BY school;

SELECT pg_temp.expect_fail('gap between price tiers',
 $q$UPDATE commerce.plan_price_tier SET from_quantity = 600 WHERE plan_id='0a000000-0000-0000-0000-000000000001' AND from_quantity = 500$q$);
SELECT pg_temp.expect_fail('last tier not open-ended',
 $q$UPDATE commerce.plan_price_tier SET to_quantity = 5000 WHERE plan_id='0a000000-0000-0000-0000-000000000001' AND from_quantity = 1500$q$);
SELECT pg_temp.expect_fail('first tier not starting at zero',
 $q$DELETE FROM commerce.plan_price_tier WHERE plan_id='0a000000-0000-0000-0000-000000000002' AND from_quantity = 0$q$);
SELECT pg_temp.expect_fail('tier without plan price in that currency',
 $q$INSERT INTO commerce.plan_price_tier (plan_id, currency, from_quantity, to_quantity, unit_price) VALUES ('0a000000-0000-0000-0000-000000000001','USD',0,NULL,8)$q$);
SELECT pg_temp.expect_fail('negative minimum charge',
 $q$INSERT INTO commerce.plan_price (plan_id, currency, minimum_charge) VALUES ('0a000000-0000-0000-0000-000000000001','AED',-1)$q$);
SELECT pg_temp.expect_fail('pricing in a currency with no price',
 $q$SELECT commerce.price_for('0a000000-0000-0000-0000-000000000001','EUR',100)$q$);
SELECT pg_temp.expect_fail('zero committed quantity',
 $q$UPDATE commerce.subscription SET committed_quantity = 0 WHERE id = '00000000-0000-0000-0000-0000000008e1'$q$);
