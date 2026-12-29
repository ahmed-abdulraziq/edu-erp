-- المرحلة 8 من 1ب: ما يلزم الأذونات لتُركَّب منها أدوار مخصصة، ويُقصر صاحبها على فرع.
--
-- campus_scoped: يُمارَس في فرع واحد. ما عداه للمدرسة كلها (إصدار الفواتير، وإعداد الرسوم والقبول والقوالب)، فلا يصل
-- رمز من أُسند إليه الدور على فرع، ولو كان الدور يحمله.
-- requires: إذن لا معنى لهذا بدونه (التعديل بلا قراءة)، يُضاف وحده عند حفظ الدور.
ALTER TABLE identity.permission
    ADD COLUMN audience      text NOT NULL DEFAULT 'staff' CHECK (audience IN ('staff', 'guardian', 'student', 'group')),
    ADD COLUMN section       text NOT NULL DEFAULT 'school',
    ADD COLUMN sort_order    smallint NOT NULL DEFAULT 0,
    ADD COLUMN campus_scoped boolean NOT NULL DEFAULT false,
    ADD COLUMN requires      text[] NOT NULL DEFAULT '{}';

UPDATE identity.permission p SET audience = v.audience, section = v.section, sort_order = v.n, campus_scoped = v.campus, requires = v.requires
FROM (VALUES
    ('sis.student.read',       'staff', 'students',   10, true,  ARRAY[]::text[]),
    ('sis.student.write',      'staff', 'students',   11, true,  ARRAY['sis.student.read']),
    ('sis.health.read',        'staff', 'students',   12, true,  ARRAY['sis.student.read']),
    ('sis.health.write',       'staff', 'students',   13, true,  ARRAY['sis.student.read', 'sis.health.read']),
    ('sis.academic.manage',    'staff', 'students',   14, false, ARRAY['sis.student.read']),
    ('sis.attendance.read',    'staff', 'attendance', 20, true,  ARRAY[]::text[]),
    ('sis.attendance.write',   'staff', 'attendance', 21, true,  ARRAY[]::text[]),
    ('sis.results.read',       'staff', 'results',    30, true,  ARRAY[]::text[]),
    ('sis.results.write',      'staff', 'results',    31, true,  ARRAY[]::text[]),
    ('sis.results.approve',    'staff', 'results',    32, true,  ARRAY['sis.results.read']),
    ('sis.results.publish',    'staff', 'results',    33, true,  ARRAY['sis.results.read']),
    ('sis.results.manage',     'staff', 'results',    34, false, ARRAY['sis.results.read']),
    ('sis.documents.read',     'staff', 'documents',  40, true,  ARRAY[]::text[]),
    ('sis.documents.issue',    'staff', 'documents',  41, true,  ARRAY['sis.documents.read', 'sis.student.read']),
    ('sis.documents.manage',   'staff', 'documents',  42, false, ARRAY['sis.documents.read']),
    ('sis.admissions.read',    'staff', 'admissions', 50, true,  ARRAY[]::text[]),
    ('sis.admissions.process', 'staff', 'admissions', 51, true,  ARRAY['sis.admissions.read']),
    ('sis.admissions.decide',  'staff', 'admissions', 52, true,  ARRAY['sis.admissions.read']),
    ('sis.admissions.manage',  'staff', 'admissions', 53, false, ARRAY['sis.admissions.read']),
    ('sis.messages.read',      'staff', 'messages',   60, true,  ARRAY[]::text[]),
    ('sis.messages.send',      'staff', 'messages',   61, true,  ARRAY['sis.messages.read']),
    ('sis.fees.read',          'staff', 'fees',       70, true,  ARRAY['sis.student.read']),
    ('sis.fees.collect',       'staff', 'fees',       71, true,  ARRAY['sis.student.read', 'sis.fees.read']),
    ('sis.fees.issue',         'staff', 'fees',       72, false, ARRAY['sis.student.read', 'sis.fees.read']),
    ('sis.fees.manage',        'staff', 'fees',       73, false, ARRAY['sis.student.read', 'sis.fees.read']),
    ('core.users.read',        'staff', 'school',     80, true,  ARRAY[]::text[]),
    ('core.users.invite',      'staff', 'school',     81, true,  ARRAY['core.users.read', 'core.roles.assign']),
    ('core.roles.assign',      'staff', 'school',     82, true,  ARRAY['core.users.read']),
    ('core.org.manage',        'staff', 'school',     84, false, ARRAY[]::text[]),
    ('core.billing.read',      'staff', 'school',     85, false, ARRAY[]::text[]),
    ('core.billing.manage',    'staff', 'school',     86, false, ARRAY['core.billing.read']),
    ('sis.child.read',         'guardian', 'own',      0, false, ARRAY[]::text[]),
    ('sis.fees.pay_own',       'guardian', 'own',      0, false, ARRAY[]::text[]),
    ('sis.self.read',          'student',  'own',      0, false, ARRAY[]::text[])) AS v (code, audience, section, n, campus, requires)
WHERE p.code = v.code;
