#!/usr/bin/env bash
# يبني قالبي قاعدتي الاختبار من ملفات الترحيل بـ Flyway (صورة Docker).
# الاختبارات تنسخ منهما قاعدة مؤقتة لكل اختبار (tests/EduErp.Database.Tests).
#   PGHOST/PGPORT/PGUSER/PGPASSWORD تحدد الخادم (الافتراضي localhost:5432 postgres/postgres)
set -euo pipefail
cd "$(dirname "$0")/.."

: "${PGHOST:=localhost}" "${PGPORT:=5432}" "${PGUSER:=postgres}" "${PGPASSWORD:=postgres}"
export PGHOST PGPORT PGUSER PGPASSWORD
FLYWAY_IMAGE="${FLYWAY_IMAGE:-flyway/flyway:13-alpine}"

for product in core sis; do
  db="edu_${product}_template"
  psql -X -q -d postgres -c "DROP DATABASE IF EXISTS ${db} WITH (FORCE)" -c "CREATE DATABASE ${db}"
  docker run --rm --network host \
    -v "$PWD/services/${product}/db/migrations:/flyway/sql:ro" \
    "$FLYWAY_IMAGE" \
    -url="jdbc:postgresql://${PGHOST}:${PGPORT}/${db}" -user="$PGUSER" -password="$PGPASSWORD" \
    -locations=filesystem:/flyway/sql -validateMigrationNaming=true migrate \
    | grep -E "Successfully applied|ERROR" | sed "s/^/${db}: /"
done
