#!/usr/bin/env bash
# التحقق من ملفات Kubernetes والبنية بالكود دون تطبيقها (خطة الأساس، المرحلة 5):
#   1. Kustomize يبني البيئتين والأسرار.
#   2. kubeconform يتحقق من كل كائن بمخططه، ومنها موارد المشغلين (RabbitMQ وExternal Secrets وcert-manager
#      وGateway API وArgo CD) من فهرس مخططاتها.
#   3. قواعدنا (scripts/k8s_policy.py): بلا root، نظام ملفات للقراءة، موارد، صور بوسم، منع افتراضي للشبكة...
#   4. نطاقات الشبكة في مكوّن Kubernetes تطابق ما في البنية بالكود.
#   5. OpenTofu: التنسيق، ثم validate لكل بيئة (بلا حالة ولا حساب سحابة).
# الأدوات بإصدارات وبصمات ثابتة. EDU_TOFU_MIRROR: مجلد مزوّدين محلي بدل السجل (بيئات بلا وصول إليه).
set -euo pipefail
cd "$(dirname "$0")/.."

KUBECONFORM_VERSION=0.8.0
KUBECONFORM_SHA256=9bc2bffbf71f261128533edaf912153948b7ff238f9a531ae6d34466ec287883
KUSTOMIZE_VERSION=5.8.3
KUSTOMIZE_SHA256=cb9e31198d3f63b44848bd0afc4c8efc56e6cfef9c93a4a39a211940e6decd61
TOFU_VERSION=1.13.12
TOFU_SHA256=febcebe26ebe2929634b30af516666aa37ca41a96d327c05282180e3f135eaa7
K8S_VERSION=1.34.0

CACHE="${EDU_TOOLS_CACHE:-$HOME/.cache/edu-erp/infra}"
OUT=artifacts/infra
mkdir -p "$CACHE" "$OUT"

fetch() { # name version sha url member
  local bin="$CACHE/$1-$2"
  if [ ! -x "$bin" ]; then
    local archive="$CACHE/$1-$2.tgz"
    curl -sSLf -o "$archive" "$4"
    echo "$3  $archive" | sha256sum -c --quiet
    tar -xzf "$archive" -C "$CACHE" "$5"
    mv "$CACHE/$5" "$bin"
  fi
  echo "$bin"
}

KUBECONFORM=$(fetch kubeconform $KUBECONFORM_VERSION $KUBECONFORM_SHA256 \
  "https://github.com/yannh/kubeconform/releases/download/v$KUBECONFORM_VERSION/kubeconform-linux-amd64.tar.gz" kubeconform)
KUSTOMIZE=$(fetch kustomize $KUSTOMIZE_VERSION $KUSTOMIZE_SHA256 \
  "https://github.com/kubernetes-sigs/kustomize/releases/download/kustomize%2Fv$KUSTOMIZE_VERSION/kustomize_v${KUSTOMIZE_VERSION}_linux_amd64.tar.gz" kustomize)
TOFU=$(fetch tofu $TOFU_VERSION $TOFU_SHA256 \
  "https://github.com/opentofu/opentofu/releases/download/v$TOFU_VERSION/tofu_${TOFU_VERSION}_linux_amd64.tar.gz" tofu)

echo "== Kustomize"
for env in staging production; do
  "$KUSTOMIZE" build "infra/k8s/overlays/$env" > "$OUT/$env.yaml"
  echo "  $env: $(grep -c '^kind:' "$OUT/$env.yaml") objects"
done
"$KUSTOMIZE" build infra/k8s/secrets > "$OUT/secrets.yaml"
echo "  secrets: $(grep -c '^kind:' "$OUT/secrets.yaml") objects"

echo "== Schemas (Kubernetes $K8S_VERSION and operator CRDs)"
mkdir -p "$CACHE/schemas"
# خادم المخططات يتعطل أحيانًا: نعيد عند تعذر التنزيل وحده، وما نُزّل محفوظ. أما كائن لا يوافق مخططه فيُفشل الفحص من أول مرة
for wait in 20 60 120 0; do
  if "$KUBECONFORM" -strict -summary -kubernetes-version "$K8S_VERSION" -cache "$CACHE/schemas" \
    -schema-location default \
    -schema-location 'https://raw.githubusercontent.com/datreeio/CRDs-catalog/main/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json' \
    "$OUT/staging.yaml" "$OUT/production.yaml" "$OUT/secrets.yaml" infra/k8s/argocd/*.yaml > "$OUT/schemas.log" 2>&1; then break; fi
  if [ "$wait" = 0 ] || grep -v "failed downloading schema" "$OUT/schemas.log" | grep -qE "is invalid|failed validation|error"; then
    cat "$OUT/schemas.log"; exit 1
  fi
  echo "  schemas were not reachable, trying again in $wait s"; sleep "$wait"
done
cat "$OUT/schemas.log"

echo "== Policies"
python3 scripts/k8s_policy.py "$OUT/staging.yaml" "$OUT/production.yaml" "$OUT/secrets.yaml"

echo "== Network ranges match the infrastructure code"
python3 - <<'PY'
import re, sys
tofu = open("infra/tofu/modules/platform-gcp/network.tf", encoding="utf-8").read()
ranges = dict(re.findall(r'^\s+(\w+)\s+=\s+"(\d+\.\d+\.\d+\.\d+/\d+)"', tofu, re.M))
k8s = open("infra/k8s/components/gcp/kustomization.yaml", encoding="utf-8").read() \
    + open("infra/k8s/components/gcp/network-policies.yaml", encoding="utf-8").read()
expected = {"pods": ranges["pods"], "proxy_only": ranges["proxy_only"], "private_svc": ranges["private_svc"]}
missing = [f"{name} {cidr}" for name, cidr in expected.items() if cidr not in k8s]
if missing:
    sys.exit("  ✗ not used in infra/k8s/components/gcp: " + ", ".join(missing))
print("  OK: " + ", ".join(f"{k}={v}" for k, v in expected.items()))
PY

echo "== OpenTofu"
"$TOFU" fmt -recursive -check -diff infra/tofu
if [ -n "${EDU_TOFU_MIRROR:-}" ]; then
  export TF_CLI_CONFIG_FILE="$CACHE/tofurc"
  printf 'provider_installation {\n  filesystem_mirror {\n    path    = "%s"\n    include = ["registry.opentofu.org/hashicorp/*"]\n  }\n}\n' "$EDU_TOFU_MIRROR" > "$TF_CLI_CONFIG_FILE"
fi
for env in staging production; do
  export TF_DATA_DIR="$CACHE/tofu-$env"
  "$TOFU" -chdir="infra/tofu/envs/$env" init -backend=false -input=false -lockfile=readonly -no-color > /dev/null
  "$TOFU" -chdir="infra/tofu/envs/$env" validate -json -no-color > "$OUT/tofu-$env.json" || true
  python3 - "$OUT/tofu-$env.json" "$env" <<'PY'
import json, sys
result = json.load(open(sys.argv[1], encoding="utf-8"))
for d in result["diagnostics"]:
    print(f"  {sys.argv[2]}: {d['severity']}: {d['summary']} ({d.get('range', {}).get('filename', '')})")
if not result["valid"]:
    sys.exit(f"  ✗ {sys.argv[2]}: invalid")
print(f"  {sys.argv[2]}: valid ({result['error_count']} errors, {result['warning_count']} warnings)")
PY
done

echo "== Self-test: the policy check rejects a pod running as root with a writable file system"
cat > "$OUT/selftest.yaml" <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata: { name: bad }
spec:
  selector: { matchLabels: { app: bad } }
  template:
    metadata: { labels: { app: bad } }
    spec:
      containers: [{ name: bad, image: "nginx:latest" }]
YAML
if python3 scripts/k8s_policy.py "$OUT/selftest.yaml" > "$OUT/selftest.log"; then
  echo "  ✗ the policy check accepted a bad manifest"; exit 1
fi
echo "  OK: rejected with $(grep -c '✗' "$OUT/selftest.log") violations"
echo "OK: Kubernetes manifests and infrastructure code are valid (nothing was applied)."
