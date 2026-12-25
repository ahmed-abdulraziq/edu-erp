#!/usr/bin/env bash
# محاكاة فصل دراسي كامل (معيار الخروج 8 من الشريحة 1أ) على المنظومة الحقيقية بساعة متحركة:
# PostgreSQL وRabbitMQ والنواة وإدارة الطلاب كما تعمل في الإنتاج، ومعها ساعة واحدة تتقدم يومًا بيوم (tests/stack).
# مدرستان من منتصف أغسطس إلى 7 يناير: استيراد، وأرصدة افتتاحية، وإصدار آلي، ودفع، وتذكير، وحضور، وانسحاب، ثم إقفال الفصل.
# وفي يوم إصدار القسط الثاني تمرين استعادة: نسخة كاملة قبل اليوم، وخطأ بعده، ومدرسة تعود إلى آخر اليوم وتكمل عملها.
# كل رقم يُقارن بدفتر مستقل (ledger.mjs) لا يقرأ من المنتج شيئًا.
#
#   tests/semester/run.sh            الفصل كله. UNTIL=2026-09-20 يتوقف عند يوم، وKEEP=1 يبقي الحاويات.
#
# يحتاج docker وdotnet وnode وpsql وgcc. لا يمس قواعد التطوير المحلية: منافذه وحاوياته له وحده.
set -euo pipefail
cd "$(dirname "$0")/../.."

OUT="$PWD/artifacts/semester"
START="2026-08-16T06:00:00Z" # أسبوع التجهيز قبل أول يوم دراسي
# الأيام تمر في ثوانٍ، فالمهام الدورية أسرع بالقدر نفسه
CORE_SETTINGS=()
SIS_SETTINGS=(Fees__JobsInterval=00:00:00.150 Students__JobsInterval=00:00:02 EInvoice__PollInterval=00:00:00.500 EInvoice__MaxUploadsPerSecond=200)
. tests/stack/stack.sh

"${clock[@]}" node tests/semester/simulate.mjs
