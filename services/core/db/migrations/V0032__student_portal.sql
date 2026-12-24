-- الشريحة 1ب، المرحلة 4: دخول الطالب إلى بوابته باسم مستخدم وكلمة مرور. لا جوال له ولا بريد عندنا.
INSERT INTO identity.permission (code, product, description) VALUES
 ('sis.self.read', 'sis', '{"ar":"الطالب يرى نتائجه وحضوره وإعلانات مدرسته","en":"A student sees their own results, attendance and announcements"}');

INSERT INTO identity.role (id, tenant_id, product, code, name, allowed_profile_kinds) VALUES
 ('7a000000-0000-7000-8000-000000000009', NULL, 'sis', 'student', '{"ar":"طالب","en":"Student"}', '{student}');
INSERT INTO identity.role_permission (role_id, permission_code) VALUES
 ('7a000000-0000-7000-8000-000000000009', 'sis.self.read');

-- رمز أول دخول، يعطيه ولي الأمر لابنه: مرة واحدة ولأيام معدودة. واحد لكل طالب، والجديد يلغي ما قبله.
CREATE TABLE identity.student_code (
    person_id   uuid PRIMARY KEY REFERENCES identity.person(id),
    code_hash   text NOT NULL,
    expires_at  timestamptz NOT NULL,
    created_at  timestamptz NOT NULL DEFAULT now()
);
GRANT SELECT, INSERT, UPDATE, DELETE ON identity.student_code TO edu_app;
