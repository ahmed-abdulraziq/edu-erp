# المنظومة الحقيقية بساعة متحركة، لمحاكاة الفصل ولاختبارات الأحمال: PostgreSQL وRabbitMQ وMailpit، والنواة وإدارة الطلاب
# (Release)، كلها بساعة واحدة (clock.c). يُستدعى بـ source من جذر المستودع بعد تعريف:
#   OUT            مجلد السجلات والنتائج
#   START          أول وقت للساعة
#   SIS_SETTINGS   إعدادات إدارة الطلاب الخاصة بالمشغّل (مصفوفة NAME=value)
#   QUIET_LOGS     إن عُرّف: التحذيرات والأخطاء وحدها في السجلات، كالإنتاج تحت الحمل
#   MORE_CONTAINERS وMORE_VOLUMES  ما يضيفه المشغّل ويُحذف معها
#   before_services  دالة تُستدعى قبل تشغيل الخدمتين، والساعة جاهزة
#   SEM_ARCHIVE    off لمن لا يستعيد، فلا يُحفظ سجل القاعدة
#   SEM_WAL        logical لمن ينسخ القاعدتين نسخًا منطقيًا
# ثم "${clock[@]}" أمر... يشغّل أمرًا بالساعة نفسها، وstart_services تشغّل الخدمتين مرة أخرى على منافذ وقاعدة أخرى.
# KEEP=1 يبقي الحاويات بعد الخروج.
# منافذه وحاوياته له وحده: لا يمس قواعد التطوير المحلية.

PG_IMAGE="${SEM_PG_IMAGE:-postgres:16}" # مبنية على glibc: clock.so نفسها تُحمَّل فيها
MQ_IMAGE="${SEM_MQ_IMAGE:-rabbitmq:4.4-management-alpine}"
MAIL_IMAGE="${SEM_MAIL_IMAGE:-axllent/mailpit:v1.35.1}"
FLYWAY_IMAGE="${FLYWAY_IMAGE:-flyway/flyway:13-alpine}"
# المنافذ الثابتة أقل من 32768: ما فوقه يوزّعه لينكس على الاتصالات الخارجة، فقد يكون مشغولًا قبلنا
export SEM_PG_PORT=15450 SEM_SCRATCH_PORT=15451 SEM_CORE_PORT=8181 SEM_SIS_PORT=8182 SEM_MAIL_PORT=8125 SEM_OUT="$OUT" SEM_PG_IMAGE="$PG_IMAGE"

containers=(edu-sem-pg edu-sem-scratch edu-sem-mq edu-sem-mail edu-sem-gateway "${MORE_CONTAINERS[@]}")
volumes=(edu-sem-wal edu-sem-backup "${MORE_VOLUMES[@]}")
pids=()
cleanup() {
  for pid in "${pids[@]}"; do kill "$pid" 2>/dev/null || true; done
  for _ in $(seq 1 20); do kill -0 "${pids[@]}" 2>/dev/null || break; sleep 0.25; done
  for pid in "${pids[@]}"; do kill -9 "$pid" 2>/dev/null || true; done
  if [ -z "${KEEP:-}" ]; then
    docker rm -fv "${containers[@]}" >/dev/null 2>&1 || true
    docker volume rm -f "${volumes[@]}" >/dev/null 2>&1 || true
  fi
}
trap cleanup EXIT
docker rm -fv "${containers[@]}" >/dev/null 2>&1 || true
docker volume rm -f "${volumes[@]}" >/dev/null 2>&1 || true
mkdir -p "$OUT/clock" "$OUT/home"
rm -f "$OUT"/*.json "$OUT"/*.log

echo "== Clock at $START, database, broker and mail"
gcc -shared -fPIC -O2 -Wall -Werror -o "$OUT/clock/clock.so" tests/stack/clock.c
python3 -c 'import struct,sys; sys.stdout.buffer.write(struct.pack("<q", int(sys.argv[1])))' "$(( $(date -d "$START" +%s) - $(date +%s) ))" > "$OUT/clock/offset"
docker volume create edu-sem-wal >/dev/null
docker volume create edu-sem-backup >/dev/null
docker run --rm -v edu-sem-wal:/archive -v edu-sem-backup:/backup "$PG_IMAGE" chown postgres:postgres /archive /backup
# SEM_PG_HOST_NET: على شبكة الجهاز مباشرة. وسيط منافذ Docker ينسخ كل رزمة، وهذه تكلفة لا وجود لها في الإنتاج (اختبار الأحمال)
pg_net=(-p "$SEM_PG_PORT:5432")
[ -n "${SEM_PG_HOST_NET:-}" ] && pg_net=(--network host -e PGPORT="$SEM_PG_PORT") && SEM_PG_ARGS="${SEM_PG_ARGS:-} -c listen_addresses=localhost"
docker run -d --name edu-sem-pg --user postgres "${pg_net[@]}" -e POSTGRES_PASSWORD=postgres \
  -v "$PWD/db/bootstrap:/docker-entrypoint-initdb.d:ro" -v edu-sem-wal:/archive -v edu-sem-backup:/backup \
  -v "$OUT/clock:/clock:ro" -e LD_PRELOAD=/clock/clock.so -e SEM_CLOCK=/clock/offset \
  "$PG_IMAGE" ${SEM_PG_ARGS:-} -c max_connections=200 -c "wal_level=${SEM_WAL:-replica}" -c "archive_mode=${SEM_ARCHIVE:-on}" -c 'archive_command=test ! -f /archive/%f && cp %p /archive/%f' >/dev/null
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
# من السجل لا بأمر داخل الحاوية: أمر يسبق الوسيط يكتب ملف سرّه بمالك آخر فلا يقوم
broker_ready() { [[ "$(docker logs "$1" 2>&1)" == *"Server startup complete"* ]]; }
wait_for postgres docker exec edu-sem-pg env -u LD_PRELOAD psql -h 127.0.0.1 -U postgres -d edu_sis -c 'select 1'
migrations=()
for product in core sis; do
  docker run --rm --network host -v "$PWD/services/${product}/db/migrations:/flyway/sql:ro" "$FLYWAY_IMAGE" \
    -url="jdbc:postgresql://localhost:${SEM_PG_PORT}/edu_${product}" -user=postgres -password=postgres \
    -locations=filesystem:/flyway/sql migrate > "$OUT/migrate-$product.log" 2>&1 &
  migrations+=($!)
done
for job in "${migrations[@]}"; do wait "$job" || { grep -h "ERROR\|Message" "$OUT"/migrate-*.log >&2; exit 1; }; done
grep -h "Successfully applied" "$OUT"/migrate-*.log
wait_for rabbitmq broker_ready edu-sem-mq

echo "== Core and SIS on the moving clock"
quiet=()
[ -z "${QUIET_LOGS:-}" ] || quiet=(Logging__LogLevel__Default=Warning)
clock=(env "LD_PRELOAD=$OUT/clock/clock.so" "SEM_CLOCK=$OUT/clock/offset" "HOME=$OUT/home")
# عمر الاتصال (ساعة) ومهلة فتحه (15 ثانية) يُقاسان بساعة اليوم: قفزة يوم تنهي كل الاتصالات معًا، وتُسقط ما كان يُفتح لحظتها
db() { echo "Host=localhost;Port=$1;Database=edu_$2;Username=edu_$2_$3;Password=dev-only;Connection Lifetime=0;Timeout=0"; }
start_services() { # منفذ القاعدة، والنواة، وإدارة الطلاب، والوسيط، ولاحقة السجلين
  local pg="$1" core="http://localhost:$2" sis="http://localhost:$3" mq="amqp://guest:guest@localhost:$4/" log="${5:-}"
  "${clock[@]}" "${quiet[@]}" ASPNETCORE_ENVIRONMENT=Development ForwardedHeaders__KnownNetworks=127.0.0.0/8,::1/128 Messaging__Uri="$mq" Auth__Issuer="$core/" \
    ConnectionStrings__Core="$(db "$pg" core app)" ConnectionStrings__CoreOps="$(db "$pg" core ops)" ConnectionStrings__CoreRelay="$(db "$pg" core relay)" Notifications__Smtp__Port=1125 \
    Billing__MoyasarUrl="$core/dev/moyasar/" Billing__PublicApiUrl="$core/" "${CORE_SETTINGS[@]}" \
    services/core/src/EduErp.Core.Api/bin/Release/net10.0/EduErp.Core.Api --contentRoot "$PWD"/services/core/src/EduErp.Core.Api --urls "$core" > "$OUT/core$log.log" 2>&1 &
  pids+=($!)
  "${clock[@]}" "${quiet[@]}" ASPNETCORE_ENVIRONMENT=Development ForwardedHeaders__KnownNetworks=127.0.0.0/8,::1/128 Messaging__Uri="$mq" Auth__Issuer="$core/" Core__BaseUrl="$core/" \
    ConnectionStrings__Sis="$(db "$pg" sis app)" ConnectionStrings__SisRelay="$(db "$pg" sis relay)" \
    Payments__MoyasarUrl="$sis/dev/moyasar/" Payments__PublicApiUrl="$sis/" "${SIS_SETTINGS[@]}" \
    services/sis/src/EduErp.Sis.Api/bin/Release/net10.0/EduErp.Sis.Api --contentRoot "$PWD"/services/sis/src/EduErp.Sis.Api --urls "$sis" > "$OUT/sis$log.log" 2>&1 &
  pids+=($!)
  wait_for core curl -sf "$core/health/ready"
  wait_for sis curl -sf "$sis/health/ready"
}
# بعد المحاكاة: ما فشل في الخدمتين ولا يراه أحد في الشاشات. المتوقع وحده يمر: تعبير يطابق «الرسالة | الاستثناء | أول ما في مساره».
no_silent_failures() {
  local found
  found="$(cat "$OUT"/core*.log "$OUT"/sis*.log | awk '
    function out() { if (line != "") print line; line = ""; n = 0 }
    /^[a-z]+: /{ out(); if (/^fail:|^crit:/) n = 1; next }
    n == 1 { line = $0; n = 2; next } n == 2 { line = line " | " $0; n = 3; next }
    n >= 3 && /^ +at / && n < 11 { line = line " | " $0; n++ } END { out() }' | sed 's/  */ /g' | { grep -Ev "${1:-^$}" || true; } | sort | uniq -c)"
  [ -z "$found" ] || { printf 'أعطال في الخلفية:\n%s\n' "${found// | /$'\n'      }"; return 1; }
}
if declare -F before_services >/dev/null; then before_services; fi
start_services "$SEM_PG_PORT" "$SEM_CORE_PORT" "$SEM_SIS_PORT" 5673
