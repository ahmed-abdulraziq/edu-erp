-- فهارس ظهرت في قياس 3,000 طالب (الشريحة 1أ، المرحلة 1): بدونها يقرأ ملف الطالب جداول المدرسة كلها.
-- سجل حالات الطالب في ملفه.
CREATE INDEX status_history_student ON student.status_history (tenant_id, student_id);

-- الإخوة: طلاب ولي الأمر نفسه بشخصه (لا بملفه، فالأخ قد يُربط بملف آخر للشخص نفسه).
CREATE INDEX guardian_link_person ON student.guardian_link (tenant_id, guardian_person_id) WHERE valid_to IS NULL;
