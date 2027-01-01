-- core-data-model.sql baseline, part 1: schemas
-- =====================================================================
-- نموذج بيانات نواة المنصة (Platform Core) — الإصدار 0.4
-- Platform Core data model — PostgreSQL 16
--
-- مرجع: docs/architecture-v2-ar.md (الأقسام 2، 3، 5، 6، 7، 10، 11، 14)
-- الشرح: docs/core-data-model-ar.md
--
-- قواعد عامة:
--   * كل وحدة (module) داخل النواة لها schema خاصة بها، ولا تقرأ جداول غيرها
--     إلا عبر المفاتيح الأجنبية الموضحة هنا (داخل نفس قاعدة النواة فقط).
--   * المعرّفات UUID (يولّدها التطبيق بصيغة UUIDv7؛ القيمة الافتراضية هنا للتجربة).
--   * كل الأوقات timestamptz بتوقيت UTC.
--   * السجلات ذات الصلاحية الزمنية تستخدم valid_from / valid_to مع قيود استبعاد
--     تمنع التداخل.
--   * عمود version يُزاد مع كل تعديل، ويُرسل مع كل حدث (القسم 6.1).
-- =====================================================================

CREATE EXTENSION IF NOT EXISTS btree_gist;
CREATE EXTENSION IF NOT EXISTS citext;

CREATE SCHEMA identity;   -- الهوية والوصول
CREATE SCHEMA org;        -- المؤسسات والمستأجرون
CREATE SCHEMA commerce;   -- حسابات العملاء والاشتراكات والصلاحيات
CREATE SCHEMA sharing;    -- علاقات الخدمة ومشاركة البيانات
CREATE SCHEMA notify;     -- الإشعارات
CREATE SCHEMA audit;      -- التدقيق
CREATE SCHEMA platform;   -- Outbox / Inbox
