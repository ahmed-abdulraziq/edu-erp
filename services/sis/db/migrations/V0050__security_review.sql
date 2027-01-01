-- من المراجعة الأمنية الداخلية (docs/security-review-ar.md).

-- دالة تعمل بصلاحية مالكها لا ينفذها إلا من مُنحها. PostgreSQL يمنح التنفيذ للكل عند الإنشاء، فيُسحب هنا مما فات،
-- ويمنع اختبار قاعدة البيانات أن يعود. ودوال المشغّلات تعمل بصلاحية من ينشئ المشغّل، فلا يحتاجها أحد بعده.
REVOKE EXECUTE ON FUNCTION lifecycle.open_deletions(), lifecycle.waiting_exports(timestamptz), ref.follow_merge(), ref.surviving_guardian(), ref.surviving_person(),
    student.check_limit(), student.follow_campus(), student.follow_section() FROM PUBLIC;
