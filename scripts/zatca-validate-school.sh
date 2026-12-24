#!/usr/bin/env bash
# كل فواتير مدرسة العرض، لا عينة منها، على أداة الهيئة الرسمية (معيار الخروج 2 من 1أ): بعد npm run demo:1a-exit.
# الأداة تفتح Java لكل مستند، فآلاف المستندات تأخذ عشرات الدقائق: تُشغَّل عند الاعتماد، والعينة في كل بناء (einvoice-check.sh).
#
#   scripts/zatca-validate-school.sh [عدد المستندات من أول السلسلة]        (WORKERS للتوازي، والافتراضي عدد الأنوية)
#
# قبلها تحقق مستقل من كل مستند: التجزئة والتوقيع والرمز (einvoice_verify.py)، وأن تجزئته هي المسجلة في السلسلة.
set -euo pipefail
cd "$(dirname "$0")/.."

DIR=artifacts/einvoice/school
WORKERS=${WORKERS:-$(nproc)}
mapfile -t FILES < <(ls "$DIR"/*.xml | sort | head -n "${1:-1000000}")
REPORT=artifacts/einvoice/school-report
rm -rf "$REPORT" && mkdir -p "$REPORT"

echo "== ${#FILES[@]} مستندًا: تحقق مستقل من التجزئة والتوقيع والرمز والسلسلة"
printf '%s\0' "${FILES[@]}" | xargs -0 -P "$WORKERS" -n 100 "${PYTHON:-python3}" -I scripts/einvoice_verify.py > "$REPORT/independent.log"
"${PYTHON:-python3}" -I - "$DIR" "${FILES[@]}" <<'PY'
import re, sys
from pathlib import Path
hashes = dict(line.split() for line in (Path(sys.argv[1]) / "hashes.txt").read_text().splitlines())
bad = []
for name in sys.argv[2:]:
    path, xml = Path(name), Path(name).read_text(encoding="utf-8")
    own = re.search(r'Id="invoiceSignedData".*?<ds:DigestValue>([^<]+)<', xml, re.S).group(1)
    before = re.search(r"<cbc:ID>PIH</cbc:ID>.*?<cbc:EmbeddedDocumentBinaryObject[^>]*>([^<]+)<", xml, re.S).group(1)
    previous = f"{int(path.stem) - 1:06d}"
    if own != hashes[path.stem] or (previous in hashes and before != hashes[previous]):
        bad.append(path.stem)
print(f"  السلسلة: {len(sys.argv) - 2 - len(bad)} سليمة، و{len(bad)} مكسورة {bad[:5]}")
sys.exit(bool(bad))
PY

SDK_VERSION=238-R3.3.8
SDK=${EDU_ZATCA_SDK:-${EDU_CACHE_DIR:-$HOME/.cache/edu-erp}/zatca-sdk-$SDK_VERSION/zatca-einvoicing-sdk-$SDK_VERSION}
[ -d "$SDK/Apps" ] || { echo "شغّل scripts/zatca-validate.sh مرة لتنزيل الأداة" >&2; exit 2; }
work=$(mktemp -d)
trap 'rm -rf "${work:?}"' EXIT
n=0
for f in "${FILES[@]}"; do
  lot="$work/$((n++ % WORKERS))"
  mkdir -p "$lot"
  name=$(basename "$f" .xml)
  cp "$f" "$lot/$name.xml"
  previous=$(printf '%06d' $((10#$name - 1)))
  if [ "$previous" = 000000 ]; then cp "$SDK/Data/PIH/pih.txt" "$lot/$name.pih"; else awk -v p="$previous" '$1 == p { printf "%s", $2 }' "$DIR/hashes.txt" > "$lot/$name.pih"; fi
done
for lot in "$work"/*/; do
  cp "$SDK/Configuration/usage.txt" "$lot/usage.txt"
  sed -nE 's/.*<ds:X509Certificate>([^<]+)<.*/\1/p' "${FILES[0]}" | tr -d '\n' > "$lot/certificate"
  cat > "$lot/config.json" <<JSON
{ "xsdPath": "/sdk/Data/Schemas/xsds/UBL2.1/xsd/maindoc/UBL-Invoice-2.1.xsd", "enSchematron": "/sdk/Data/Rules/schematrons/CEN-EN16931-UBL.xsl",
  "zatcaSchematron": "/sdk/Data/Rules/schematrons/20210819_ZATCA_E-invoice_Validation_Rules.xsl", "certPath": "/work/certificate",
  "privateKeyPath": "/sdk/Data/Certificates/ec-secp256k1-priv-key.pem", "pihPath": "/work/pih.txt", "inputPath": "/sdk/Data/Input", "usagePathFile": "/work/usage.txt" }
JSON
  cat > "$lot/run.sh" <<'RUN'
for f in /work/*.xml; do
  cp "${f%.xml}.pih" /work/pih.txt
  java -XX:TieredStopAtLevel=1 -XX:+UseSerialGC -Djdk.module.illegalAccess=deny -Djdk.sunec.disableNative=false -jar "$SDK_JAR" --globalVersion "$SDK_VERSION" -validate -invoice "$f" > "${f%.xml}.log" 2>&1 || true
done
RUN
done
chmod -R a+rwX "$work"

echo "== أداة الهيئة الرسمية: $WORKERS معًا"
for lot in "$work"/*/; do
  docker run --rm --network none -h localhost --read-only --tmpfs /tmp -u "$(id -u):$(id -g)" -v "$SDK:/sdk:ro" -v "$lot:/work" -w /work \
    -e SDK_CONFIG=/work/config.json -e JAVA_TOOL_OPTIONS= -e SDK_VERSION="$SDK_VERSION" -e SDK_JAR="/sdk/Apps/zatca-einvoicing-sdk-$SDK_VERSION.jar" \
    "${EDU_ZATCA_JAVA_IMAGE:-eclipse-temurin:11-jre}" bash /work/run.sh &
done
wait
passed=0
for f in "${FILES[@]}"; do
  name=$(basename "$f" .xml)
  log=$(ls "$work"/*/"$name.log")
  if grep -q "GLOBAL VALIDATION RESULT = PASSED" "$log" && ! grep -q "\[WARN\].*CODE :" "$log"; then passed=$((passed + 1)); else cp "$log" "$REPORT/"; echo "  رُفض أو فيه تحذير: $name"; fi
done
echo "  قُبل بلا خطأ ولا تحذير: $passed من ${#FILES[@]}" | tee "$REPORT/summary.txt"
[ "$passed" = "${#FILES[@]}" ]
