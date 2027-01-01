-- المرحلة 5 من الأساس: البيانات الصحية بإذن خاص (أهداف الجودة، الأمان).
-- لا يملكها مسؤول المدرسة افتراضيًا: تُسند لمن يحتاجها بدور «ممرض المدرسة»، ويسجَّل كل اطلاع في التدقيق.

INSERT INTO identity.permission (code, product, description) VALUES
 ('sis.health.read',  'sis', '{"ar":"عرض البيانات الصحية","en":"View health records"}'),
 ('sis.health.write', 'sis', '{"ar":"تعديل البيانات الصحية","en":"Edit health records"}');

INSERT INTO identity.role (id, tenant_id, product, code, name, allowed_profile_kinds) VALUES
 ('7a000000-0000-7000-8000-000000000006', NULL, 'sis', 'nurse',
  '{"ar":"ممرض المدرسة","en":"School nurse"}', '{staff}');

INSERT INTO identity.role_permission (role_id, permission_code) VALUES
 ('7a000000-0000-7000-8000-000000000006', 'sis.student.read'),
 ('7a000000-0000-7000-8000-000000000006', 'sis.health.read'),
 ('7a000000-0000-7000-8000-000000000006', 'sis.health.write');
