#!/usr/bin/env bash
# اختبار الأحمال قبل التشغيل التجريبي (docs/quality-targets-ar.md، القسمان 3 و12): مدرستا التجربة ×3، أي ست مدارس بـ 18,000 طالب،
# والمنظومة كلها بنسخ Release خلف البوابة نفسها (nginx بإعداداتها)، وساعتها تنتقل إلى اليوم المقصود (tests/stack):
# أول أسبوع (الدخول)، وصباح الحضور، ويوم إصدار القسط، ويوم الاستحقاق. الحمل من k6 على البوابة كما يصل المستخدم.
#
#   tests/load/pilot.sh              ONLY=login,morning,issue,due يختار، وSCHOOLS وSTUDENTS للحجم، وSECONDS_EACH لمدة كل حمل.
#
# النتائج في artifacts/load-pilot. يحتاج ما تحتاجه tests/semester، وk6 (K6=مساره).
set -euo pipefail
cd "$(dirname "$0")/../.."

OUT="$PWD/artifacts/load-pilot"
START="2026-08-16T06:00:00Z"
export K6="${K6:-k6}" GATEWAY_PORT=8180
"$K6" version >/dev/null
# الإصدار الآلي يُفحص كل ثانيتين بدل عشر دقائق ليبدأ في وقت الاختبار. والرفع بإعداد الإنتاج، ورد المحوّل الوهمي بزمن الهيئة (0.4 ث)
CORE_SETTINGS=()
SIS_SETTINGS=(Fees__JobsInterval=00:00:02 EInvoice__StubLatency=00:00:00.400)
QUIET_LOGS=1
. tests/stack/stack.sh

echo "== Gateway"
docker rm -fv edu-sem-gateway >/dev/null 2>&1 || true
sed "s/listen 8080;/listen $GATEWAY_PORT;/" infra/nginx/web.conf > "$OUT/gateway.conf"
docker run -d --name edu-sem-gateway --network host \
  -e NGINX_ENTRYPOINT_LOCAL_RESOLVERS=1 -e NGINX_ENVSUBST_FILTER='^(NGINX_LOCAL_RESOLVERS|TRUSTED_PROXY_CIDR|CORE_API_ADDRESS|SIS_API_ADDRESS|OTEL_COLLECTOR_ADDRESS)$' \
  -e TRUSTED_PROXY_CIDR=127.0.0.1/32 -e CORE_API_ADDRESS="127.0.0.1:$SEM_CORE_PORT" -e SIS_API_ADDRESS="127.0.0.1:$SEM_SIS_PORT" -e OTEL_COLLECTOR_ADDRESS=127.0.0.1:4318 \
  -v "$PWD/infra/nginx/api-upstreams.conf.template:/etc/nginx/templates/api-upstreams.conf.template:ro" \
  -v "$OUT/gateway.conf:/etc/nginx/templates/default.conf.template:ro" \
  -v "$PWD/infra/nginx/api-proxy.conf:/etc/nginx/edu/api-proxy.conf:ro" -v "$PWD/infra/nginx/security-headers.conf:/etc/nginx/edu/security-headers.conf:ro" \
  "${SEM_NGINX_IMAGE:-nginxinc/nginx-unprivileged:1.29-alpine}" >/dev/null
wait_for gateway curl -sf "http://localhost:$GATEWAY_PORT/api/sis/health/ready"

"${clock[@]}" node tests/load/pilot.mjs
