-- docs/pricing-seed.sql baseline: SIS catalog and plans (pricing-ar.md v1.0)
-- =====================================================================
-- كتالوج إدارة الطلاب وأسعارها — بيانات أولية لنموذج النواة 0.4
-- مرجع: docs/pricing-ar.md (الإصدار 1.0، معتمد)
-- الأسعار بالريال السعودي قبل ضريبة القيمة المضافة، لكل طالب مسجّل في العام الدراسي.
-- يُشغَّل مرة واحدة بعد core-data-model.sql. الخطط تُنشر بإصدار 1، وأي تغيير لاحق إصدار جديد.
-- =====================================================================


-- الميزات
INSERT INTO commerce.feature (code, product, kind, metric, name) VALUES
 ('sis.students',          'sis', 'flag',  NULL,                '{"ar":"الطلاب وأولياء الأمور والتسجيل","en":"Students, guardians and enrollment"}'),
 ('sis.attendance',        'sis', 'flag',  NULL,                '{"ar":"الحضور","en":"Attendance"}'),
 ('sis.fees',              'sis', 'flag',  NULL,                '{"ar":"الرسوم والفواتير والتحصيل","en":"Fees, invoicing and collection"}'),
 ('sis.einvoice',          'sis', 'flag',  NULL,                '{"ar":"فاتورة","en":"ZATCA e-invoicing"}'),
 ('sis.parent_app',        'sis', 'flag',  NULL,                '{"ar":"تطبيق ولي الأمر","en":"Parent app"}'),
 ('sis.messaging',         'sis', 'flag',  NULL,                '{"ar":"التواصل","en":"Messaging"}'),
 ('sis.results',           'sis', 'flag',  NULL,                '{"ar":"التقييم والنتائج والشهادات","en":"Assessment, results and certificates"}'),
 ('sis.admissions',        'sis', 'flag',  NULL,                '{"ar":"القبول الإلكتروني","en":"Online admissions"}'),
 ('sis.documents',         'sis', 'flag',  NULL,                '{"ar":"وثائق الطالب","en":"Student documents"}'),
 ('sis.student_portal',    'sis', 'flag',  NULL,                '{"ar":"بوابة الطالب","en":"Student portal"}'),
 ('sis.enrolled_students', 'sis', 'limit', 'enrolled_students', '{"ar":"الطلاب المسجلون","en":"Enrolled students"}'),
 ('sis.sms_messages',      'sis', 'limit', 'sms_messages',      '{"ar":"الرسائل النصية","en":"SMS messages"}'),
 ('sis.storage_gb',        'sis', 'limit', 'storage_gb',        '{"ar":"التخزين (جيجابايت)","en":"Storage (GB)"}');

-- الخطتان
INSERT INTO commerce.plan (id, product, code, plan_version, name, billing_period, pricing_metric, status) VALUES
 ('5a000000-0000-7000-8000-000000000001', 'sis', 'sis-essentials', 1, '{"ar":"الأساسية","en":"Essentials"}', 'academic_year', 'enrolled_students', 'published'),
 ('5a000000-0000-7000-8000-000000000002', 'sis', 'sis-complete',   1, '{"ar":"المتكاملة","en":"Complete"}',  'academic_year', 'enrolled_students', 'published');

-- ميزات كل خطة. الحد = limit_value + limit_per_unit × committed_quantity
INSERT INTO commerce.plan_feature (plan_id, feature_code, limit_value, limit_per_unit, overage)
SELECT p.id, f.code, f.base, f.per_unit, f.overage::commerce.overage_policy
FROM commerce.plan p
JOIN (VALUES
    ('sis.students', NULL, NULL, NULL, false), ('sis.attendance', NULL, NULL, NULL, false),
    ('sis.fees', NULL, NULL, NULL, false), ('sis.einvoice', NULL, NULL, NULL, false),
    ('sis.parent_app', NULL, NULL, NULL, false), ('sis.messaging', NULL, NULL, NULL, false),
    ('sis.results', NULL, NULL, NULL, true), ('sis.admissions', NULL, NULL, NULL, true),
    ('sis.documents', NULL, NULL, NULL, true), ('sis.student_portal', NULL, NULL, NULL, true),
    ('sis.enrolled_students', 0, 1, 'bill', false),        -- الالتزام نفسه
    ('sis.sms_messages', 0, 10, 'bill', false),            -- 10 رسائل للطالب، والزيادة 0.12 ريال
    ('sis.storage_gb', 5, 0.01, 'warn_only', false)        -- 5 جيجابايت + 1 لكل 100 طالب
) AS f(code, base, per_unit, overage, complete_only)
  ON p.code = 'sis-complete' OR NOT f.complete_only
WHERE p.id IN ('5a000000-0000-7000-8000-000000000001', '5a000000-0000-7000-8000-000000000002');

-- الأسعار: شرائح متدرجة وحد أدنى سنوي
INSERT INTO commerce.plan_price (plan_id, currency, tier_mode, minimum_charge) VALUES
 ('5a000000-0000-7000-8000-000000000001', 'SAR', 'graduated', 6000),
 ('5a000000-0000-7000-8000-000000000002', 'SAR', 'graduated', 9000);

INSERT INTO commerce.plan_price_tier (plan_id, currency, from_quantity, to_quantity, unit_price) VALUES
 ('5a000000-0000-7000-8000-000000000001', 'SAR',    0,  500, 30),
 ('5a000000-0000-7000-8000-000000000001', 'SAR',  500, 1500, 25),
 ('5a000000-0000-7000-8000-000000000001', 'SAR', 1500, NULL, 20),
 ('5a000000-0000-7000-8000-000000000002', 'SAR',    0,  500, 45),
 ('5a000000-0000-7000-8000-000000000002', 'SAR',  500, 1500, 38),
 ('5a000000-0000-7000-8000-000000000002', 'SAR', 1500, NULL, 30);

