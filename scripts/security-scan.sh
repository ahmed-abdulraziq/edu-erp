#!/usr/bin/env bash
# فحص الثغرات (خطة الأساس، المرحلة 5؛ أهداف الجودة: الحرجة تُصلح خلال 7 أيام والعالية خلال 30).
#
#   security-scan.sh deps            مكتبات المستودع (npm وpub وما يجده Trivy). الحرجة تُفشل، والعالية تُعرض.
#   security-scan.sh image <صورة>... صور الحاويات (النظام والمكتبات داخلها). الحرجة القابلة للإصلاح تُفشل.
#   security-scan.sh selftest        يثبت أن البوابة تعمل: ملف قفل بمكتبة فيها ثغرة حرجة معروفة يجب أن يُفشل الفحص.
#
# مكتبات NuGet يفحصها البناء نفسه (NuGetAudit، وأي ثغرة تُفشل البناء لأن التحذيرات أخطاء).
# الأسرار: gitleaks في وظيفة secrets.
set -euo pipefail
cd "$(dirname "$0")/.."

TRIVY_VERSION=0.77.0
TRIVY_SHA256=c9504e6ff8184b91e8e7266c84ad8538f76347f1e5488e07cb083855883cd9a6
CACHE="${TRIVY_CACHE_DIR:-$HOME/.cache/edu-erp/trivy}"
TRIVY="$CACHE/trivy-$TRIVY_VERSION"

install_trivy() {
  [ -x "$TRIVY" ] && return 0
  mkdir -p "$CACHE"
  local archive="$CACHE/trivy-$TRIVY_VERSION.tgz"
  curl -sSLf -o "$archive" \
    "https://github.com/aquasecurity/trivy/releases/download/v${TRIVY_VERSION}/trivy_${TRIVY_VERSION}_Linux-64bit.tar.gz"
  echo "$TRIVY_SHA256  $archive" | sha256sum -c --quiet
  tar -xzf "$archive" -C "$CACHE" trivy
  mv "$CACHE/trivy" "$TRIVY"
}

common=(--cache-dir "$CACHE/db" --scanners vuln --no-progress)
skips=(--include-dev-deps --skip-dirs "**/bin" --skip-dirs "**/obj" --skip-dirs "**/node_modules" --skip-dirs "**/build" --skip-dirs artifacts)

deps() {
  echo "== High (report only, fix within 30 days)"
  "$TRIVY" fs "${common[@]}" "${skips[@]}" --severity HIGH --exit-code 0 .
  echo "== Critical (fails the build)"
  "$TRIVY" fs "${common[@]}" "${skips[@]}" --severity CRITICAL --exit-code 1 .
}

image() {
  for img in "$@"; do
    echo "== $img"
    "$TRIVY" image "${common[@]}" --severity HIGH --ignore-unfixed --exit-code 0 "$img"
    "$TRIVY" image "${common[@]}" --severity CRITICAL --ignore-unfixed --exit-code 1 "$img"
  done
}

selftest() {
  local dir
  dir=$(mktemp -d)
  # minimist 1.2.5: CVE-2021-44906 (prototype pollution، حرجة). يُكتب الملف هنا لا في المستودع.
  cat > "$dir/package-lock.json" <<'JSON'
{"name": "gate-selftest", "lockfileVersion": 3, "requires": true,
 "packages": {"": {"name": "gate-selftest", "dependencies": {"minimist": "1.2.5"}},
              "node_modules/minimist": {"version": "1.2.5"}}}
JSON
  set +e
  "$TRIVY" fs "${common[@]}" --severity CRITICAL --exit-code 1 --quiet "$dir" >/dev/null
  local code=$?
  set -e
  rm -f "$dir/package-lock.json"
  rmdir "$dir"
  if [ "$code" = 1 ]; then
    echo "OK: a critical vulnerability fails the scan."
  else
    echo "FAIL: the scan exited $code on a known critical vulnerability." >&2
    exit 1
  fi
}

install_trivy
case "${1:-}" in
  deps) deps ;;
  image) shift; image "$@" ;;
  selftest) selftest ;;
  *) echo "usage: $0 deps | image <image>... | selftest" >&2; exit 2 ;;
esac
