#!/usr/bin/env bash
# يمرر مستندات فاتورة الموقَّعة على أداة الهيئة الرسمية (Fatoora SDK)، ويفشل عند أي خطأ أو تحذير.
#
#   scripts/zatca-validate.sh <مجلد>...
#
# في كل مجلد: مستندات سلسلة واحدة ‎*.xml بترتيبها، وشهادة توقيعها test-certificate.pem. وإن لم يكن أولها أول السلسلة
# فمعه pih.txt: تجزئة المستند الذي قبله. النتائج في artifacts/einvoice/zatca-sdk/.
# تحتاج Java 11 إلى 15 (EDU_ZATCA_JAVA أو JAVA_HOME_11_X64)، وإلا docker (EDU_ZATCA_JAVA_IMAGE لصورة أخرى).
set -euo pipefail
cd "$(dirname "$0")/.."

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
  # بتوقيت السعودية: بعد منتصف ليلها تاريخ الفاتورة يوم جديد، وUTC ما زال على أمسه، فترفضها الأداة «من المستقبل»
  fatoora() { (cd "$work" && JAVA_TOOL_OPTIONS= SDK_CONFIG="$work/config.json" "$JAVA" -Duser.timezone=Asia/Riyadh -Djdk.module.illegalAccess=deny -Djdk.sunec.disableNative=false \
    -jar "$sdk_in/Apps/zatca-einvoicing-sdk-$SDK_VERSION.jar" --globalVersion "$SDK_VERSION" "$@"); }
else
  # بلا شبكة وللقراءة فقط؛ -h localhost لأن الأداة تسأل عن اسم الجهاز
  sdk_in=/sdk; work_in=/work
  fatoora() { docker run --rm --network none -h localhost --read-only --tmpfs /tmp -u "$(id -u):$(id -g)" -v "$EDU_ZATCA_SDK:/sdk:ro" -v "$work:/work" \
    -w /work -e SDK_CONFIG=/work/config.json -e JAVA_TOOL_OPTIONS= "${EDU_ZATCA_JAVA_IMAGE:-eclipse-temurin:11-jre}" \
    java -Duser.timezone=Asia/Riyadh -Djdk.module.illegalAccess=deny -Djdk.sunec.disableNative=false -jar "/sdk/Apps/zatca-einvoicing-sdk-$SDK_VERSION.jar" --globalVersion "$SDK_VERSION" "$@"; }
fi

# الأداة تقارن مُصدِر الشهادة ورقمها بالشهادة في إعدادها (شهادة وحدة التوقيع)، وPIH بملف: للأول تجزئة «0» (أو pih.txt)،
# ولكل ما بعده تجزئة الذي قبله كما تحسبها الأداة نفسها.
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
for set in "$@"; do
  # الأداة تقرأ الشهادة Base64 بلا سطري BEGIN وEND، كما في ملفها Data/Certificates/cert.pem
  grep -v -- "-----" "$set/test-certificate.pem" | tr -d '\n' > "$work/test-certificate.pem"
  if [ -f "$set/pih.txt" ]; then cp "$set/pih.txt" "$work/pih.txt"; else cp "$EDU_ZATCA_SDK/Data/PIH/pih.txt" "$work/pih.txt"; fi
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
