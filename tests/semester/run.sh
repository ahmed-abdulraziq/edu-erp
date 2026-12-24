#!/usr/bin/env bash
# محاكاة فصل دراسي كامل (معيار الخروج 8 من الشريحة 1أ) على المنظومة الحقيقية بساعة متحركة:
# PostgreSQL وRabbitMQ والنواة وإدارة الطلاب كما تعمل في الإنتاج، ومعها ساعة واحدة تتقدم يومًا بيوم (clock.c).
# مدرستان من منتصف أغسطس إلى 7 يناير: استيراد، وأرصدة افتتاحية، وإصدار آلي، ودفع، وتذكير، وحضور، وانسحاب، ثم إقفال الفصل.
# وفي يوم إصدار القسط الثاني تمرين استعادة: نسخة كاملة قبل اليوم، وخطأ بعده، ومدرسة تعود إلى آخر اليوم وتكمل عملها.
# كل رقم يُقارن بدفتر مستقل (ledger.mjs) لا يقرأ من المنتج شيئًا.
#
#   tests/semester/run.sh            الفصل كله. UNTIL=2026-09-20 يتوقف عند يوم، وKEEP=1 يبقي الحاويات.
#
# يحتاج docker وdotnet وnode وpsql وgcc. لا يمس قواعد التطوير المحلية: منافذه وحاوياته له وحده.
set -euo pipefail
cd "$(dirname "$0")/../.."

PG_IMAGE="${SEM_PG_IMAGE:-postgres:16}" # مبنية على glibc: clock.so نفسها تُحمَّل فيها
MQ_IMAGE="${SEM_MQ_IMAGE:-rabbitmq:4.4-management-alpine}"
MAIL_IMAGE="${SEM_MAIL_IMAGE:-axllent/mailpit:v1.35.1}"
FLYWAY_IMAGE="${FLYWAY_IMAGE:-flyway/flyway:13-alpine}"
OUT="$PWD/artifacts/semester"
START="2026-08-16T06:00:00Z" # أسبوع التجهيز قبل أول يوم دراسي
export SEM_PG_PORT=55450 SEM_SCRATCH_PORT=55451 SEM_CORE_PORT=8181 SEM_SIS_PORT=8182 SEM_MAIL_PORT=8125 SEM_OUT="$OUT" SEM_PG_IMAGE="$PG_IMAGE"

pids=()
cleanup() {
  for pid in "${pids[@]}"; do kill "$pid" 2>/dev/null || true; done
  for _ in $(seq 1 20); do kill -0 "${pids[@]}" 2>/dev/null || break; sleep 0.25; done
  for pid in "${pids[@]}"; do kill -9 "$pid" 2>/dev/null || true; done
  if [ -z "${KEEP:-}" ]; then
    docker rm -f edu-sem-pg edu-sem-scratch edu-sem-mq edu-sem-mail >/dev/null 2>&1 || true
    docker volume rm -f edu-sem-wal edu-sem-backup >/dev/null 2>&1 || true
  fi
}
trap cleanup EXIT
docker rm -f edu-sem-pg edu-sem-scratch edu-sem-mq edu-sem-mail >/dev/null 2>&1 || true
docker volume rm -f edu-sem-wal edu-sem-backup >/dev/null 2>&1 || true
mkdir -p artifacts/semester/clock artifacts/semester/home
rm -f artifacts/semester/*.json artifacts/semester/*.log

echo "== Clock at $START, database, broker and mail"
gcc -shared -fPIC -O2 -Wall -Werror -o "$OUT/clock/clock.so" tests/semester/clock.c
python3 -c 'import struct,sys; sys.stdout.buffer.write(struct.pack("<q", int(sys.argv[1])))' "$(( $(date -d "$START" +%s) - $(date +%s) ))" > "$OUT/clock/offset"
docker volume create edu-sem-wal >/dev/null
docker volume create edu-sem-backup >/dev/null
docker run --rm -v edu-sem-wal:/archive -v edu-sem-backup:/backup "$PG_IMAGE" chown postgres:postgres /archive /backup
docker run -d --name edu-sem-pg --user postgres -p "$SEM_PG_PORT:5432" -e POSTGRES_PASSWORD=postgres \
  -v "$PWD/db/bootstrap:/docker-entrypoint-initdb.d:ro" -v edu-sem-wal:/archive -v edu-sem-backup:/backup \
  -v "$OUT/clock:/clock:ro" -e LD_PRELOAD=/clock/clock.so -e SEM_CLOCK=/clock/offset \
  "$PG_IMAGE" -c max_connections=200 -c wal_level=replica -c archive_mode=on -c 'archive_command=test ! -f /archive/%f && cp %p /archive/%f' >/dev/null
docker run -d --name edu-sem-mq -p 5673:5672 "$MQ_IMAGE" >/dev/null
docker run -d --name edu-sem-mail -p 1125:1025 -p "$SEM_MAIL_PORT:8025" "$MAIL_IMAGE" >/dev/null
dotnet build edu-erp.slnx -c Release -v quiet -nologo > "$OUT/build.log" 2>&1 || { grep -E "error" "$OUT/build.log" | head; exit 1; }

wait_for() { # الاسم، ثم أمر ينجح حين يجهز
  local name="$1"; shift
  for _ in $(seq 1 240); do
    for pid in "${pids[@]}"; do kill -0 "$pid" 2>/dev/null || { echo "a service stopped while waiting for $name; see $OUT" >&2; return 1; }; done
    if "$@" >/dev/null 2>&1; then return 0; fi
    sleep 0.5
  done
  echo "$name did not become ready" >&2
  return 1
}
wait_for postgres docker exec edu-sem-pg env -u LD_PRELOAD psql -h 127.0.0.1 -U postgres -d edu_sis -c 'select 1'
for product in core sis; do
  docker run --rm --network host -v "$PWD/services/${product}/db/migrations:/flyway/sql:ro" "$FLYWAY_IMAGE" \
    -url="jdbc:postgresql://localhost:${SEM_PG_PORT}/edu_${product}" -user=postgres -password=postgres \
    -locations=filesystem:/flyway/sql migrate > "$OUT/migrate-$product.log" 2>&1 &
done
wait %1 %2 2>/dev/null || wait
grep -h "Successfully applied" "$OUT"/migrate-*.log
wait_for rabbitmq docker exec edu-sem-mq rabbitmq-diagnostics -q check_port_connectivity

echo "== Core and SIS on the moving clock"
clock=(env "LD_PRELOAD=$OUT/clock/clock.so" "SEM_CLOCK=$OUT/clock/offset" "HOME=$OUT/home")
db() { echo "Host=localhost;Port=$SEM_PG_PORT;Database=edu_$1;Username=edu_$1_$2;Password=dev-only"; }
"${clock[@]}" ASPNETCORE_ENVIRONMENT=Development Messaging__Uri=amqp://guest:guest@localhost:5673/ Auth__Issuer="http://localhost:$SEM_CORE_PORT/" \
  ConnectionStrings__Core="$(db core app)" ConnectionStrings__CoreOps="$(db core ops)" ConnectionStrings__CoreRelay="$(db core relay)" Notifications__Smtp__Port=1125 \
  services/core/src/EduErp.Core.Api/bin/Release/net10.0/EduErp.Core.Api --contentRoot "$PWD"/services/core/src/EduErp.Core.Api --urls "http://localhost:$SEM_CORE_PORT" > "$OUT/core.log" 2>&1 &
pids+=($!)
"${clock[@]}" ASPNETCORE_ENVIRONMENT=Development Messaging__Uri=amqp://guest:guest@localhost:5673/ Auth__Issuer="http://localhost:$SEM_CORE_PORT/" Core__BaseUrl="http://localhost:$SEM_CORE_PORT/" \
  ConnectionStrings__Sis="$(db sis app)" ConnectionStrings__SisRelay="$(db sis relay)" \
  Payments__MoyasarUrl="http://localhost:$SEM_SIS_PORT/dev/moyasar/" Payments__PublicApiUrl="http://localhost:$SEM_SIS_PORT/" \
  Fees__JobsInterval=00:00:00.150 Students__JobsInterval=00:00:02 EInvoice__PollInterval=00:00:00.500 EInvoice__MaxUploadsPerSecond=200 \
  services/sis/src/EduErp.Sis.Api/bin/Release/net10.0/EduErp.Sis.Api --contentRoot "$PWD"/services/sis/src/EduErp.Sis.Api --urls "http://localhost:$SEM_SIS_PORT" > "$OUT/sis.log" 2>&1 &
pids+=($!)
wait_for core curl -sf "http://localhost:$SEM_CORE_PORT/health/ready"
wait_for sis curl -sf "http://localhost:$SEM_SIS_PORT/health/ready"

"${clock[@]}" node tests/semester/simulate.mjs
