-- الشريحة 1أ، المرحلة 1: أدوار المدرسة وأذونات الهيكل الأكاديمي.
-- أمين الصندوق يحصّل ولا يعدّل الطلاب؛ وإعداد الهيكل لمسؤول المدرسة وحده افتراضيًا.

INSERT INTO identity.permission (code, product, description) VALUES
 ('sis.academic.manage', 'sis', '{"ar":"إعداد الهيكل الأكاديمي","en":"Manage academic structure"}'),
 ('core.users.read',     'core', '{"ar":"عرض الموظفين","en":"View staff"}');

INSERT INTO identity.role (id, tenant_id, product, code, name, allowed_profile_kinds) VALUES
 ('7a000000-0000-7000-8000-000000000007', NULL, 'sis', 'cashier',
  '{"ar":"أمين الصندوق","en":"Cashier"}', '{staff}');

INSERT INTO identity.role_permission (role_id, permission_code) VALUES
 ('7a000000-0000-7000-8000-000000000001', 'sis.academic.manage'),
 ('7a000000-0000-7000-8000-000000000001', 'core.users.read'),
 ('7a000000-0000-7000-8000-000000000007', 'sis.student.read'),
 ('7a000000-0000-7000-8000-000000000007', 'sis.fees.read'),
 ('7a000000-0000-7000-8000-000000000007', 'sis.fees.collect');
