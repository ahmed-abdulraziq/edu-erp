#!/usr/bin/env bash
# تجربة الفاتورة الإلكترونية (خطة الأساس، المرحلة 5): فاتورتان مبسطتان موقعتان بشهادة اختبار، ثم تحقق من ثلاث جهات:
#   1) اختبارات .NET تبنيهما وتتحقق من التجزئة والتوقيع ورمز QR والسلسلة (EInvoiceTests)، وتكتبهما في artifacts/einvoice/.
#   2) مخطط UBL 2.1 الرسمي من OASIS (عبر حزم ph-ubl في Maven Central، بإصدارات وبصمات مثبتة).
#   3) تطبيع ثانٍ (lxml) وتحقق توقيع ثانٍ (OpenSSL)، لا يشتركان في شيء مع كود .NET.
#   4) أداة الهيئة الرسمية (Fatoora SDK): المخطط، وقواعد EN 16931، وقواعد الهيئة (BR-KSA)، وQR، والتوقيع، والسلسلة.
#      تُنزَّل من رابط منصة المطورين بإصدار وبصمة مثبتين، أو EDU_ZATCA_SDK=<مجلد الأداة>. تحتاج Java بين 11 و15:
#      EDU_ZATCA_JAVA، أو JAVA_HOME_11_X64 (في GitHub Actions)، أو java إن كان منها، وإلا حاوية eclipse-temurin:11-jre.
set -euo pipefail
cd "$(dirname "$0")/.."

CACHE="${EDU_CACHE_DIR:-$HOME/.cache/edu-erp}/ubl21"
JARS=(
  "com/helger/ubl/ph-ubl21/10.3.0/ph-ubl21-10.3.0.jar db436470906c784987d3a3cc509ce7c954a1e0d4423cc9c0fc6b22cdbcb6df6f"
  "com/helger/xsd/ph-xsds-ccts-cct-schemamodule/4.1.2/ph-xsds-ccts-cct-schemamodule-4.1.2.jar bbdcb874e9a4f56d80b22ddcbdb218aa258825a208c522a3fbf772af188a0c7e"
  "com/helger/xsd/ph-xsds-xmldsig/4.1.2/ph-xsds-xmldsig-4.1.2.jar 735bc87176ef0ca9ffc2b8961fca66ab619e10bb33ea56bfa97f607d81fdfe0c"
  "com/helger/xsd/ph-xsds-xades132/4.1.2/ph-xsds-xades132-4.1.2.jar 9ed38ea5fb3609244ae671a29913734950137847e3719c4c1725d30fccd69ac8"
  "com/helger/xsd/ph-xsds-xades141/4.1.2/ph-xsds-xades141-4.1.2.jar 99f54472768cde661e29e16166d67b600b66f86d2d731c0b49580a61feb4bfa7"
)

if [ ! -f "$CACHE/ready" ]; then
  mkdir -p "$CACHE/jars" "$CACHE/xsd"
  for entry in "${JARS[@]}"; do
    path=${entry% *}; sum=${entry#* }; jar="$CACHE/jars/$(basename "$path")"
    curl -sSLf -o "$jar" "https://repo1.maven.org/maven2/$path"
    echo "$sum  $jar" | sha256sum -c --quiet
    unzip -q -o "$jar" '*.xsd' -d "$CACHE/xsd"
  done
  # الحزم تحل هذه الاستيرادات بفهرس؛ هنا تُوجَّه إلى الملفات المحلية مباشرة
  python3 -I - "$CACHE/xsd" <<'PY'
import pathlib, re, sys
root = pathlib.Path(sys.argv[1])
target = {
    "urn:un:unece:uncefact:data:specification:CoreComponentTypeSchemaModule:2": root / "schemas/CCTS_CCT_SchemaModule.xsd",
    "http://www.w3.org/2000/09/xmldsig#": root / "schemas/xmldsig-core-schema.xsd",
    "http://uri.etsi.org/01903/v1.3.2#": root / "schemas/XAdES01903v132-201601.xsd",
    "http://uri.etsi.org/01903/v1.4.1#": root / "schemas/XAdES01903v141-201601.xsd",
}
pattern = re.compile(r'<(xsd?:import)\s+namespace="([^"]+)"(?:\s+schemaLocation="[^"]*")?\s*/>')
for xsd in root.rglob("*.xsd"):
    text = xsd.read_text(encoding="utf-8")
    fixed = pattern.sub(lambda m: f'<{m.group(1)} namespace="{m.group(2)}" schemaLocation="{target[m.group(2)].as_uri()}"/>'
                        if m.group(2) in target else m.group(0), text)
    if fixed != text:
        xsd.write_text(fixed, encoding="utf-8")
PY
  touch "$CACHE/ready"
fi

echo "== 1) Build, sign and verify in .NET"
rm -f artifacts/einvoice/*.xml artifacts/einvoice/kinds/*.xml
dotnet test --project tests/EduErp.Api.Tests -c "${CONFIGURATION:-Debug}" ${NO_BUILD:+--no-build} -- --filter-class "*EInvoiceTests" | grep -E "total:|failed:|succeeded:"

# ثلاث سلاسل، لكل منها شهادتها: عيّنتان، وكل أنواع المستندات، وما أصدرته الخدمة نفسها في اختبارات الرسوم (إن شُغّلت قبله)
SETS=(artifacts/einvoice artifacts/einvoice/kinds)
if compgen -G "artifacts/einvoice/issued/*.xml" >/dev/null; then SETS+=(artifacts/einvoice/issued)
elif [ -n "${REQUIRE_ISSUED:-}" ]; then echo "artifacts/einvoice/issued is empty: run FeeTests first" >&2; exit 1; fi
FILES=(); for set in "${SETS[@]}"; do FILES+=("$set"/*.xml); done

echo "== 2) UBL 2.1 schema"
xmllint --noout --nonet --schema "$CACHE/xsd/external/schemas/ubl21/maindoc/UBL-Invoice-2.1.xsd" "${FILES[@]}"

echo "== 3) Independent hash, signature and QR check"
"${PYTHON:-python3}" -I scripts/einvoice_verify.py "${FILES[@]}"

echo "== 4) ZATCA Fatoora SDK (official validator)"
SDK_VERSION=238-R3.3.8
# الرابط من إعدادات منصة المطورين (sandbox.zatca.gov.sa، REACT_APP_DOWNLOAD_SDK_LINK)؛ يتغير مع كل إصدار للأداة
SDK_URL="https://sadzit.sharepoint.com/:u:/g/EV2GE3hw-x1KqGdTwqNS7OUBBYEwN9r_OSAx9vErGQ7r5Q?e=wGfxE4&download=1"
SDK_SHA256=5d9a57df5bbbc0a5aff41b81201ff94dc4189158bd0d82301ebff9a027b0d80f
if [ -z "${EDU_ZATCA_SDK:-}" ]; then
  sdk_cache="${EDU_CACHE_DIR:-$HOME/.cache/edu-erp}/zatca-sdk-$SDK_VERSION"
  if [ ! -f "$sdk_cache/ready" ]; then
    mkdir -p "$sdk_cache"
    # الرابط يحوّل إلى الملف بعد أن يضع ملف تعريف للرابط المشترك؛ فلا بد من حفظه بين التحويلات
    curl -sSLf -c "$sdk_cache/cookies" -b "$sdk_cache/cookies" -o "$sdk_cache/sdk.zip" "$SDK_URL"
    echo "$SDK_SHA256  $sdk_cache/sdk.zip" | sha256sum -c --quiet
    unzip -q -o "$sdk_cache/sdk.zip" "zatca-einvoicing-sdk-$SDK_VERSION/Apps/*.jar" "zatca-einvoicing-sdk-$SDK_VERSION/Data/*" \
      "zatca-einvoicing-sdk-$SDK_VERSION/Configuration/usage.txt" -x "*/Data/Samples/*" -d "$sdk_cache"
    rm -f "$sdk_cache/sdk.zip" "$sdk_cache/cookies"
    touch "$sdk_cache/ready"
  fi
  EDU_ZATCA_SDK="$sdk_cache/zatca-einvoicing-sdk-$SDK_VERSION"
fi
EDU_ZATCA_SDK=$(cd "$EDU_ZATCA_SDK" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cp "$EDU_ZATCA_SDK/Configuration/usage.txt" "$work/usage.txt"
chmod -R a+rwX "$work"

java_major() { "$1" -version 2>&1 | sed -nE 's/.*version "(1\.)?([0-9]+).*/\2/p' | head -1; }
JAVA=${EDU_ZATCA_JAVA:-}
if [ -z "$JAVA" ] && [ -n "${JAVA_HOME_11_X64:-}" ]; then JAVA="$JAVA_HOME_11_X64/bin/java"; fi
if [ -z "$JAVA" ] && command -v java >/dev/null; then
  major=$(java_major java)
  if [ "${major:-0}" -ge 11 ] && [ "${major:-0}" -le 15 ]; then JAVA=java; fi
fi
if [ -n "$JAVA" ]; then
  sdk_in=$EDU_ZATCA_SDK; work_in=$work
  fatoora() { (cd "$work" && JAVA_TOOL_OPTIONS= SDK_CONFIG="$work/config.json" "$JAVA" -Djdk.module.illegalAccess=deny -Djdk.sunec.disableNative=false \
    -jar "$sdk_in/Apps/zatca-einvoicing-sdk-$SDK_VERSION.jar" --globalVersion "$SDK_VERSION" "$@"); }
else
  # بلا شبكة وللقراءة فقط؛ -h localhost لأن الأداة تسأل عن اسم الجهاز
  sdk_in=/sdk; work_in=/work
  fatoora() { docker run --rm --network none -h localhost --read-only --tmpfs /tmp -u "$(id -u):$(id -g)" -v "$EDU_ZATCA_SDK:/sdk:ro" -v "$work:/work" \
    -w /work -e SDK_CONFIG=/work/config.json -e JAVA_TOOL_OPTIONS= "${EDU_ZATCA_JAVA_IMAGE:-eclipse-temurin:11-jre}" \
    java -Djdk.module.illegalAccess=deny -Djdk.sunec.disableNative=false -jar "/sdk/Apps/zatca-einvoicing-sdk-$SDK_VERSION.jar" --globalVersion "$SDK_VERSION" "$@"; }
fi

# الأداة تقارن مُصدِر الشهادة ورقمها بالشهادة في إعدادها (شهادة وحدة التوقيع)، وPIH بملف؛ فلكل فاتورة إعدادها:
# شهادتنا التجريبية، وPIH للأولى تجزئة «0»، وللثانية تجزئة الأولى كما تحسبها الأداة نفسها.
configure() {
  cat > "$work/config.json" <<JSON
{ "xsdPath": "$sdk_in/Data/Schemas/xsds/UBL2.1/xsd/maindoc/UBL-Invoice-2.1.xsd",
  "enSchematron": "$sdk_in/Data/Rules/schematrons/CEN-EN16931-UBL.xsl",
  "zatcaSchematron": "$sdk_in/Data/Rules/schematrons/20210819_ZATCA_E-invoice_Validation_Rules.xsl",
  "certPath": "$work_in/test-certificate.pem", "privateKeyPath": "$sdk_in/Data/Certificates/ec-secp256k1-priv-key.pem",
  "pihPath": "$work_in/pih.txt", "inputPath": "$sdk_in/Data/Input", "usagePathFile": "$work_in/usage.txt" }
JSON
}
configure
mkdir -p artifacts/einvoice/zatca-sdk
rm -f artifacts/einvoice/zatca-sdk/*.log
failed=0
for set in "${SETS[@]}"; do
  # الأداة تقرأ الشهادة Base64 بلا سطري BEGIN وEND، كما في ملفها Data/Certificates/cert.pem
  grep -v -- "-----" "$set/test-certificate.pem" | tr -d '\n' > "$work/test-certificate.pem"
  cp "$EDU_ZATCA_SDK/Data/PIH/pih.txt" "$work/pih.txt"
  for f in "$set"/*.xml; do
    name=$(basename "$f")
    cp "$f" "$work/$name"; chmod a+rw "$work/"*
    log="artifacts/einvoice/zatca-sdk/$(basename "$set")-${name%.xml}.log"
    fatoora -validate -invoice "$work_in/$name" > "$log" 2>&1 || true
    echo "  $(basename "$set")/$name"
    grep -E "validation result|CODE :|WARN" "$log" | sed -E 's/^[0-9-]+ [0-9:,]+ \[[A-Z]+\] [A-Za-z]+ - /    /'
    # الهيئة تقبل الفاتورة مع التحذيرات، لكن فواتيرنا بلا تحذير: أي تحذير جديد تراجع يوقف البناء
    if ! grep -q "GLOBAL VALIDATION RESULT = PASSED" "$log" || grep -q "\[WARN\].*CODE :" "$log"; then
      echo "    FAILED (log: $log)"; failed=1
    fi
    fatoora -generateHash -invoice "$work_in/$name" 2>&1 | sed -nE 's/.*INVOICE HASH = (.*)$/\1/p' | tr -d '\r\n' > "$work/pih.txt"
  done
done
exit $failed
