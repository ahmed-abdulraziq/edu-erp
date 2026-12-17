-- sis-data-model.sql baseline, part 9: family
-- ---------------------------------------------------------------------
-- 7) فهرس عائلات المجموعة  (family) — 1ب، المرحلة الأولى 5.1
-- يُخزَّن تحت مستأجر المجموعة. بلا أسماء ولا درجات ولا مبالغ.
-- تكتبه وحدة الطلاب نفسها في معاملة التسجيل والتسكين والانسحاب وربط ولي الأمر،
-- للمدارس الموافقة فقط (family_index_opt_in في ref.group_link). لا يُغذّى من الأحداث
-- لأن شهر الميلاد بيانات شخصية لا تحملها الأحداث.
-- تقرؤه المدرسة عبر دالة خدمة تسجّل كل سؤال في التدقيق كوصول عبر المستأجرين.
-- ---------------------------------------------------------------------

CREATE TABLE family.member (
    tenant_id          uuid NOT NULL,         -- مستأجر المجموعة
    school_tenant_id   uuid NOT NULL,
    student_id         uuid NOT NULL,
    guardian_person_id uuid NOT NULL,         -- ولي أمر مسؤول ماليًا
    grade_order        smallint NOT NULL CHECK (grade_order BETWEEN 0 AND 12),
    birth_month        date NOT NULL,         -- أول الشهر فقط: لكسر التعادل بين التوائم والصف الواحد
    active             boolean NOT NULL,
    updated_at         timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (tenant_id, school_tenant_id, student_id, guardian_person_id),
    CHECK (extract(day FROM birth_month) = 1)
);

-- ترتيب الإخوة عبر مدارس المجموعة: بالصف من الأكبر، ثم الأكبر سنًا بالشهر.
CREATE VIEW family.v_sibling_rank AS
SELECT tenant_id AS group_tenant_id, guardian_person_id, school_tenant_id, student_id,
       rank() OVER (PARTITION BY tenant_id, guardian_person_id
                    ORDER BY grade_order DESC, birth_month, student_id) AS sibling_rank
FROM family.member WHERE active;
