-- فهارس ظهرت في قياس 3,000 طالب (الشريحة 1أ، المرحلة 1): ربط ملف ولي الأمر بجواله يبحث في المعرّفات غير
-- الموثقة أيضًا، والفهرس الفريد يغطي الموثقة وحدها؛ وإضافة معرّف لشخص تبحث بالشخص ونوع المعرّف.
CREATE INDEX person_identifier_lookup ON identity.person_identifier (kind, value_normalized);
CREATE INDEX person_identifier_person ON identity.person_identifier (person_id, kind);
