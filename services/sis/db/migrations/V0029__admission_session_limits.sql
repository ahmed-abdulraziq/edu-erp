-- ما تفعله جلسة متقدم واحدة محدود في القاعدة: حدود الطلب والمستند تعود صفرًا بحذف المسودة،
-- فكان من يرفع ثم يحذف ثم يعيد يملأ المخزن (الملف المحذوف يبقى فيه مدة نافذة الاستعادة) بجوال واحد.
ALTER TABLE admission.session
    ADD COLUMN uploads smallint NOT NULL DEFAULT 0 CHECK (uploads >= 0),
    ADD COLUMN drafts  smallint NOT NULL DEFAULT 0 CHECK (drafts >= 0);
GRANT UPDATE (uploads, drafts) ON admission.session TO edu_app;
