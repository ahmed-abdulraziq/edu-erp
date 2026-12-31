#!/usr/bin/env bash
# تمرين فقدان المنطقة (docs/runbooks/region-loss-ar.md؛ الهدف RPO 15 دقيقة وRTO 24 ساعة):
#
#   1) المنطقة الأولى تعمل: القاعدتان، والوسيط، ومخزن الملفات، والخدمتان، ومدرستان بيوم من العمل الحقيقي عبر الواجهات.
#   2) المزوّد الثاني: قاعدتان فارغتان تُملآن وتتابعان (region-copy.sh)، والملفات تُنسخ أولًا بأول، والمفاتيح مغلّفة (region-keys.sh).
#   3) يُقاس تأخر النسخة والعمل جارٍ، ثم تُقارن القاعدتان جدولًا جدولًا.
#   4) ينقطع نسخ إحدى القاعدتين ثواني والعمل مستمر، ثم تُقتل المنطقة: تضيع عمليات، والقاعدتان عند لحظتين. هذه أصعب حالة.
#   5) النسخة تصير الأصل، وتُشغَّل الخدمتان بالمفاتيح المفتوحة على وسيط جديد فارغ.
#   6) الناس يكملون: من كان داخلًا يبقى داخلًا، والأرصدة والملفات والحقول الطبية كما كانت، والأرقام لا تتكرر، والمطابقة بلا فروق.
#
# يحتاج docker وdotnet وnode وpsql وgcc. الأدلة في artifacts/region-loss/ ويخرج بغير صفر عند أي اختلاف.
set -euo pipefail
cd "$(dirname "$0")/.."

OUT="$PWD/artifacts/region-loss"
START="2026-09-14T06:00:00Z"
MINIO_IMAGE="${MINIO_IMAGE:-mirror.gcr.io/bitnamilegacy/minio:latest}"
SEM_WAL=logical
MORE_CONTAINERS=(edu-dr-pg edu-dr-mq edu-dr-files-a edu-dr-files-b)
MORE_VOLUMES=()
QUIET_LOGS=1
rm -rf artifacts/region-loss/keys artifacts/region-loss/offline
mkdir -p "$OUT/keys" "$OUT/offline"
step() { printf '\n== %s\n' "$*"; }
now_ms() { date +%s%3N; }

certificate() { "${clock[@]}" openssl req -x509 -newkey rsa:2048 -sha256 -days 90 -nodes -subj "/CN=$1" -keyout "$OUT/keys/$1.key" -out "$OUT/keys/$1.crt" 2>/dev/null; }
region_settings() { # مجلد المفاتيح، ومنفذ المخزن
  CORE_SETTINGS=(Auth__SigningKeys__0__Certificate="$1/signing.crt" Auth__SigningKeys__0__Key="$1/signing.key" Auth__EncryptionKeys__0__Certificate="$1/encryption.crt"
    Auth__EncryptionKeys__0__Key="$1/encryption.key" FieldEncryption__Keys__1="$(cat "$1/core-field.key")")
  SIS_SETTINGS=(FieldEncryption__Keys__1="$(cat "$1/sis-field.key")" Files__Directory= Files__Endpoint="http://127.0.0.1:$2" Files__Bucket=files Files__Region=main Files__AccessKey=minioadmin
    Files__SecretKey=minioadmin EInvoice__PollInterval=00:00:01 Fees__JobsInterval=00:00:02)
}
files() { # الاسم، والمنفذ
  docker run -d --name "$1" --network edu-dr -p "127.0.0.1:$2:9000" -e MINIO_ROOT_USER=minioadmin -e MINIO_ROOT_PASSWORD=minioadmin "$MINIO_IMAGE" >/dev/null
  for _ in $(seq 1 60); do docker exec -e MC_CONFIG_DIR=/tmp/mc "$1" mc alias set here http://127.0.0.1:9000 minioadmin minioadmin >/dev/null 2>&1 && break; sleep 0.5; done
  docker exec -e MC_CONFIG_DIR=/tmp/mc "$1" mc mb -q --ignore-existing here/files >/dev/null
}

before_services() {
  trap 'cleanup; docker network rm edu-dr >/dev/null 2>&1 || true' EXIT
  docker network inspect edu-dr >/dev/null 2>&1 || docker network create edu-dr >/dev/null
  files edu-dr-files-a 59001
  # مفاتيح المنطقة الأولى عشوائية: لا يعمل شيء في الثانية بغير ما عاد من المغلّف
  certificate signing; certificate encryption
  openssl rand -base64 32 > "$OUT/keys/core-field.key"; openssl rand -base64 32 > "$OUT/keys/sis-field.key"
  region_settings "$OUT/keys" 59001
}

step "1) The first region"
. tests/stack/stack.sh
drill() { "${clock[@]}" SEM_PG_PORT="$1" node tests/region/drill.mjs "$2"; }
first() { drill "$SEM_PG_PORT" "$1"; }
first open

step "2) The second provider: databases, files and keys"
files edu-dr-files-b 59002
# كل ما يظهر في الأول يُنسخ في الحال، وما يُحذف فيه يُحذف (وفي السحابة: الإصدارات السابقة محفوظة)
docker exec -e MC_CONFIG_DIR=/tmp/mc edu-dr-files-b mc alias set first http://edu-dr-files-a:9000 minioadmin minioadmin >/dev/null
docker exec -d -e MC_CONFIG_DIR=/tmp/mc edu-dr-files-b mc mirror -q --watch --remove first/files here/files
scripts/region-keys.sh new "$OUT/offline"
tar -C "$OUT/keys" -cf - . | scripts/region-keys.sh wrap "$OUT/offline/recovery.crt" > "$OUT/keys.wrapped"
docker network connect edu-dr edu-sem-pg
docker run -d --name edu-dr-pg --network edu-dr --user postgres -p 55460:5432 -e POSTGRES_PASSWORD=postgres -v "$PWD/db/bootstrap:/docker-entrypoint-initdb.d:ro" \
  -v "$OUT/clock:/clock:ro" -e LD_PRELOAD=/clock/clock.so -e SEM_CLOCK=/clock/offset "$PG_IMAGE" -c max_connections=200 >/dev/null
wait_for "second postgres" docker exec edu-dr-pg env -u LD_PRELOAD psql -h 127.0.0.1 -U postgres -d edu_sis -c 'select 1'
# والنسخة على إصدار قادم لم ينزل على الأصل بعد: عمود، وجدول بصفوفه، وتعديل صفوف قائمة
mkdir -p "$OUT/next"
cat > "$OUT/next/V9001__next_release.sql" <<'SQL'
ALTER TABLE platform.outbox ADD COLUMN drill_note text NOT NULL DEFAULT 'none';
CREATE TABLE platform.drill (id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, name text NOT NULL);
INSERT INTO platform.drill (name) SELECT 'row ' || n FROM generate_series(1, 5) n;
UPDATE platform.outbox SET drill_note = 'released' WHERE published_at IS NOT NULL;
SQL
release() { # الخادم، والقاعدة
  docker run --rm --network edu-dr -v "$PWD/services/$2/db/migrations:/flyway/sql:ro" -v "$OUT/next:/flyway/next:ro" "$FLYWAY_IMAGE" -url="jdbc:postgresql://$1:5432/edu_$2" -user=postgres -password=postgres \
    -locations=filesystem:/flyway/sql,filesystem:/flyway/next migrate > "$OUT/migrate-$1-$2.log" 2>&1
}
release edu-dr-pg core; release edu-dr-pg sis
url() { echo "postgresql://postgres:postgres@$1/edu_$2"; }
copy() { FROM="$(url "localhost:$SEM_PG_PORT" "$2")" SEEN="$(url edu-sem-pg:5432 "$2")" TO="$(url localhost:55460 "$2")" scripts/region-copy.sh "$1"; }
first work & busy=$! # المدرسة تعمل والنسخة تُملأ
copy build core; copy build sis
wait "$busy"

step "3) The copy follows while the schools work"
first lag
release edu-sem-pg core; release edu-sem-pg sis # نزل الإصدار على الأصل والنسخة تتابع
copy refresh core; copy refresh sis
copy status core; copy status sis
first same

step "4) The link of one database breaks, work goes on, then the region is gone"
psql -X -q -d "$(url localhost:55460 sis)" -c "ALTER SUBSCRIPTION edu_copy_main_edu_sis DISABLE"
if copy status sis; then echo "   FAIL  a stopped copy looks healthy" >&2; exit 1; else echo "   OK    a stopped copy raises the alert"; fi
if copy promote core 2> "$OUT/refused.log"; then echo "   FAIL  promoted while the primary answers" >&2; exit 1; else echo "   OK    refused: $(cat "$OUT/refused.log")"; fi
first cut
lost=$(now_ms)
docker kill edu-sem-pg edu-sem-mq edu-dr-files-a >/dev/null
for pid in "${pids[@]}"; do kill -9 "$pid"; done; wait "${pids[@]}" 2>/dev/null || true; pids=()
rm -rf artifacts/region-loss/keys
echo "   the first region is gone: databases, broker, files, services and keys"

step "5) The copy becomes the primary"
mkdir -p "$OUT/keys"
scripts/region-keys.sh unwrap "$OUT/offline/recovery.crt" "$OUT/offline/recovery.key" < "$OUT/keys.wrapped" | tar -C "$OUT/keys" -xf -
copy promote core; copy promote sis
CORE="$(url localhost:55460 core)" SIS="$(url localhost:55460 sis)" scripts/region-copy.sh compare > "$OUT/compare.log"; sed -n '1,6p;$p' "$OUT/compare.log"
docker run -d --name edu-dr-mq -p 5674:5672 "$MQ_IMAGE" >/dev/null
wait_for "second broker" broker_ready edu-dr-mq
region_settings "$OUT/keys" 59002
# العنوان العام نفسه، كما ينتقل به DNS: رموز الدخول القائمة صادرة باسمه
start_services 55460 "$SEM_CORE_PORT" "$SEM_SIS_PORT" 5674 -second

step "6) People carry on"
DRILL_LOST_AT="$lost" drill 55460 after
