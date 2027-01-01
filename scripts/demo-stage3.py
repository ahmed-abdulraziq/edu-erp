#!/usr/bin/env python3
"""عرض المرحلة 3 على المنظومة المحلية (docker compose up)، بمكتبة بايثون القياسية وحدها.

  1. مدرسة جديدة في النواة تُجهَّز في إدارة الطلاب بالأحداث: إعدادات الرسوم الافتراضية تظهر.
     ودعوة المسؤول تصل بالبريد إلى خادم البريد التجريبي (mailpit).
  2. الحدث نفسه يصل مرتين: يُطبَّق مرة واحدة.
  3. حدث معطوب: يذهب إلى طابور Dead-Letter، ويطلق تنبيه Grafana.
  4. تتبع واحد من طلب النواة إلى معالجة الحدث في إدارة الطلاب.

يقرأ قاعدتي البيانات بـ docker compose exec (من جذر المستودع)، والوسيط بواجهة إدارته،
وGrafana بحساب admin/admin الافتراضي. يعتمد على دوال عرض المرحلة 2 (الدخول والتحقق المتعدد).
"""
import base64
import importlib.util
import json
import os
import subprocess
import sys
import time
import urllib.parse
import urllib.request
import uuid

_spec = importlib.util.spec_from_file_location("stage2", os.path.join(os.path.dirname(__file__), "demo-stage2.py"))
stage2 = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(stage2)
call, expect, password_login, last_message = stage2.call, stage2.expect, stage2.password_login, stage2.last_message
CORE, SIS, OPERATOR, STATE = stage2.CORE, stage2.SIS, stage2.OPERATOR, stage2.STATE

RABBIT = os.environ.get("RABBITMQ_API", "http://localhost:15672/api")
MAILPIT = os.environ.get("MAILPIT_API", "http://localhost:8025/api/v1")
GRAFANA = os.environ.get("GRAFANA_URL", "http://localhost:3000")
FAILED = []


def basic(url, user_password, method="GET", body=None):
    req = urllib.request.Request(url, method=method, data=None if body is None else json.dumps(body).encode(), headers={
        "Authorization": "Basic " + base64.b64encode(user_password.encode()).decode(), "Content-Type": "application/json"})
    with urllib.request.urlopen(req) as r:
        raw = r.read()
        return json.loads(raw) if raw else None


def rabbit(path, method="GET", body=None):
    return basic(f"{RABBIT}/{path}", "guest:guest", method, body)


def grafana(path):
    return basic(f"{GRAFANA}{path}", "admin:admin")


def sql(db, query):
    out = subprocess.run(["docker", "compose", "exec", "-T", "postgres", "psql", "-U", "postgres", "-d", db, "-tAc", query],
                         check=True, capture_output=True, text=True).stdout
    return out.strip()


def check(label, ok, detail=""):
    print(f"  {'✓' if ok else '✗'} {label}{': ' + detail if detail else ''}")
    if not ok:
        FAILED.append(label)


def wait(what, probe, seconds=30, interval=0.5):
    deadline = time.time() + seconds
    while time.time() < deadline:
        result = probe()
        if result:
            return result
        time.sleep(interval)
    return None


def publish(routing_key, payload, message_id):
    return rabbit("exchanges/%2F/core.events/publish", "POST", {
        "routing_key": routing_key, "payload": payload, "payload_encoding": "string",
        "properties": {"message_id": message_id, "content_type": "application/json", "delivery_mode": 2}})


def envelope(tenant, version, name):
    event_id = str(uuid.uuid4())
    return event_id, json.dumps({
        "event_id": event_id, "event_type": "OrganizationUpdated", "schema_version": 1, "producer": "core",
        "occurred_at": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()), "tenant_id": tenant,
        "aggregate": {"type": "Organization", "id": tenant, "version": version},
        "correlation_id": str(uuid.uuid4()),
        "traceparent": f"00-{uuid.uuid4().hex}-{uuid.uuid4().hex[:16]}-01",
        "data": {"organization_id": tenant, "kind": "school", "name": name, "country_code": "SA",
                 "timezone": "Asia/Riyadh", "default_locale": "ar", "calendar": "gregorian", "status": "active"}})


def main():
    secrets = json.load(open(STATE)) if os.path.exists(STATE) else {}

    print("1) مدرسة جديدة في النواة، وتجهيزها في إدارة الطلاب")
    op = password_login(*OPERATOR, "ops-console", secrets)
    json.dump(secrets, open(STATE, "w"))
    code = "demo3-" + uuid.uuid4().hex[:8]
    started = time.time()
    school = expect("إنشاء المدرسة", call("POST", f"{CORE}/ops/schools", {
        "name": {"ar": "مدارس العرض الثالث", "en": "Stage 3 Demo Schools"}, "short_code": code,
        "campuses": [{"code": "main", "name": {"ar": "الرئيسي"}}]}, op), 201)
    tenant = school["tenant_id"]
    expect("الاشتراك التجريبي", call("POST", f"{CORE}/ops/schools/{tenant}/trial",
           {"plan": "sis-complete", "committed_quantity": 300}, op), 201)
    settings = wait("fees.settings", lambda: sql("edu_sis", f"SELECT currency || ' / ' || discount_cap_percent || '% / ' || invoice_lead_days "
                                                         f"FROM fees.settings WHERE tenant_id = '{tenant}'"), 15)
    check("إعدادات الرسوم الافتراضية في إدارة الطلاب", settings is not None,
          f"{settings} (العملة / حد الخصم / أيام الإصدار قبل الاستحقاق)، بعد {time.time() - started:.1f} ثانية")
    features = wait("ref.entitlement", lambda: sql("edu_sis", f"SELECT count(*) FROM ref.entitlement WHERE tenant_id = '{tenant}'") not in ("", "0")
                    and sql("edu_sis", f"SELECT count(*) FROM ref.entitlement WHERE tenant_id = '{tenant}'"), 15)
    check("نسخة الاستحقاقات في إدارة الطلاب", features is not None, f"{features} ميزة")

    stage2.go_live(tenant, 300, op)

    admin_email = f"admin.{code}@school.test"
    expect("دعوة المسؤول", call("POST", f"{CORE}/ops/schools/{tenant}/admins",
           {"email": admin_email, "display_name": {"ar": "مسؤول العرض"}}, op), 201)
    mail = wait("mailpit", lambda: basic(f"{MAILPIT}/search?query=" + urllib.parse.quote(f'to:"{admin_email}"'), ":")["messages"], 10)
    check("الدعوة وصلت إلى خادم البريد (mailpit)", bool(mail), f"«{mail[0]['Subject']}» — http://localhost:8025" if mail else "")
    log = sql("edu_core", f"SELECT status || ' ' || recipient_hint || ' ' || payload::text FROM notify.message "
                          f"WHERE tenant_id = '{tenant}' AND template_code = 'auth.invitation'")
    check("سجل الإرسال بلا أسرار", "[redacted]" in log and admin_email not in log, log)
    expect("قبول الدعوة", call("POST", f"{CORE}/auth/invitations/accept",
           {"token": last_message(admin_email, "token"), "password": "demo-admin-password"}), 204)
    admin = password_login(admin_email, "demo-admin-password", "staff-portal", secrets)
    fees = expect("المسؤول يقرأ إعدادات الرسوم", call("GET", f"{SIS}/fees/settings", token=admin), 200)
    check("مُجهَّزة", fees.get("configured") is True, f"currency={fees.get('currency')}")

    print("2) الحدث نفسه مرتين")
    event_id, body = envelope(tenant, 2, {"ar": "مدارس العرض الثالث (بعد التعديل)"})
    publish("organization.OrganizationUpdated.v1", body, event_id)
    publish("organization.OrganizationUpdated.v1", body, event_id)
    time.sleep(2)
    inbox = sql("edu_sis", f"SELECT count(*) FROM platform.inbox WHERE event_id = '{event_id}'")
    org = sql("edu_sis", f"SELECT version || ' ' || (name->>'ar') FROM ref.organization WHERE tenant_id = '{tenant}'")
    check("طُبّق مرة واحدة", inbox == "1", f"سجل الوارد: {inbox}، النسخة: {org}")
    _, older = envelope(tenant, 1, {"ar": "اسم قديم"})
    publish("organization.OrganizationUpdated.v1", older, str(uuid.uuid4()))
    time.sleep(2)
    check("إصدار أقدم لا يغلب الأحدث", sql("edu_sis", f"SELECT version FROM ref.organization WHERE tenant_id = '{tenant}'") == "2")

    print("3) حدث معطوب")
    before = rabbit("queues/%2F/sis.core.dlq").get("messages", 0)
    broken = "broken-" + uuid.uuid4().hex[:8]
    publish("organization.OrganizationUpdated.v1", '{"event_type": "OrganizationUpdated", ', broken)
    dlq = wait("dlq", lambda: rabbit("queues/%2F/sis.core.dlq").get("messages", 0) > before and rabbit("queues/%2F/sis.core.dlq")["messages"], 15)
    check("في طابور Dead-Letter", dlq is not None, f"sis.core.dlq فيه {dlq} — http://localhost:15672 (guest/guest)")
    peek = rabbit("queues/%2F/sis.core.dlq/get", "POST", {"count": 50, "ackmode": "reject_requeue_true", "encoding": "auto"})
    headers = next((m["properties"].get("headers", {}) for m in peek if m["properties"].get("message_id") == broken), {})
    check("سبب الرفض في الرأس", headers.get("x-edu-reason") == "rejected", f"x-edu-reason={headers.get('x-edu-reason')}, x-edu-error={headers.get('x-edu-error')}")
    print("     ينتظر تنبيه Grafana (حتى 90 ثانية)...")
    alert = wait("alert", lambda: [a for a in grafana("/api/prometheus/grafana/api/v1/alerts")["data"]["alerts"]
                                   if a["labels"].get("alertname") == "Event dead-lettered" and a["state"].lower() in ("alerting", "firing")], 90, 3)
    check("تنبيه «Event dead-lettered» يعمل", bool(alert),
          f"{alert[0]['annotations'].get('summary')} — {GRAFANA}/alerting/list" if alert else "")

    print("4) تتبع واحد عبر الخدمتين")
    query = urllib.parse.quote(f'{{ resource.service.name = "sis-api" && span.edu.tenant_id = "{tenant}" && name =~ "organization.*" }}')
    window = f"&start={int(started) - 60}&end={int(time.time()) + 600}"  # بلا نطاق زمني يبحث Tempo في الأحدث فقط
    traces = wait("tempo", lambda: [t for t in grafana(f"/api/datasources/proxy/uid/tempo/api/search?q={query}&limit=20{window}").get("traces", [])
                                    if t.get("rootServiceName") == "core-api"], 30, 2)
    if not traces:
        check("التتبع في Tempo", False)
    else:
        trace_id = min(traces, key=lambda t: int(t["startTimeUnixNano"]))["traceID"]  # إنشاء المدرسة
        spans = []
        for batch in grafana(f"/api/datasources/proxy/uid/tempo/api/traces/{trace_id}")["batches"]:
            service = next(a["value"]["stringValue"] for a in batch["resource"]["attributes"] if a["key"] == "service.name")
            for scope in batch["scopeSpans"]:
                for span in scope["spans"]:
                    spans.append((int(span["startTimeUnixNano"]), service, span["kind"].replace("SPAN_KIND_", "").lower(), span["name"]))
        spans.sort()
        services = sorted({s[1] for s in spans})
        check("طلب واحد، تتبع واحد", services == ["core-api", "sis-api"], f"{trace_id}: {len(spans)} span في {', '.join(services)}")
        t0 = spans[0][0]
        for start, service, kind, name in spans:
            if kind in ("server", "producer", "consumer"):
                print(f"     {(start - t0) / 1e6:7.1f}ms  {service:8} {kind:8} {name}")
        print(f"     في Grafana: Explore > Tempo > {trace_id}  ({GRAFANA})")

    print("\nالعرض اكتمل." if not FAILED else f"\nفشل: {FAILED}")
    sys.exit(1 if FAILED else 0)


if __name__ == "__main__":
    main()
