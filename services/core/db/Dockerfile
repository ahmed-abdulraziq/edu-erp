# ترحيلات قاعدة النواة لـ Kubernetes (مهمة migrate-core في infra/k8s). يُبنى من جذر المستودع.
# cloud/: استدعاء قبل الترحيل يُنشئ الأدوار المشتركة في القاعدة المُدارة (محليًا يُنشئها db/bootstrap).
FROM flyway/flyway:13-alpine
COPY services/core/db/migrations /flyway/sql
COPY db/cloud /flyway/cloud
ENV FLYWAY_LOCATIONS=filesystem:/flyway/sql,filesystem:/flyway/cloud
USER 10001
