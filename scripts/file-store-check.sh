#!/usr/bin/env bash
# مخزن الملفات والفاحص كما في الإنتاج: مخزن بواجهة S3 (MinIO)، وClamAV بالقيود نفسها التي في infra/k8s/base/clamav.yaml
# (بلا root، ونظام ملفات للقراءة فقط، وقاعدة الفيروسات منسوخة من الصورة). ويشغّل:
#   1) اختبارات الملفات والوثائق كلها، ومنها الاختبار الذي يُتخطى بلا هذين الخادمين.
#   2) فحص الاستعادة edu-tenant-restore files على المخزن نفسه: سليم، ثم ملف ناقص، ثم ملف متغير.
#
# يحتاج قاعدة الاختبار (scripts/test-db.sh) ومشروعًا مبنيًا (CONFIG=Release في CI). يحذف حاوياته عند الخروج.
set -euo pipefail
cd "$(dirname "$0")/.."

MINIO_IMAGE="${MINIO_IMAGE:-mirror.gcr.io/bitnamilegacy/minio:latest}"
CLAMAV_IMAGE="${CLAMAV_IMAGE:-mirror.gcr.io/clamav/clamav:stable}"
CONFIG="${CONFIG:-Debug}"
# المنافذ الثابتة أقل من 32768: ما فوقه يوزّعه لينكس على الاتصالات الخارجة، فقد يكون مشغولًا قبلنا
S3_PORT="${S3_PORT:-19000}"
CLAMAV_PORT="${CLAMAV_PORT:-13310}"
export PGHOST="${PGHOST:-localhost}" PGPORT="${PGPORT:-5432}" PGUSER="${PGUSER:-postgres}" PGPASSWORD="${PGPASSWORD:-postgres}"
DBNAME=edu_files_check
BUCKET=edu-erp-test

cleanup() {
  docker rm -fv edu-files-minio edu-files-clamav >/dev/null 2>&1 || true
  docker volume rm -f edu-files-signatures >/dev/null 2>&1 || true
  psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $DBNAME WITH (FORCE)" 2>/dev/null || true
}
trap cleanup EXIT
cleanup

echo "== MinIO and ClamAV"
docker run -d --name edu-files-minio -p "127.0.0.1:$S3_PORT:9000" \
  -e MINIO_ROOT_USER=minioadmin -e MINIO_ROOT_PASSWORD=minioadmin -e MINIO_DEFAULT_BUCKETS=$BUCKET "$MINIO_IMAGE" >/dev/null
docker run --rm --user 0 --entrypoint sh -v edu-files-signatures:/signatures "$CLAMAV_IMAGE" \
  -c 'cp /var/lib/clamav/* /signatures/ && chown -R 100:101 /signatures'
docker run -d --name edu-files-clamav -p "127.0.0.1:$CLAMAV_PORT:3310" \
  --user 100:101 --read-only --cap-drop ALL --security-opt no-new-privileges \
  -v edu-files-signatures:/var/lib/clamav --tmpfs /tmp:uid=100,gid=101 --tmpfs /var/log/clamav:uid=100,gid=101 \
  -e CLAMAV_NO_FRESHCLAMD=true --entrypoint /init-unprivileged "$CLAMAV_IMAGE" >/dev/null
ready() { # الاسم، والأمر
  for _ in $(seq 1 120); do
    if eval "$2" >/dev/null 2>&1; then echo "   $1 ready"; return 0; fi
    sleep 1
  done
  docker logs "edu-files-$1" 2>&1 | tail -30
  echo "$1 did not become ready" >&2
  return 1
}
ready minio "curl -sf http://127.0.0.1:$S3_PORT/minio/health/live && docker logs edu-files-minio 2>&1 | grep -q 'Bucket created\|already exists\|$BUCKET'"
ready clamav "docker exec edu-files-clamav clamdscan --ping 1"

echo "== File and document tests against them"
EDU_TEST_S3_ENDPOINT="http://127.0.0.1:$S3_PORT" EDU_TEST_CLAMAV_PORT="$CLAMAV_PORT" \
  dotnet run --no-build -c "$CONFIG" --project tests/EduErp.Api.Tests -- \
  -class EduErp.Api.Tests.FileTests -class EduErp.Api.Tests.DocumentTests

echo "== Restore check (edu-tenant-restore files) against the same store"
OUT=artifacts/file-store; mkdir -p "$OUT"
dotnet build tools/tenant-restore -c Release -o "$OUT/tool" -v quiet -nologo >/dev/null
TENANT=$(cat /proc/sys/kernel/random/uuid)
key() { echo "${1//-/}"; }
s3() { docker exec -i -e MC_CONFIG_DIR=/tmp/mc edu-files-minio mc "$@"; }
s3 alias set store http://127.0.0.1:9000 minioadmin minioadmin >/dev/null
IDS=()
for n in 1 2 3; do
  id=$(cat /proc/sys/kernel/random/uuid); IDS+=("$id")
  head -c $((n * 1000)) /dev/urandom > "$OUT/object-$n"
  s3 pipe "store/$BUCKET/$(key "$TENANT")/$(key "$id")" < "$OUT/object-$n" >/dev/null
  sha=$(sha256sum "$OUT/object-$n" | cut -d' ' -f1)
  sql="${sql:-}INSERT INTO files.file (id, tenant_id, purpose, name, content_type, size_bytes, sha256, stored_sha256, wrapped_key, key_version)
    VALUES ('$id', '$TENANT', 'document', 'x.pdf', 'application/pdf', 1, '\\x$sha', '\\x$sha', '\\x00', 1);"
done
psql -X -q -d postgres -c "CREATE DATABASE $DBNAME TEMPLATE edu_sis_template"
psql -X -q -v ON_ERROR_STOP=1 -d "$DBNAME" -c "$sql"
DB="Host=$PGHOST;Port=$PGPORT;Database=$DBNAME;Username=$PGUSER;Password=$PGPASSWORD;Pooling=false"
files() { # رمز الخروج المتوقع، والوصف
  set +e
  Files__Endpoint="http://127.0.0.1:$S3_PORT" Files__Bucket=$BUCKET Files__Region=us-east-1 Files__AccessKey=minioadmin Files__SecretKey=minioadmin \
    "$OUT/tool/edu-tenant-restore" files --db "$DB" --tenant "$TENANT" > "$OUT/$3.json"
  local code=$?
  set -e
  if [ $code != "$1" ]; then echo "   FAIL  $2 (exit $code)"; cat "$OUT/$3.json"; exit 1; fi
  echo "   OK    $2 (exit $code)"
}
files 0 "three files, all as stored" ok
s3 rm "store/$BUCKET/$(key "$TENANT")/$(key "${IDS[0]}")" >/dev/null
files 4 "a missing file is reported" missing
s3 pipe "store/$BUCKET/$(key "$TENANT")/$(key "${IDS[1]}")" < "$OUT/object-3" >/dev/null
files 4 "a changed file is reported" changed
grep -q "${IDS[0]}" "$OUT/changed.json" && grep -q "${IDS[1]}" "$OUT/changed.json"
rm -f "$OUT"/object-*
echo "OK: the file store, the scanner and the restore check work as deployed."
