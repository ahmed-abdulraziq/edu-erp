#!/usr/bin/env bash
# محاكاة عام دراسي كامل على المنظومة الحقيقية بساعة متحركة: PostgreSQL وRabbitMQ والنواة وإدارة الطلاب كما تعمل في الإنتاج،
# ومعها ساعة واحدة تتقدم يومًا بيوم (tests/stack). مجموعة بثلاث مدارس وعقد واحد، ومدرسة مستقلة، من منتصف أغسطس 2026 إلى أول قسط
# من العام التالي: استيراد، وأقساط، ودفع، وحضور، ونتائج فصلين بدورها الثاني، ونقل طالب بين مدرستين، وتجديد الاشتراك، وإعادة التسجيل.
# وفي يوم إصدار القسط الثاني تمرين استعادة: نسخة كاملة قبل اليوم، وخطأ بعده، ومدرسة تعود إلى آخر اليوم وتكمل عملها.
# كل رقم يُقارن بدفتر مستقل لا يقرأ من المنتج شيئًا: الرسوم (ledger.mjs)، والاشتراك (tests/subscription/ledger.mjs)، والنتائج (scripts/results-check.py).
#
#   tests/year/run.sh            العام كله. UNTIL=2026-09-20 يتوقف عند يوم، وKEEP=1 يبقي الحاويات، وQUICK=1 يسجّل الحضور يومًا في الأسبوع.
#
# يحتاج docker وdotnet وnode وpython3 وpsql وgcc. لا يمس قواعد التطوير المحلية: منافذه وحاوياته له وحده.
set -euo pipefail
cd "$(dirname "$0")/../.."

OUT="$PWD/artifacts/year"
START="2026-08-16T06:00:00Z" # أسبوع التجهيز قبل أول يوم دراسي
# الأيام تمر في ثوانٍ، فالمهام الدورية أسرع بالقدر نفسه
CORE_SETTINGS=(Billing__JobsInterval=00:00:00.150 Logging__LogLevel__Default=Warning)
SIS_SETTINGS=(Fees__JobsInterval=00:00:00.150 Students__JobsInterval=00:00:00.500 Logging__LogLevel__Default=Warning EInvoice__PollInterval=00:00:00.500 EInvoice__MaxUploadsPerSecond=200)
. tests/stack/stack.sh

"${clock[@]}" node tests/year/simulate.mjs
# بوابة الدفع التجريبية داخل الخدمة نفسها، فأول دورة قد تسبقها
no_silent_failures 'billing step (sweep|hook) failed.*The gateway did not answer'
