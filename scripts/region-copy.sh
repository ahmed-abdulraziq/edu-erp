#!/usr/bin/env bash
# النسخة الحية لقاعدة واحدة لدى المزوّد الثاني، بالنسخ المنطقي (docs/runbooks/region-loss-ar.md).
#
#   region-copy.sh build     تُملأ قاعدة فارغة مرحَّلة إلى إصدار الأصل أو إلى الإصدار القادم، وتتابع ما بعدها
#   region-copy.sh refresh   بعد نزول الإصدار القادم على الأصل: تنضم جداوله الجديدة
#   region-copy.sh status    تأخرها بالثواني. رمز الخروج 3: أبعد من MAX_LAG، أو متوقفة، أو حجزت على الأصل سجلًا أكبر من MAX_WAL_GB
#   region-copy.sh promote   المنطقة ضاعت: تنفصل النسخة وتصير هي الأصل. ترفض ما دام الأصل يجيب
#   region-copy.sh drop      تُحذف نسخة حلّت غيرها محلها
#   region-copy.sh compare   بعد ترقية القاعدتين (CORE وSIS): ما وقفت عنده كل منهما، وما أُبلغ به أولياء الأمور وضاع
#
# FROM وTO عنوانا القاعدتين (postgresql://...) بدور الترحيل. وSEEN عنوان الأصل كما يراه خادم النسخة إن اختلف.
# وNAME اسم النسخة: يُغيَّر حين تُبنى واحدة بجوار أخرى بعد إصدار يغيّر البنية.
set -euo pipefail

command="${1:-}"
NAME="${NAME:-main}"
MAX_LAG="${MAX_LAG:-600}"
MAX_WAL_GB="${MAX_WAL_GB:-50}"
[[ "$NAME" =~ ^[a-z0-9_]{1,30}$ ]] || { echo "NAME: lower-case letters, digits and underscores" >&2; exit 2; }

ask() { psql -X -q -At -v ON_ERROR_STOP=1 -d "$1" "${@:2}"; }
from() { ask "${FROM:?}" "$@"; }
to() { ask "${TO:?}" "$@"; }
export PGOPTIONS="-c client_min_messages=warning"
# أسماء مقابس النسخ واحدة على الخادم كله، والقاعدتان عليه: لكل قاعدة اسمها
[ -z "${TO:-}" ] || COPY="edu_copy_${NAME}_$(to -c "SELECT regexp_replace(lower(current_database()), '[^a-z0-9_]', '_', 'g')")"

# كل جدول لنا، والمقسَّم بجذره. سجل الترحيل لكل قاعدة سجلها
TABLES="SELECT c.oid, format('%I.%I', n.nspname, c.relname) AS name, c.relreplident FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
  WHERE c.relkind IN ('r', 'p') AND NOT c.relispartition AND n.nspname NOT IN ('pg_catalog', 'information_schema') AND n.nspname NOT LIKE 'pg\_%'
    AND c.relname <> 'flyway_schema_history' AND NOT EXISTS (SELECT 1 FROM pg_depend d WHERE d.objid = c.oid AND d.deptype = 'e')"
LIST="SELECT string_agg(name, ', ' ORDER BY name) FROM ($TABLES) t"
VERSIONS="SELECT string_agg(version || ':' || checksum, ' ' ORDER BY installed_rank) FROM flyway_schema_history WHERE success AND version IS NOT NULL"

# الأقسام الشهرية لسجل التدقيق بنية، فلا تنتقل: تُصنع في النسخة قبل صفوفها، وإلا سقطت في القسم الافتراضي وتعذّر صنع قسمها بعدها
months() { # أيام، وبلا أيام: اليوم
  [ "$(to -c "SELECT to_regprocedure('audit.maintain(date)') IS NOT NULL")" = t ] || return 0
  local day
  for day in "${@:-$(to -c "SELECT (now() AT TIME ZONE 'Asia/Riyadh')::date")}"; do to -c "SELECT '   audit month ' || change || ': ' || partition_name FROM audit.maintain('$day')"; done
}

build() {
  [ "$(from -c 'SHOW wal_level')" = logical ] || { echo "the primary needs wal_level = logical" >&2; exit 2; }
  # النسخة على الإصدار القادم قبل نزوله: لا تتوقف حين ينزل. ويصلح لما يضيف؛ وما يحذف عمودًا أو جدولًا تُبنى نسخته بعده
  local now next; now=$(from -c "$VERSIONS"); next=$(to -c "$VERSIONS")
  [[ "$next" == "$now" || "$next" == "$now "* ]] || { echo "the copy must be migrated to the primary's version, or ahead of it" >&2; exit 2; }
  local loose; loose=$(from -c "SELECT string_agg(name, ', ') FROM ($TABLES) t WHERE relreplident = 'n' OR (relreplident = 'd' AND NOT EXISTS (SELECT 1 FROM pg_index i WHERE i.indrelid = t.oid AND i.indisprimary))")
  [ -z "$loose" ] || { echo "no replica identity: $loose" >&2; exit 2; }

  # قاعدة فيها مدرسة واحدة ليست فارغة: قد يكون العنوانان معكوسين
  local held; held=$(to -c "SELECT string_agg(format('SELECT 1 FROM %s WHERE tenant_id IS NOT NULL', name), ' UNION ALL ') FROM ($TABLES) t
    WHERE EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'tenant_id' AND NOT a.attisdropped)")
  [ "$(to -c "SELECT EXISTS ($held)")" = f ] || { echo "the copy already holds a school; build into an empty database" >&2; exit 2; }

  to -c "TRUNCATE $(to -c "$LIST")" # ما زرعته الترحيلات يأتي من الأصل كما هو فيه الآن
  months $(from -c "SELECT to_date(substr(c.relname, 7), 'YYYY_MM') FROM pg_class c WHERE c.relnamespace = to_regnamespace('audit') AND c.relname ~ '^event_\d{4}_\d{2}$' AND to_date(substr(c.relname, 7), 'YYYY_MM') <= now() ORDER BY 1") > /dev/null
  from -c "DROP PUBLICATION IF EXISTS $COPY"
  from -c "CREATE PUBLICATION $COPY FOR TABLE $(from -c "$LIST") WITH (publish_via_partition_root = true)"
  SOURCE="${SEEN:-$FROM}" to <<SQL
\getenv source SOURCE
CREATE SUBSCRIPTION $COPY CONNECTION :'source' PUBLICATION $COPY WITH (streaming = on, origin = none);
SQL
  copied built
}

refresh() {
  [ "$(from -c "$VERSIONS")" = "$(to -c "$VERSIONS")" ] || { echo "the release is not on the primary yet" >&2; exit 2; }
  from -c "ALTER PUBLICATION $COPY SET TABLE $(from -c "$LIST")"
  to -c "ALTER SUBSCRIPTION $COPY REFRESH PUBLICATION"
  copied refreshed
}

copied() {
  local started=$SECONDS left
  while left=$(to -c "SELECT count(*) FROM pg_subscription_rel r JOIN pg_subscription s ON s.oid = r.srsubid WHERE s.subname = '$COPY' AND r.srsubstate <> 'r'"); [ "$left" != 0 ]; do
    [ $((SECONDS - started)) -lt "${BUILD_LIMIT:-86400}" ] || { echo "$left tables are still being copied" >&2; exit 1; }
    sleep 1
  done
  echo "   $COPY: $1 in $((SECONDS - started)) s: $(to -c "SELECT count(*) || ' tables, ' || pg_size_pretty(pg_database_size(current_database())) FROM ($TABLES) t")"
}

# آخر ما أبلغ به الأصل بعد أن طُبّق ما قبله. وبلا تغيير يبلّغ كل نصف دقيقة
lag() { to -c "SELECT coalesce(ceil(extract(epoch FROM clock_timestamp() - st.latest_end_time))::text, 'down') FROM pg_stat_subscription st WHERE st.subname = '$COPY' AND st.relid IS NULL AND st.leader_pid IS NULL"; }
status() {
  local behind held=0; behind=$(lag)
  # مقبس متوقف يمنع الأصل من حذف سجله حتى يمتلئ قرصه، فتقع المنطقة بسبب نسختها
  [ -z "${FROM:-}" ] || held=$(from -c "SELECT coalesce(max(pg_wal_lsn_diff(pg_current_wal_lsn(), restart_lsn)) / 1073741824, 0)::int FROM pg_replication_slots WHERE slot_name = '$COPY'")
  months
  echo "   $COPY: ${behind:-missing} s behind, $held GB of log held on the primary, errors: $(to -c "SELECT coalesce(sum(apply_error_count + sync_error_count), 0) FROM pg_stat_subscription_stats WHERE subname = '$COPY'")"
  [[ "$behind" =~ ^[0-9]+$ ]] && [ "$behind" -le "$MAX_LAG" ] && [ "$held" -le "$MAX_WAL_GB" ] || exit 3
}

promote() {
  if [ -z "${FORCE:-}" ] && PGCONNECT_TIMEOUT=5 psql -X -q -At -d "${FROM:?}" -c 'SELECT 1' >/dev/null 2>&1; then
    echo "the primary still answers: two primaries would take payments at once. Stop it first" >&2; exit 2
  fi
  to -c "ALTER SUBSCRIPTION $COPY DISABLE" -c "ALTER SUBSCRIPTION $COPY SET (slot_name = NONE)" -c "DROP SUBSCRIPTION $COPY"
  months
  to -F ': ' -c "SELECT '   ' || step, changed FROM platform.after_region_loss()"
  to -c ANALYZE
  echo "   $COPY is now the primary"
}

drop() {
  to -c "ALTER SUBSCRIPTION $COPY DISABLE" -c "ALTER SUBSCRIPTION $COPY SET (slot_name = NONE)" -c "DROP SUBSCRIPTION $COPY"
  from -c "SELECT pg_terminate_backend(active_pid) FROM pg_replication_slots WHERE slot_name = '$COPY' AND active" -c "SELECT pg_drop_replication_slot(slot_name) FROM pg_replication_slots WHERE slot_name = '$COPY'" -c "DROP PUBLICATION IF EXISTS $COPY" >/dev/null
  echo "   $COPY dropped"
}

# ما عند إحداهما ولم يصل الأخرى قبل الضياع. والنواة تحفظ نص كل إشعار: إيصال أُرسل لولي أمر ولا دفعة له في القاعدة يُسجَّل ثانية بمبلغه
compare() {
  local work side; work=$(mktemp -d); trap "rm -rf '$work'" RETURN
  for side in CORE SIS; do ask "${!side:?}" -c "SELECT id FROM platform.outbox"; done | sort -u > "$work/known"
  for side in CORE SIS; do
    ask "${!side}" -c "SELECT DISTINCT event_id FROM platform.inbox WHERE processed_at > now() - interval '1 day'" | sort -u > "$work/$side"
    echo "   events $side applied and the other database lost: $(comm -23 "$work/$side" "$work/known" | wc -l)"
  done
  ask "$SIS" -F '|' -c "SELECT 'fees.receipt', tenant_id, receipt_number FROM fees.payment WHERE received_at > now() - interval '2 days'
    UNION ALL SELECT 'fees.invoice_issued', tenant_id, number FROM fees.invoice WHERE issued_at > now() - interval '2 days'
    UNION ALL SELECT 'fees.refund', tenant_id, number FROM fees.refund WHERE requested_at > now() - interval '2 days'" | sort -u > "$work/held"
  ask "$CORE" -F '|' -c "SELECT DISTINCT ON (template_code, tenant_id, payload->>'number') template_code, tenant_id, payload->>'number', payload->>'amount', recipient_profile_id, created_at::timestamptz(0)
    FROM notify.message WHERE source_product = 'sis' AND template_code IN ('fees.receipt', 'fees.invoice_issued', 'fees.refund') AND created_at > now() - interval '1 day' ORDER BY 1, 2, 3" > "$work/told"
  echo "   receipts, invoices and refunds guardians were told about, and the database lost:"
  awk -F'|' 'NR == FNR { held[$1 "|" $2 "|" $3]; next } !(($1 "|" $2 "|" $3) in held) { n++; print "   " $0 } END { print "   total: " n + 0 }' "$work/held" "$work/told"
}

case "$command" in
  build | refresh | status | promote | drop | compare) "$command" ;;
  *) sed -n '2,16p' "$0"; exit 2 ;;
esac
