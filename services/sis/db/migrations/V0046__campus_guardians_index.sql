-- المرحلة 8 من 1ب: سياسات الفرع تسأل عن كل فاتورة ورسالة: هل لولي أمرها ابن في الفرع؟
-- فهرس وليّ الأمر القائم للروابط السارية وحدها، والسؤال عن كل رابط. فهذا فهرس لها كلها.
CREATE INDEX guardian_link_any ON student.guardian_link (tenant_id, guardian_profile_id, student_id);

-- وقيد «لا رابطان متداخلان لولي أمر وطالب» كما هو، لكن بوليّ الأمر نصًا: كان المخطِّط يفضّل فهرسه لهذا السؤال، وهو أبطأ بخمس مرات
-- لأن الطالب يسبق وليّ الأمر فيه. قيس على 3,000 طالب بـ apps/web/e2e/measure-campus.mjs.
ALTER TABLE student.guardian_link DROP CONSTRAINT guardian_link_tenant_id_student_id_guardian_profile_id_dat_excl;
ALTER TABLE student.guardian_link ADD CONSTRAINT guardian_link_no_overlap
    EXCLUDE USING gist (tenant_id WITH =, student_id WITH =, (guardian_profile_id::text) WITH =, daterange(valid_from, valid_to, '[)') WITH &&);
