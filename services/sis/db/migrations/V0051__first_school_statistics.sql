-- إحصاءات تعرف المدرسة الجديدة من أيامها الأولى.
--
-- القاعدة تحدّث إحصاءات الجدول بعد عدد من الصفوف الجديدة: 500 و2% من حجمه. ومدرسة واحدة لا تبلغ ذلك في جداول عددها فيها
-- صغير (إعلان نتيجة لكل شعبة وفصل، ومواد القالب وبنوده، والشعب)، فتبقى مجهولة، ويقدّرها المخطِّط بصف واحد، ويمر على
-- صفوفها كلها حيث يكفيه المفتاح. وجده عرض النتائج بـ 3,000 طالب في مدرسة نشرت لأول مرة.
--
-- الصغيرة: عتبة أقل مما تضيفه مدرسة، بلا نسبة. تحديث إحصاءاتها أجزاء من الثانية.
ALTER TABLE academic.section             SET (autovacuum_analyze_scale_factor = 0, autovacuum_analyze_threshold = 50);
ALTER TABLE academic.teaching_assignment SET (autovacuum_analyze_scale_factor = 0, autovacuum_analyze_threshold = 50);
ALTER TABLE assessment.release           SET (autovacuum_analyze_scale_factor = 0, autovacuum_analyze_threshold = 50);
ALTER TABLE assessment.plan              SET (autovacuum_analyze_scale_factor = 0, autovacuum_analyze_threshold = 50);
ALTER TABLE assessment.item              SET (autovacuum_analyze_scale_factor = 0, autovacuum_analyze_threshold = 200);
-- وما يكبر مع السنين: نسبة أقل، فلا يُحلَّل كل دقيقة، ولا تنتظره مدرسة فصلًا.
ALTER TABLE assessment.sheet             SET (autovacuum_analyze_scale_factor = 0.005, autovacuum_analyze_threshold = 200);
ALTER TABLE assessment.conduct           SET (autovacuum_analyze_scale_factor = 0.005, autovacuum_analyze_threshold = 500);
ALTER TABLE attendance.session           SET (autovacuum_analyze_scale_factor = 0.005, autovacuum_analyze_threshold = 100);
ALTER TABLE assessment.score             SET (autovacuum_analyze_scale_factor = 0.002, autovacuum_analyze_threshold = 5000);
ALTER TABLE attendance.entry             SET (autovacuum_analyze_scale_factor = 0.002, autovacuum_analyze_threshold = 5000);
