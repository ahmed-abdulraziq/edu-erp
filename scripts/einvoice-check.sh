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

# سلاسل، لكل منها شهادتها: عيّنتان، وكل أنواع المستندات، وما أصدرته الخدمة نفسها في اختبارات الرسوم (إن شُغّلت قبله)
SETS=(artifacts/einvoice artifacts/einvoice/kinds)
if compgen -G "artifacts/einvoice/issued/*.xml" >/dev/null; then SETS+=(artifacts/einvoice/issued)
elif [ -n "${REQUIRE_ISSUED:-}" ]; then echo "artifacts/einvoice/issued is empty: run FeeTests first" >&2; exit 1; fi
# وفواتيرنا نحن للمدارس: ضريبية كاملة تُعتمد قبل تسليمها (BillingTests)
if compgen -G "artifacts/einvoice/saas/*.xml" >/dev/null; then SETS+=(artifacts/einvoice/saas)
elif [ -n "${REQUIRE_ISSUED:-}" ]; then echo "artifacts/einvoice/saas is empty: run BillingTests first" >&2; exit 1; fi
FILES=(); for set in "${SETS[@]}"; do FILES+=("$set"/*.xml); done

echo "== 2) UBL 2.1 schema"
xmllint --noout --nonet --schema "$CACHE/xsd/external/schemas/ubl21/maindoc/UBL-Invoice-2.1.xsd" "${FILES[@]}"

echo "== 3) Independent hash, signature and QR check"
"${PYTHON:-python3}" -I scripts/einvoice_verify.py "${FILES[@]}"

echo "== 4) ZATCA Fatoora SDK (official validator)"
bash scripts/zatca-validate.sh "${SETS[@]}"
