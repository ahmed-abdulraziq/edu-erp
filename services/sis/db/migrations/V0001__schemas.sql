-- sis-data-model.sql baseline, part 1: schemas
-- =====================================================================
-- نموذج بيانات إدارة الطلاب (Student Management) — الإصدار 0.3
-- Student Management data model — PostgreSQL 16, its own database
--
-- مرجع: docs/phase1-ar.md (القواعد المعتمدة للرسوم في القسم 4.3)
--       docs/events-catalog-ar.md و docs/contracts/asyncapi.yaml (الأحداث التي يُنتجها)
--       docs/core-data-model.sql (النواة: الأشخاص، الملفات، الصلاحيات)
-- الشرح: docs/sis-data-model-ar.md
--
-- قواعد عامة (كما في نموذج النواة):
--   * كل جدول تشغيلي فيه tenant_id، والمفاتيح الأجنبية داخل المستأجر مركّبة (tenant_id, id).
--   * أمان مستوى الصفوف على كل جدول فيه tenant_id (القسم الأخير).
--   * لا مفاتيح أجنبية إلى قاعدة النواة: معرّفات النواة (person_id, profile_id) مراجع منطقية،
--     ونسخها المحلية في schema "ref" تُحدَّث من أحداث النواة فقط.
--   * المبالغ numeric(14,2)، والعملة عملة المدرسة الواحدة (fees.settings).
-- =====================================================================

CREATE EXTENSION IF NOT EXISTS btree_gist;

CREATE SCHEMA ref;         -- نسخ مرجعية من النواة (للقراءة فقط)
CREATE SCHEMA academic;    -- الهيكل الأكاديمي
CREATE SCHEMA student;     -- الطلاب والتسجيل وأولياء الأمور
CREATE SCHEMA attendance;  -- الحضور
CREATE SCHEMA fees;        -- الرسوم والفوترة والتحصيل
CREATE SCHEMA einvoice;    -- التكامل مع منظومة فاتورة (ZATCA)
CREATE SCHEMA assessment;  -- التقييم والنتائج (1ب)
CREATE SCHEMA family;      -- فهرس عائلات المجموعة (1ب)
CREATE SCHEMA platform;    -- Outbox / Inbox / الترقيم

CREATE FUNCTION platform.current_tenant() RETURNS uuid LANGUAGE sql STABLE AS $$
    SELECT nullif(current_setting('app.tenant_id', true), '')::uuid
$$;
