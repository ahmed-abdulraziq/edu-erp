-- المرحلة 2 من الأساس: أذونات الأساس وأدوار النظام (tenant_id NULL).
-- الأذونات تكبر مع بناء 1أ؛ هذه ما يلزم الأساس وما تفحصه نقاط النهاية الأولى.

INSERT INTO identity.permission (code, product, description) VALUES
 ('core.users.invite',     'core', '{"ar":"دعوة المستخدمين","en":"Invite users"}'),
 ('core.roles.assign',     'core', '{"ar":"إسناد الأدوار","en":"Assign roles"}'),
 ('core.org.manage',       'core', '{"ar":"إدارة الفروع والإعدادات","en":"Manage campuses and settings"}'),
 ('sis.student.read',      'sis',  '{"ar":"عرض الطلاب","en":"View students"}'),
 ('sis.student.write',     'sis',  '{"ar":"تعديل الطلاب","en":"Edit students"}'),
 ('sis.attendance.write',  'sis',  '{"ar":"تسجيل الحضور","en":"Record attendance"}'),
 ('sis.fees.read',         'sis',  '{"ar":"عرض الرسوم","en":"View fees"}'),
 ('sis.fees.collect',      'sis',  '{"ar":"تحصيل الرسوم","en":"Collect fees"}'),
 ('sis.child.read',        'sis',  '{"ar":"عرض بيانات الأبناء","en":"View own children"}'),
 ('sis.fees.pay_own',      'sis',  '{"ar":"دفع رسوم الأبناء","en":"Pay own children''s fees"}');

INSERT INTO identity.role (id, tenant_id, product, code, name, allowed_profile_kinds) VALUES
 ('7a000000-0000-7000-8000-000000000001', NULL, 'core', 'school_admin',
  '{"ar":"مسؤول المدرسة","en":"School administrator"}', '{staff,customer_admin}'),
 ('7a000000-0000-7000-8000-000000000002', NULL, 'sis',  'registrar',
  '{"ar":"مسجّل الطلاب","en":"Registrar"}', '{staff}'),
 ('7a000000-0000-7000-8000-000000000003', NULL, 'sis',  'accountant',
  '{"ar":"المحاسب","en":"Accountant"}', '{staff}'),
 ('7a000000-0000-7000-8000-000000000004', NULL, 'sis',  'teacher',
  '{"ar":"المعلم","en":"Teacher"}', '{teacher}'),
 ('7a000000-0000-7000-8000-000000000005', NULL, 'sis',  'guardian',
  '{"ar":"ولي الأمر","en":"Guardian"}', '{guardian}');

INSERT INTO identity.role_permission (role_id, permission_code)
SELECT r.id, p.code
FROM identity.role r
JOIN (VALUES
    ('school_admin', 'core.users.invite'), ('school_admin', 'core.roles.assign'), ('school_admin', 'core.org.manage'),
    ('school_admin', 'sis.student.read'), ('school_admin', 'sis.student.write'), ('school_admin', 'sis.attendance.write'),
    ('school_admin', 'sis.fees.read'), ('school_admin', 'sis.fees.collect'),
    ('registrar', 'sis.student.read'), ('registrar', 'sis.student.write'),
    ('accountant', 'sis.student.read'), ('accountant', 'sis.fees.read'), ('accountant', 'sis.fees.collect'),
    ('teacher', 'sis.student.read'), ('teacher', 'sis.attendance.write'),
    ('guardian', 'sis.child.read'), ('guardian', 'sis.fees.pay_own')
) AS m(role_code, perm) ON m.role_code = r.code AND r.tenant_id IS NULL
JOIN identity.permission p ON p.code = m.perm;
