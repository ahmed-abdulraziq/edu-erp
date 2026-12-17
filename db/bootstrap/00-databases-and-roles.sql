-- يُشغَّل مرة واحدة عند أول تشغيل لحاوية PostgreSQL المحلية (compose.yaml).
-- في السحابة يقابله ما تكتبه البنية بالكود، لا هذا الملف.
CREATE DATABASE edu_core;
CREATE DATABASE edu_sis;

-- دور التطبيق بلا BYPASSRLS؛ ترحيلات V0012 (النواة) وV0013 (إدارة الطلاب) تمنحه الصلاحيات.
CREATE ROLE edu_app NOLOGIN NOSUPERUSER NOBYPASSRLS;

-- أدوار الدخول للخدمتين، بكلمات مرور للتطوير المحلي فقط.
CREATE ROLE edu_core_app LOGIN PASSWORD 'dev-only' IN ROLE edu_app;
CREATE ROLE edu_sis_app LOGIN PASSWORD 'dev-only' IN ROLE edu_app;

-- دور التشغيل (اللوحة الداخلية): صلاحيات التطبيق وفوترة المنصة، بلا BYPASSRLS (V0013 في النواة).
CREATE ROLE edu_ops NOLOGIN NOSUPERUSER NOBYPASSRLS IN ROLE edu_app;
CREATE ROLE edu_core_ops LOGIN PASSWORD 'dev-only' IN ROLE edu_ops;
