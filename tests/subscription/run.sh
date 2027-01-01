#!/usr/bin/env bash
# عام اشتراك كامل وما بعده على المنظومة الحقيقية بساعة متحركة (معيار الخروج 7 من الشريحة 1ب): يومًا بيوم من التعاقد في أغسطس 2026
# حتى حذف مدرسة في يونيو 2028. ثلاث مدارس: تدفع، وتتأخر ثم تعود، وتنتهي. وكل يوم يُقارن ما في المنتج بدفتر مستقل (ledger.mjs).
#
#   tests/subscription/run.sh          العام كله. SHOTS=1 يلتقط الشاشات في artifacts/1b-stage6، وKEEP=1 يبقي الحاويات.
#
# يحتاج docker وdotnet وnode وpsql وgcc وunzip. لا يمس قواعد التطوير المحلية: منافذه وحاوياته له وحده.
set -euo pipefail
cd "$(dirname "$0")/../.."

OUT="$PWD/artifacts/subscription"
START="2026-08-16T06:00:00Z"
WEB_PORT=8180
CORE_SETTINGS=(Billing__JobsInterval=00:00:00.150 Billing__SubscriptionPageUrl="http://localhost:$WEB_PORT/subscription" Logging__LogLevel__Default=Warning
  Logging__LogLevel__EduErp.Core.Commerce.Billing.BillingJob=Debug)
SIS_SETTINGS=(Fees__JobsInterval=00:00:00.150 Students__JobsInterval=00:00:00.500 Lifecycle__JobsInterval=00:00:00.500 EInvoice__PollInterval=00:00:00.500 EInvoice__MaxUploadsPerSecond=200 Logging__LogLevel__Default=Warning Files__Directory="$PWD/artifacts/subscription/files"
  Logging__LogLevel__EduErp.Sis.Fees.Collection.CollectionJob=Debug)
rm -rf artifacts/subscription/files
. tests/stack/stack.sh

if [ -n "${SHOTS:-}" ]; then
  (cd apps/web && EDU_CORE_URL="http://localhost:$SEM_CORE_PORT" EDU_SIS_URL="http://localhost:$SEM_SIS_PORT" exec node node_modules/vite/bin/vite.js --host 127.0.0.1 --port "$WEB_PORT" --strictPort) > "$OUT/web.log" 2>&1 &
  pids+=($!)
  wait_for web curl -sf "http://127.0.0.1:$WEB_PORT/"
fi
SHOTS="${SHOTS:-}" WEB_URL="http://localhost:$WEB_PORT" "${clock[@]}" node tests/subscription/year.mjs
# بوابة الدفع التجريبية داخل الخدمة نفسها، فأول دورة قد تسبقها
no_silent_failures 'billing step (sweep|hook) failed.*The gateway did not answer'
