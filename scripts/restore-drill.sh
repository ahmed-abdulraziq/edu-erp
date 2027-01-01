#!/usr/bin/env bash
# تمرين الاستعادة (خطة الأساس، المرحلة 5؛ معيار الخروج 7): استعادة مدرسة واحدة إلى لحظة سابقة دون مس غيرها.
#
#   1) خادم أساسي بأرشفة WAL مستمرة، ونسخة كاملة (pg_basebackup) بعد الترحيلات.
#   2) نشاط بعد النسخة: بيانات مدرستين في قاعدتي النواة وإدارة الطلاب (سيناريوهات الاختبار)، ثم لحظة T.
#   3) بعد T: خطأ يمس مدرسة (حذف وتعديل)، ونشاط مشروع في المدرسة الأخرى.
#   4) نسخة مؤقتة من النسخة الكاملة + WAL حتى T (Point-in-Time Recovery).
#   5) أداة edu-tenant-restore تنقل صفوف المدرسة المتضررة من المؤقتة إلى الحية في معاملة واحدة.
#   6) التحقق: كل جدول للمدرسة المستعادة يطابق بصمته عند T، وبصمة الأخرى كما كانت قبل الاستعادة (بنشاطها بعد T).
#   7) وملفات المدرسة (شهاداتها) في مخزنها المستقل: كل صف استُعيد يجد ملفه كما كُتب، وملف ناقص أو متغير يُكتشف.
#   8) ومن حُذفت بياناته بطلبه بعد T لا تعيده الاستعادة، في القاعدتين.
#   9) وإصدار مستند مالي أو شهادة بعد T يجعل الأداة ترفض الاستعادة.
#
# يحتاج docker وdotnet. يكتب الأدلة في artifacts/restore-drill/ ويخرج بغير صفر عند أي اختلاف.
set -euo pipefail
cd "$(dirname "$0")/.."

PG_IMAGE="${PG_IMAGE:-postgres:16-alpine}"
FLYWAY_IMAGE="${FLYWAY_IMAGE:-flyway/flyway:13-alpine}"
# المنافذ الثابتة أقل من 32768: ما فوقه يوزّعه لينكس على الاتصالات الخارجة، فقد يكون مشغولًا قبلنا
PRIMARY_PORT="${PRIMARY_PORT:-15432}"
SCRATCH_PORT="${SCRATCH_PORT:-15433}"
OUT=artifacts/restore-drill
SIS_DAMAGED=a0000000-0000-0000-0000-000000000001
SIS_OTHER=a0000000-0000-0000-0000-000000000002
CORE_DAMAGED=00000000-0000-0000-0000-0000000001b2
CORE_OTHER=00000000-0000-0000-0000-0000000001b1

conn() { echo "Host=localhost;Port=$1;Database=$2;Username=postgres;Password=drill;Pooling=false"; }
psql_primary() { docker exec -i edu-drill-primary psql -X -q -v ON_ERROR_STOP=1 -U postgres "$@"; }
step() { printf '\n== %s\n' "$*"; }
now_ms() { date +%s%3N; }

cleanup() {
  docker rm -fv edu-drill-primary edu-drill-scratch >/dev/null 2>&1 || true
  docker volume rm -f edu-drill-wal edu-drill-backup >/dev/null 2>&1 || true
}
trap cleanup EXIT
cleanup
mkdir -p artifacts/restore-drill
rm -f artifacts/restore-drill/*.json artifacts/restore-drill/*.log

dotnet build tools/tenant-restore -c Release -o "$OUT/tool" -v quiet -nologo >/dev/null
TOOL="$OUT/tool/edu-tenant-restore"

wait_ready() { # الحاوية، ثم استعلام يجب أن يعيد t
  for _ in $(seq 1 120); do
    if [ "$(docker exec "$1" psql -X -h 127.0.0.1 -U postgres -tAc "$2" 2>/dev/null || true)" = t ]; then return 0; fi
    sleep 1
  done
  docker logs "$1" | tail -30
  echo "$1 did not become ready" >&2
  return 1
}

step "1) Primary with continuous WAL archiving"
docker volume create edu-drill-wal >/dev/null
docker volume create edu-drill-backup >/dev/null
docker run --rm -v edu-drill-wal:/archive -v edu-drill-backup:/backup "$PG_IMAGE" chown postgres:postgres /archive /backup
docker run -d --name edu-drill-primary -p "$PRIMARY_PORT:5432" -e POSTGRES_PASSWORD=drill \
  -v edu-drill-wal:/archive -v edu-drill-backup:/backup "$PG_IMAGE" \
  -c wal_level=replica -c archive_mode=on -c archive_timeout=60 \
  -c 'archive_command=test ! -f /archive/%f && cp %p /archive/%f' >/dev/null
wait_ready edu-drill-primary "select true"

for product in core sis; do
  psql_primary -d postgres -c "CREATE DATABASE edu_${product}"
  docker run --rm --network host -v "$PWD/services/${product}/db/migrations:/flyway/sql:ro" "$FLYWAY_IMAGE" \
    -url="jdbc:postgresql://localhost:${PRIMARY_PORT}/edu_${product}" -user=postgres -password=drill \
    -locations=filesystem:/flyway/sql migrate | grep -E "Successfully applied|ERROR" | sed 's/^/   /'
done

step "   Full backup (pg_basebackup), before the day's activity"
docker exec edu-drill-primary pg_basebackup -U postgres -D /backup/base -X stream -c fast

step "2) Activity after the backup: two schools in each database"
psql_primary -d edu_sis < tests/scenarios/sis/01_sis.sql > "$OUT/seed.log" 2>&1
for f in tests/scenarios/core/0*.sql; do psql_primary -d edu_core < "$f" >> "$OUT/seed.log" 2>&1; done
# سجل صحي مشفر (بايتات عشوائية في موضع النص المشفر) لطالب في المدرسة المتضررة
psql_primary -d edu_sis -c "INSERT INTO student.health_record (tenant_id, student_id, allergies_enc, key_version, updated_by)
  VALUES ('$SIS_DAMAGED', 'd0000000-0000-0000-0000-000000000001', decode(md5(random()::text), 'hex'), 1, gen_random_uuid())"
# ثلاثة ملفات للمدرسة: محتواها في المخزن (مجلد هنا، ودلو S3 في scripts/file-store-check.sh)، وصفوفها في القاعدة
STORE="$OUT/files"; rm -rf artifacts/restore-drill/files
put_file() { # المستأجر، والمعرّف
  local path="$STORE/${1//-/}/${2//-/}"
  mkdir -p "$(dirname "$path")"
  head -c 5000 /dev/urandom > "$path"
  local sha; sha=$(sha256sum "$path" | cut -d' ' -f1)
  psql_primary -d edu_sis -c "INSERT INTO files.file (id, tenant_id, purpose, name, content_type, size_bytes, sha256, stored_sha256, wrapped_key, key_version)
    VALUES ('$2', '$1', 'document', 'شهادة قيد.pdf', 'application/pdf', 5000, '\x$sha', '\x$sha', '\x00', 1)"
}
for n in 1 2 3; do put_file "$SIS_DAMAGED" "f0000000-0000-0000-0000-00000000000$n"; done
# متقدم إلى المدرسة، وجلسته على جواله
psql_primary -d edu_sis <<SQL
INSERT INTO admission.application (id, tenant_id, academic_year_id, grade_id, phone, locale, legal_name, birth_date, gender, nationality, id_type, id_number, guardian_name, relationship)
  SELECT 'f2000000-0000-0000-0000-000000000001', '$SIS_DAMAGED', y.id, g.id, '+966500000009', 'ar', '{"ar":"متقدم"}', '2020-03-01', 'female', 'SA', 'national_id', '1000000008', '{"ar":"ولي أمره"}', 'father'
  FROM (SELECT id FROM academic.academic_year WHERE tenant_id = '$SIS_DAMAGED' LIMIT 1) y, (SELECT id FROM academic.grade WHERE tenant_id = '$SIS_DAMAGED' LIMIT 1) g;
INSERT INTO admission.session (token_hash, tenant_id, phone, expires_at) VALUES (sha256('applicant'), '$SIS_DAMAGED', '+966500000009', now() + interval '2 hours');
SQL
# طالبة غادرت وأمها، وتطلب الأم بعد T حذف بياناتهما (الخطوة 8)
psql_primary -d edu_sis <<SQL
INSERT INTO student.student (id, tenant_id, profile_id, person_id, student_number, legal_name, birth_date, gender, nationality, id_type, id_number, status)
  VALUES ('d9000000-0000-0000-0000-000000000001', '$SIS_DAMAGED', 'd9100000-0000-0000-0000-000000000001', 'd9200000-0000-0000-0000-000000000001', 'A-9009', '{"ar":"طالبة غادرت"}', '2016-02-02', 'female', 'EG', 'passport', 'P9009', 'withdrawn');
INSERT INTO ref.person (person_id, display_name, preferred_locale, status, version) VALUES ('e9200000-0000-0000-0000-000000000001', '{"ar":"أم الطالبة"}', 'ar', 'active', 1);
INSERT INTO ref.profile (tenant_id, profile_id, person_id, kind, status, version) VALUES ('$SIS_DAMAGED', 'e9100000-0000-0000-0000-000000000001', 'e9200000-0000-0000-0000-000000000001', 'guardian', 'active', 1);
INSERT INTO student.guardian_link (tenant_id, student_id, guardian_profile_id, guardian_person_id, relationship, is_financially_responsible, is_authorized_pickup, is_primary_contact, valid_from)
  VALUES ('$SIS_DAMAGED', 'd9000000-0000-0000-0000-000000000001', 'e9100000-0000-0000-0000-000000000001', 'e9200000-0000-0000-0000-000000000001', 'mother', true, true, true, '2027-08-01');
SQL
psql_primary -d edu_core <<SQL
INSERT INTO identity.person (id, display_name) VALUES ('e9200000-0000-0000-0000-000000000001', '{"ar":"أم الطالبة"}');
INSERT INTO identity.person_identifier (person_id, kind, value_normalized, verified_at) VALUES ('e9200000-0000-0000-0000-000000000001', 'phone', '+966500009009', now());
INSERT INTO identity.profile (id, person_id, tenant_id, kind, status) VALUES ('e9100000-0000-0000-0000-000000000001', 'e9200000-0000-0000-0000-000000000001', '$CORE_DAMAGED', 'guardian', 'active');
SQL
sleep 1
T=$(psql_primary -d postgres -tAc "SELECT now()")
sleep 1
echo "   restore point T = $T"
"$TOOL" snapshot --db "$(conn "$PRIMARY_PORT" edu_sis)" --tenant "$SIS_DAMAGED" > "$OUT/sis-damaged-at-T.json"
"$TOOL" snapshot --db "$(conn "$PRIMARY_PORT" edu_core)" --tenant "$CORE_DAMAGED" > "$OUT/core-damaged-at-T.json"

step "3) After T: a mistake hits one school, the other keeps working"
psql_primary -d edu_sis <<SQL
DELETE FROM student.health_record WHERE tenant_id = '$SIS_DAMAGED';
DELETE FROM academic.teaching_assignment WHERE tenant_id = '$SIS_DAMAGED';
UPDATE files.file SET deleted_at = now() WHERE tenant_id = '$SIS_DAMAGED';
DELETE FROM admission.session WHERE tenant_id = '$SIS_DAMAGED';
WITH gone AS (DELETE FROM admission.application WHERE tenant_id = '$SIS_DAMAGED' RETURNING *)
  INSERT INTO admission.deletion (tenant_id, last_status, academic_year_id, grade_id, files, reason) SELECT tenant_id, status, academic_year_id, grade_id, 0, 'draft_discarded' FROM gone;
UPDATE student.student SET legal_name = '{"ar":"خطأ"}' WHERE tenant_id = '$SIS_DAMAGED';
INSERT INTO academic.stage (tenant_id, code, name) VALUES ('$SIS_OTHER', 'INT', '{"ar":"متوسط"}');
INSERT INTO student.student (tenant_id, profile_id, person_id, student_number, legal_name, birth_date, gender, nationality, id_type, id_number)
  VALUES ('$SIS_OTHER', gen_random_uuid(), gen_random_uuid(), 'B-9001', '{"ar":"طالب جديد"}', '2017-02-02', 'female', 'EG', 'passport', 'P9001');
SQL
psql_primary -d edu_core <<SQL
DELETE FROM identity.role_assignment WHERE tenant_id = '$CORE_DAMAGED';
UPDATE identity.profile SET status = 'ended', valid_to = current_date + 1 WHERE tenant_id = '$CORE_DAMAGED';
-- موظف أُضيف بعد T، وله جلسة ودعوة وإشعار: لا يعود، ولا يمنع الاستعادة
INSERT INTO identity.person (id, display_name) VALUES ('e9200000-0000-0000-0000-000000000002', '{"ar":"موظف جديد"}');
INSERT INTO identity.person_identifier (id, person_id, kind, value_normalized, verified_at) VALUES ('e9300000-0000-0000-0000-000000000002', 'e9200000-0000-0000-0000-000000000002', 'email', 'new@school.test', now());
INSERT INTO identity.profile (id, person_id, tenant_id, kind, status) VALUES ('e9100000-0000-0000-0000-000000000002', 'e9200000-0000-0000-0000-000000000002', '$CORE_DAMAGED', 'staff', 'active');
INSERT INTO identity.session (id, person_id, client_id, profile_id, expires_at) VALUES (gen_random_uuid(), 'e9200000-0000-0000-0000-000000000002', 'staff-portal', 'e9100000-0000-0000-0000-000000000002', now() + interval '1 hour');
INSERT INTO identity.invitation (tenant_id, profile_id, identifier_id, token_hash, expires_at) VALUES ('$CORE_DAMAGED', 'e9100000-0000-0000-0000-000000000002', 'e9300000-0000-0000-0000-000000000002', sha256('x'), now() + interval '1 day');
INSERT INTO notify.message (tenant_id, recipient_person_id, recipient_profile_id, template_code, channel, source_product, idempotency_key, payload, locale, recipient_hint)
  VALUES ('$CORE_DAMAGED', 'e9200000-0000-0000-0000-000000000002', 'e9100000-0000-0000-0000-000000000002', 'x', 'in_app', 'core', 'drill', '{}', 'ar', 'x');
INSERT INTO org.org_unit (tenant_id, kind, name, code) VALUES ('$CORE_OTHER', 'campus', '{"ar":"فرع جديد"}', 'new-campus');
SQL
"$TOOL" snapshot --db "$(conn "$PRIMARY_PORT" edu_sis)" --tenant "$SIS_DAMAGED" > "$OUT/sis-damaged-after-mistake.json"
"$TOOL" snapshot --db "$(conn "$PRIMARY_PORT" edu_sis)" --tenant "$SIS_OTHER" > "$OUT/sis-other-before-restore.json"
"$TOOL" snapshot --db "$(conn "$PRIMARY_PORT" edu_core)" --tenant "$CORE_OTHER" > "$OUT/core-other-before-restore.json"
if cmp -s "$OUT/sis-damaged-at-T.json" "$OUT/sis-damaged-after-mistake.json"; then echo "the mistake changed nothing?" >&2; exit 1; fi
psql_primary -d postgres -tAc "SELECT pg_switch_wal()" >/dev/null
for _ in $(seq 1 30); do
  [ "$(psql_primary -d postgres -tAc "SELECT last_archived_wal >= pg_walfile_name(pg_current_wal_lsn() - 1) FROM pg_stat_archiver")" = t ] && break
  sleep 1
done

step "4) Point-in-time recovery of a scratch copy to T"
started=$(now_ms)
docker run --rm -v edu-drill-backup:/backup "$PG_IMAGE" sh -c \
  'rm -rf /backup/scratch && cp -a /backup/base /backup/scratch && touch /backup/scratch/recovery.signal'
docker run -d --name edu-drill-scratch -p "$SCRATCH_PORT:5432" -e PGDATA=/backup/scratch \
  -v edu-drill-wal:/archive:ro -v edu-drill-backup:/backup "$PG_IMAGE" \
  -c archive_mode=off -c 'restore_command=cp /archive/%f %p' \
  -c "recovery_target_time=$T" -c recovery_target_action=promote >/dev/null
wait_ready edu-drill-scratch "select not pg_is_in_recovery()"
recovered=$(now_ms)
docker logs edu-drill-scratch 2>&1 | grep -E "recovery stopping|starting point-in-time|archive recovery complete" | sed 's/^/   /'

step "5) Restore one school in each database (dry run, then for real)"
"$TOOL" restore --source "$(conn "$SCRATCH_PORT" edu_sis)" --target "$(conn "$PRIMARY_PORT" edu_sis)" --tenant "$SIS_DAMAGED" --dry-run
"$TOOL" restore --source "$(conn "$SCRATCH_PORT" edu_sis)" --target "$(conn "$PRIMARY_PORT" edu_sis)" --tenant "$SIS_DAMAGED"
"$TOOL" restore --source "$(conn "$SCRATCH_PORT" edu_core)" --target "$(conn "$PRIMARY_PORT" edu_core)" --tenant "$CORE_DAMAGED"
finished=$(now_ms)

step "6) Verify: the restored school matches T, the other is untouched"
"$TOOL" snapshot --db "$(conn "$PRIMARY_PORT" edu_sis)" --tenant "$SIS_DAMAGED" > "$OUT/sis-damaged-restored.json"
"$TOOL" snapshot --db "$(conn "$PRIMARY_PORT" edu_sis)" --tenant "$SIS_OTHER" > "$OUT/sis-other-after-restore.json"
"$TOOL" snapshot --db "$(conn "$PRIMARY_PORT" edu_core)" --tenant "$CORE_DAMAGED" > "$OUT/core-damaged-restored.json"
"$TOOL" snapshot --db "$(conn "$PRIMARY_PORT" edu_core)" --tenant "$CORE_OTHER" > "$OUT/core-other-after-restore.json"
fail=0
check() { if cmp -s "$OUT/$1" "$OUT/$2"; then echo "   OK    $3"; else echo "   FAIL  $3"; diff "$OUT/$1" "$OUT/$2" || true; fail=1; fi; }
check sis-damaged-at-T.json sis-damaged-restored.json "sis: damaged school equals T in every table"
check sis-other-before-restore.json sis-other-after-restore.json "sis: other school untouched, keeps its work after T"
check core-damaged-at-T.json core-damaged-restored.json "core: damaged school equals T in every table"
check core-other-before-restore.json core-other-after-restore.json "core: other school untouched"
rows=$(python3 -c "import json,sys; print(sum(int(v.split(':')[0]) for v in json.load(open(sys.argv[1])).values()))" "$OUT/sis-damaged-restored.json")
tables=$(python3 -c "import json,sys; print(sum(1 for v in json.load(open(sys.argv[1])).values() if not v.startswith('0:')))" "$OUT/sis-damaged-restored.json")
echo "   sis: $rows rows in $tables non-empty tables restored"

applicant=$(psql_primary -d edu_sis -tAc "SELECT (SELECT count(*) FROM admission.application WHERE tenant_id = '$SIS_DAMAGED') || ' ' || (SELECT count(*) FROM admission.session) || ' ' || (SELECT count(*) FROM admission.deletion WHERE tenant_id = '$SIS_DAMAGED')")
if [ "$applicant" = "1 0 1" ]; then echo "   OK    the application is back, its ended session is not, and the deletion log keeps its line"; else echo "   FAIL  application, sessions, deletion log: $applicant"; fail=1; fi

staff=$(psql_primary -d edu_core -tAc "SELECT (SELECT count(*) FROM identity.profile WHERE id = 'e9100000-0000-0000-0000-000000000002') || ' ' || (SELECT count(*) FROM identity.session WHERE person_id = 'e9200000-0000-0000-0000-000000000002' AND ended_at IS NULL) || ' ' || (SELECT count(*) FROM notify.message WHERE idempotency_key = 'drill')")
if [ "$staff" = "0 0 1" ]; then echo "   OK    a member of staff added after T is gone, their session is ended, the message sent stays"; else echo "   FAIL  profile, open sessions, messages: $staff"; fail=1; fi

step "7) The restored school's files: every row finds its file as it was stored"
expect() { # رمز الخروج المتوقع، والوصف، والأمر
  local want=$1 what=$2; shift 2
  set +e; "$@" > "$OUT/last.log" 2>&1; local code=$?; set -e
  if [ "$code" = "$want" ]; then echo "   OK    $what (exit $code)"; else echo "   FAIL  $what: expected exit $want, got $code"; cat "$OUT/last.log"; fail=1; fi
}
files() { env Files__Directory="$STORE" "$TOOL" files --db "$(conn "$PRIMARY_PORT" edu_sis)" --tenant "$SIS_DAMAGED"; }
expect 0 "three files, all as stored" files
open=$(psql_primary -d edu_sis -tAc "SELECT count(*) FROM files.file WHERE tenant_id = '$SIS_DAMAGED' AND deleted_at IS NULL")
if [ "$open" = 3 ]; then echo "   OK    the files closed by mistake are open again"; else echo "   FAIL  $open of 3 files are open"; fail=1; fi
one="$STORE/${SIS_DAMAGED//-/}/f0000000000000000000000000000001"
mv "$one" "$one.away"; expect 4 "a missing file is reported" files; mv "$one.away" "$one"
cp "$one" "$OUT/one"; printf x >> "$one"; expect 4 "a changed file is reported" files; mv "$OUT/one" "$one"

step "8) Someone erased at their own request after T stays erased"
psql_primary -d edu_sis >/dev/null <<SQL
INSERT INTO privacy.request (id, tenant_id, number, kind, student_id, requester_profile_id, source, status, received_on, due_on, created_by)
  VALUES ('f9000000-0000-0000-0000-000000000001', '$SIS_DAMAGED', 'DR-2027-000007', 'erasure', 'd9000000-0000-0000-0000-000000000001', 'e9100000-0000-0000-0000-000000000001', 'app', 'open', current_date, current_date + 15, gen_random_uuid());
BEGIN;
SELECT set_config('app.tenant_id', '$SIS_DAMAGED', true);
SELECT privacy.erase('f9000000-0000-0000-0000-000000000001', true, true, gen_random_uuid());
COMMIT;
SQL
psql_primary -d edu_core -c "SELECT identity.erase('f9000000-0000-0000-0000-000000000001', '$CORE_DAMAGED', ARRAY['e9100000-0000-0000-0000-000000000001']::uuid[], 'd9000000-0000-0000-0000-000000000001', true)" >/dev/null
"$TOOL" restore --source "$(conn "$SCRATCH_PORT" edu_sis)" --target "$(conn "$PRIMARY_PORT" edu_sis)" --tenant "$SIS_DAMAGED" | tail -1
"$TOOL" restore --source "$(conn "$SCRATCH_PORT" edu_core)" --target "$(conn "$PRIMARY_PORT" edu_core)" --tenant "$CORE_DAMAGED" | tail -1
for db in sis core; do
  docker exec edu-drill-primary pg_dump -U postgres --data-only --inserts "edu_$db" > "$OUT/$db.sql" 2>/dev/null
  [ "$(grep -c '^INSERT' "$OUT/$db.sql")" -gt 50 ] || { echo "   FAIL  $db: the dump is empty"; fail=1; }
  if grep -qE "طالبة غادرت|أم الطالبة|P9009|966500009009" "$OUT/$db.sql"; then echo "   FAIL  $db: the erased person is back"; grep -nE "طالبة غادرت|أم الطالبة|P9009|966500009009" "$OUT/$db.sql" | cut -c1-120; fail=1
  else echo "   OK    $db: no row of the whole database names the erased mother or student"; fi
  rm -f "$OUT/$db.sql"
done
number=$(psql_primary -d edu_sis -tAc "SELECT platform.next_document_number('$SIS_DAMAGED', 'DR', 2027)")
if [ "$number" = DR-2027-000008 ]; then echo "   OK    the next request number is new ($number)"; else echo "   FAIL  request number $number is used twice"; fail=1; fi

step "9) A certificate, or a financial document, issued after T blocks the restore"
restore_sis() { "$TOOL" restore --source "$(conn "$SCRATCH_PORT" edu_sis)" --target "$(conn "$PRIMARY_PORT" edu_sis)" --tenant "$SIS_DAMAGED"; }
psql_primary -d edu_sis -c "INSERT INTO documents.document (id, tenant_id, number, kind, student_id, snapshot, checks, verify_code, file_id, sha256, visible_to_guardian)
  VALUES ('f1000000-0000-0000-0000-000000000001', '$SIS_DAMAGED', 'DOC-2027-000001', 'enrollment', 'd0000000-0000-0000-0000-000000000001', '{}', '{}',
          '00000000000000000000', 'f0000000-0000-0000-0000-000000000001', sha256('x'), true)"
expect 3 "refused after a certificate, nothing changed" restore_sis
grep -q "documents.document=1" "$OUT/last.log" || { echo "   FAIL  the refusal does not name the certificate"; fail=1; }
psql_primary -d edu_sis -c "DELETE FROM documents.document WHERE id = 'f1000000-0000-0000-0000-000000000001'"
psql_primary -d edu_sis <<SQL
BEGIN;
INSERT INTO fees.credit_note (id, tenant_id, number, invoice_id, subtotal, reason_code, issued_by) VALUES
 ('a8000000-0000-0000-0000-0000000000d1', '$SIS_DAMAGED', platform.next_document_number('$SIS_DAMAGED', 'CN', 2027),
  'a4000000-0000-0000-0000-000000000002', 500, 'correction', 'e0000000-0000-0000-0000-0000000000c1');
INSERT INTO fees.credit_note_line (tenant_id, credit_note_id, invoice_line_id, amount, tax_amount)
SELECT tenant_id, 'a8000000-0000-0000-0000-0000000000d1', id, 500, 0 FROM fees.invoice_line WHERE invoice_id = 'a4000000-0000-0000-0000-000000000002';
COMMIT;
SQL
expect 3 "refused after a credit note, nothing changed" restore_sis

step "10) A school deleted by an approved request never comes back from a backup"
psql_primary -d edu_sis -c "INSERT INTO lifecycle.deletion (request_id, tenant_id, requested_by, approved_by, retention_ended_on)
  VALUES (gen_random_uuid(), '$SIS_DAMAGED', gen_random_uuid(), gen_random_uuid(), current_date - 1)"
expect 3 "refused after an approved deletion, nothing changed" restore_sis
grep -q "never restored" "$OUT/last.log" || { echo "   FAIL  the refusal does not say why"; fail=1; }

cat > "$OUT/summary.json" <<JSON
{"restore_point": "$T", "pitr_seconds": $(( (recovered - started) / 1000 )), "tenant_copy_seconds": $(( (finished - recovered) / 1000 )),
 "sis_rows_restored": $rows, "files_checked": 3, "passed": $([ $fail = 0 ] && echo true || echo false)}
JSON
echo
cat "$OUT/summary.json"
exit $fail
