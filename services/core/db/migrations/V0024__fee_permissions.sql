-- الشريحة 1أ، المرحلة 3: إعداد الرسوم منفصل عن إصدار الفواتير، وكلاهما منفصل عن التحصيل.
-- أمين الصندوق يعرض ويحصّل، ولا يغيّر رسومًا ولا يصدر فاتورة ولا إشعارًا دائنًا.
INSERT INTO identity.permission (code, product, description) VALUES
 ('sis.fees.manage', 'sis', '{"ar":"إعداد الرسوم والخصومات","en":"Manage fees and discounts"}'),
 ('sis.fees.issue',  'sis', '{"ar":"إصدار الفواتير والإشعارات الدائنة","en":"Issue invoices and credit notes"}');

INSERT INTO identity.role_permission (role_id, permission_code)
SELECT r.id, p.code
FROM identity.role r CROSS JOIN (VALUES ('sis.fees.manage'), ('sis.fees.issue')) AS p (code)
WHERE r.tenant_id IS NULL AND r.code IN ('school_admin', 'accountant');
