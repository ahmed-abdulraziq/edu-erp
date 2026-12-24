"""قواعدنا على ملفات Kubernetes المولَّدة (scripts/infra-validate.sh)، فوق صحة المخطط التي يتحقق منها kubeconform.

كل قرن: بلا root، وبلا تصعيد صلاحيات، وبلا قدرات، ونظام ملفات للقراءة فقط، وseccomp، وطلبات موارد وحد ذاكرة،
وصورة من سجل بوسم أو بصمة (لا latest). كل خدمة طويلة العمر: فحص جاهزية. وفي المساحة: منع افتراضي للشبكة.
ولا قيمة سرية في المستودع: لا كائن Secret في الناتج.

الاستعمال: python3 scripts/k8s_policy.py <ملف YAML>...   (رمز الخروج 1 عند أي مخالفة)
"""
import sys

import yaml

POD_KINDS = {"Deployment", "StatefulSet", "DaemonSet", "Job"}


def pod_spec(doc):
    kind = doc.get("kind")
    if kind in POD_KINDS:
        return doc["spec"]["template"]["spec"]
    if kind == "CronJob":
        return doc["spec"]["jobTemplate"]["spec"]["template"]["spec"]
    return None


def check(doc, problems, source):
    kind, name = doc.get("kind"), doc.get("metadata", {}).get("name")
    where = f"{source}: {kind}/{name}"
    if kind == "Secret":
        problems.append(f"{where}: Secret in the repository; secrets come from the vault (infra/k8s/secrets)")
    spec = pod_spec(doc)
    if spec is None:
        return
    pod_ctx = spec.get("securityContext", {})
    if pod_ctx.get("runAsNonRoot") is not True:
        problems.append(f"{where}: securityContext.runAsNonRoot must be true")
    if pod_ctx.get("seccompProfile", {}).get("type") != "RuntimeDefault":
        problems.append(f"{where}: seccompProfile RuntimeDefault is required")
    if spec.get("automountServiceAccountToken") is not False:
        problems.append(f"{where}: automountServiceAccountToken must be false")
    for container in spec.get("initContainers", []) + spec.get("containers", []):
        cname = f"{where}/{container['name']}"
        ctx = container.get("securityContext", {})
        if ctx.get("allowPrivilegeEscalation") is not False:
            problems.append(f"{cname}: allowPrivilegeEscalation must be false")
        if ctx.get("readOnlyRootFilesystem") is not True:
            problems.append(f"{cname}: readOnlyRootFilesystem must be true")
        if "ALL" not in ctx.get("capabilities", {}).get("drop", []):
            problems.append(f"{cname}: capabilities must drop ALL")
        if ctx.get("privileged"):
            problems.append(f"{cname}: privileged is not allowed")
        resources = container.get("resources", {})
        if not resources.get("requests", {}).get("cpu") or not resources.get("requests", {}).get("memory"):
            problems.append(f"{cname}: cpu and memory requests are required")
        if not resources.get("limits", {}).get("memory"):
            problems.append(f"{cname}: a memory limit is required")
        image = container.get("image", "")
        tagged = "@sha256:" in image or (":" in image.rsplit("/", 1)[-1])
        if "/" not in image or not tagged or image.endswith(":latest"):
            problems.append(f"{cname}: image '{image}' must come from a registry with a version tag or digest")
        # حاوية التهيئة تعمل مرة وتنتهي، وKubernetes لا يقبل لها فحص جاهزية
        if kind in {"Deployment", "StatefulSet"} and container in spec.get("containers", []) and "readinessProbe" not in container:
            problems.append(f"{cname}: readinessProbe is required")


def main(paths):
    problems, policies, pods = [], set(), 0
    for path in paths:
        with open(path, encoding="utf-8") as handle:
            for doc in yaml.safe_load_all(handle):
                if not doc:
                    continue
                check(doc, problems, path)
                pods += pod_spec(doc) is not None
                if doc.get("kind") == "NetworkPolicy":
                    spec = doc["spec"]
                    if spec.get("podSelector") == {} and set(spec.get("policyTypes", [])) == {"Ingress", "Egress"} \
                            and not spec.get("ingress") and not spec.get("egress"):
                        policies.add(path)
        if pods and path not in policies:
            problems.append(f"{path}: no default-deny NetworkPolicy (empty podSelector, Ingress and Egress)")
        pods = 0
    for problem in problems:
        print(f"  ✗ {problem}")
    if problems:
        print(f"{len(problems)} policy violation(s)")
        return 1
    print(f"OK: policy checks passed for {len(paths)} file(s)")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
