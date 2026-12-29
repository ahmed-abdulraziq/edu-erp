-- يُشغَّل مرة واحدة عند أول تشغيل لحاوية PostgreSQL المحلية (compose.yaml).
-- في السحابة يقابله ما تكتبه البنية بالكود، لا هذا الملف.
CREATE DATABASE edu_core;
CREATE DATABASE edu_sis;

-- دور التطبيق بلا BYPASSRLS؛ ترحيلات V0012 (النواة) وV0013 (إدارة الطلاب) تمنحه الصلاحيات.
CREATE ROLE edu_app NOLOGIN NOSUPERUSER NOBYPASSRLS;

-- أدوار الدخول للخدمتين، بكلمات مرور للتطوير المحلي فقط.
CREATE ROLE edu_core_app LOGIN PASSWORD 'dev-only' IN ROLE edu_app;
CREATE ROLE edu_sis_app LOGIN PASSWORD 'dev-only' IN ROLE edu_app;

-- دور الموظف المقصور على فروع: صلاحيات التطبيق وعليه سياسات الفرع. تتحول إليه الخدمة في معاملة الطلب ولا ترثه (V0037 في إدارة الطلاب).
CREATE ROLE edu_campus NOLOGIN NOSUPERUSER NOBYPASSRLS IN ROLE edu_app;
GRANT edu_campus TO edu_sis_app WITH INHERIT FALSE, SET TRUE;

-- دور التشغيل (اللوحة الداخلية): صلاحيات التطبيق وفوترة المنصة، بلا BYPASSRLS (V0013 في النواة).
CREATE ROLE edu_ops NOLOGIN NOSUPERUSER NOBYPASSRLS IN ROLE edu_app;
CREATE ROLE edu_core_ops LOGIN PASSWORD 'dev-only' IN ROLE edu_ops;

-- دور ناقل الأحداث: يقرأ platform.outbox وحده في القاعدتين، بلا BYPASSRLS (V0017 في النواة، V0014 في إدارة الطلاب).
CREATE ROLE edu_relay NOLOGIN NOSUPERUSER NOBYPASSRLS;
CREATE ROLE edu_core_relay LOGIN PASSWORD 'dev-only' IN ROLE edu_relay;
CREATE ROLE edu_sis_relay LOGIN PASSWORD 'dev-only' IN ROLE edu_relay;
