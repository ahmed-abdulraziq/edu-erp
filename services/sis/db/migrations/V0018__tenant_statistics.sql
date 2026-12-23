-- إحصاءات تلحق بالمدرسة الجديدة. الافتراضي يحدّثها حين تتغير 10% من الجدول، وإدخال مدرسة كاملة قد يكون أقل
-- من ذلك بكثير في منصة كبيرة؛ فيظن المخطِّط أن المدرسة بلا صفوف ويختار خططًا تربيعية (قياس 1أ، المرحلة 1).
-- هنا يحدث التحليل بعد عدد ثابت من التغييرات، وتكلفته عيّنة ثابتة الحجم لا تكبر مع الجدول.
ALTER TABLE student.student        SET (autovacuum_analyze_scale_factor = 0, autovacuum_analyze_threshold = 500);
ALTER TABLE student.enrollment     SET (autovacuum_analyze_scale_factor = 0, autovacuum_analyze_threshold = 500);
ALTER TABLE student.placement      SET (autovacuum_analyze_scale_factor = 0, autovacuum_analyze_threshold = 500);
ALTER TABLE student.guardian_link  SET (autovacuum_analyze_scale_factor = 0, autovacuum_analyze_threshold = 500);
ALTER TABLE student.status_history SET (autovacuum_analyze_scale_factor = 0, autovacuum_analyze_threshold = 500);
ALTER TABLE ref.profile            SET (autovacuum_analyze_scale_factor = 0, autovacuum_analyze_threshold = 500);
