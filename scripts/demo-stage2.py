#!/usr/bin/env python3
"""عرض المرحلة 2 على المنظومة المحلية (docker compose up)، بمكتبة بايثون القياسية وحدها.

يمر بما يمر به العميل الحقيقي عبر HTTP:
  1. موظف التشغيل يدخل بكلمة المرور وتطبيق المصادقة (يسجّله في أول تشغيل).
  2. ينشئ مدرسة بفرعين، واشتراكًا تجريبيًا، ويدعو مسؤولها.
  3. المسؤول يقبل الدعوة ويدخل بالتحقق المتعدد، وإدارة الطلاب تأخذ مدرسته من الرمز.
  4. إدارة الطلاب تضيف ولي أمر برمز خدمة، وولي الأمر يدخل برقمه ورمز OTP.
  5. ما ليس من صلاحية كل منهما يُرفض.

رسائل البريد والرسائل النصية لا تُرسل: يقرؤها العرض من /dev/messages (المحوّل الوهمي).
سر تطبيق المصادقة لموظف التشغيل يُحفظ في ~/.edu-erp-demo.json لتشغيلات لاحقة.
"""
import base64
import hashlib
import hmac
import json
import os
import struct
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
import uuid

CORE = os.environ.get("CORE_URL", "http://localhost:8081")
SIS = os.environ.get("SIS_URL", "http://localhost:8082")
OPERATOR = ("ops@edu-erp.local", "dev-only-operator")  # services/core/src/EduErp.Core.Api/appsettings.Development.json
SIS_SECRET = "dev-only-sis-secret"
STATE = os.path.expanduser("~/.edu-erp-demo.json")


def call(method, url, body=None, token=None, form=None, headers=None):
    data, hdrs = None, dict(headers or {})
    if form is not None:
        data = urllib.parse.urlencode(form).encode()
        hdrs["Content-Type"] = "application/x-www-form-urlencoded"
    elif body is not None:
        data = json.dumps(body).encode()
        hdrs["Content-Type"] = "application/json"
    if token:
        hdrs["Authorization"] = "Bearer " + token
    req = urllib.request.Request(url, data=data, method=method, headers=hdrs)
    try:
        with urllib.request.urlopen(req) as r:
            raw = r.read()
            return r.status, json.loads(raw) if raw else None
    except urllib.error.HTTPError as e:
        raw = e.read()
        try:
            return e.code, json.loads(raw) if raw else None
        except ValueError:
            return e.code, raw.decode(errors="replace")


def expect(label, result, status):
    code, body = result
    mark = "✓" if code == status else "✗"
    print(f"  {mark} {label}: {code}")
    if code != status:
        print("    ", body)
        sys.exit(1)
    return body


def totp(secret_b32, step=None):
    key = base64.b32decode(secret_b32 + "=" * (-len(secret_b32) % 8))
    step = int(time.time()) // 30 if step is None else step
    digest = hmac.new(key, struct.pack(">Q", step), hashlib.sha1).digest()
    offset = digest[-1] & 0x0F
    return "%06d" % ((struct.unpack(">I", digest[offset:offset + 4])[0] & 0x7FFFFFFF) % 1_000_000)


def claims(token):
    part = token.split(".")[1]
    return json.loads(base64.urlsafe_b64decode(part + "=" * (-len(part) % 4)))


def last_message(to, key):
    for m in expect(f"رسالة إلى {to} من المحوّل الوهمي", call("GET", f"{CORE}/dev/messages?to={urllib.parse.quote(to)}"), 200):
        if key in m["parameters"]:
            return m["parameters"][key]
    sys.exit(f"no message with {key} to {to}")


def password_login(login, password, client, secrets):
    step1 = expect(f"كلمة مرور {login}", call("POST", f"{CORE}/auth/password", {"login": login, "password": password}), 200)
    ticket = step1["mfa_token"]
    if step1["mfa"] == "enroll":
        setup = expect("تسجيل تطبيق المصادقة", call("POST", f"{CORE}/auth/mfa/totp/setup", {"mfa_token": ticket}), 200)
        secrets[login] = setup["secret"]
        ticket = setup["mfa_token"]
        code = totp(secrets[login])
    else:
        if login not in secrets:
            sys.exit(f"{login} has an authenticator but its secret is not in {STATE}; reset the stack (docker compose down -v)")
        time.sleep(31 - time.time() % 30)  # خطوة زمنية جديدة: الرمز لا يُقبل مرتين
        code = totp(secrets[login])
    tokens = expect("رمز الدخول (التحقق المتعدد)", call("POST", f"{CORE}/connect/token", form={
        "grant_type": "urn:edu-erp:grant-type:mfa", "client_id": client, "mfa_token": ticket, "code": code}), 200)
    return tokens["access_token"]


def go_live(tenant, students, op):
    """عقد مدرسة تجريبية: السنة الأولى مجانية. قبله المدرسة في تجربتها: حتى 100 طالب، ولا مستند حقيقي ولا دخول لأولياء الأمور."""
    at = f"{CORE}/ops/schools/{tenant}"
    expect("بيانات فاتورة المدرسة", call("PUT", f"{at}/billing-details", {
        "name": "مدارس العرض للتعليم", "vat_number": None, "commercial_registration": "4030099999", "street": "شارع التحلية",
        "building_number": "2210", "district": "الروضة", "city": "جدة", "postal_zone": "23434"}, op), 200)
    today = time.strftime("%Y-%m-%d", time.gmtime(time.time() + 3 * 3600))
    expect("عقد مدرسة تجريبية", call("POST", f"{at}/contract", {
        "plan": "sis-complete", "students": students, "starts_on": today, "term_years": 1, "installments": 1,
        "assisted_setup": False, "discount_kind": "pilot"}, op), 201)
    for _ in range(150):
        if subprocess.run(["docker", "compose", "exec", "-T", "postgres", "psql", "-U", "postgres", "-d", "edu_sis", "-tAc",
                           f"SELECT 1 FROM lifecycle.trial WHERE tenant_id = '{tenant}' AND cleared_at IS NOT NULL"],
                          cwd=os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."), check=True, capture_output=True, text=True).stdout.strip() == "1":
            return
        time.sleep(0.2)
    sys.exit("the contract did not reach the student service")


def main():
    secrets = json.load(open(STATE)) if os.path.exists(STATE) else {}

    print("1) موظف التشغيل")
    op = password_login(*OPERATOR, "ops-console", secrets)
    json.dump(secrets, open(STATE, "w"))

    print("2) مدرسة بفرعين واشتراك تجريبي ومسؤول")
    code = "demo-" + uuid.uuid4().hex[:8]
    school = expect("إنشاء المدرسة", call("POST", f"{CORE}/ops/schools", {
        "name": {"ar": "مدارس العرض", "en": "Demo Schools"}, "short_code": code,
        "campuses": [{"code": "boys", "name": {"ar": "بنين"}}, {"code": "girls", "name": {"ar": "بنات"}}]}, op), 201)
    tenant = school["tenant_id"]
    trial = expect("الاشتراك التجريبي (المتكاملة)", call("POST", f"{CORE}/ops/schools/{tenant}/trial",
                   {"plan": "sis-complete", "committed_quantity": 300}, op), 201)
    print(f"     {len(trial['features'])} ميزة، حتى {trial['period_end']}")
    go_live(tenant, 300, op)
    admin_email = f"admin.{code}@school.test"
    expect("دعوة المسؤول", call("POST", f"{CORE}/ops/schools/{tenant}/admins",
           {"email": admin_email, "display_name": {"ar": "مسؤول العرض"}}, op), 201)

    print("3) المسؤول")
    expect("قبول الدعوة", call("POST", f"{CORE}/auth/invitations/accept",
           {"token": last_message(admin_email, "token"), "password": "demo-admin-password"}), 204)
    admin = password_login(admin_email, "demo-admin-password", "staff-portal", secrets)
    me = expect("إدارة الطلاب: /me", call("GET", f"{SIS}/me", token=admin), 200)
    print(f"     المدرسة من الرمز: {me['tenant_id']} (المطلوبة {tenant})")
    expect("إدارة الطلاب: قائمة الطلاب", call("GET", f"{SIS}/students", token=admin), 200)
    expect("رفض: اللوحة الداخلية للمسؤول", call("GET", f"{CORE}/ops/schools", token=admin), 403)

    print("4) موظف: رمز برسالة عند الجهاز الجديد")
    staff_email = f"registrar.{code}@school.test"
    staff_phone = "+9665" + str(uuid.uuid4().int % 90_000_000 + 10_000_000)
    expect("المسؤول يدعو مسجّلًا بجواله", call("POST", f"{CORE}/staff/invitations", {
        "email": staff_email, "display_name": {"ar": "مسجّل العرض"}, "role": "registrar", "phone": staff_phone}, admin), 201)
    expect("قبول الدعوة", call("POST", f"{CORE}/auth/invitations/accept",
           {"token": last_message(staff_email, "token"), "password": "demo-staff-password"}), 204)
    step1 = expect("كلمة المرور من جهاز جديد", call("POST", f"{CORE}/auth/password",
                   {"login": staff_email, "password": "demo-staff-password"}), 200)
    print(f"     الخطوة الثانية: {step1['mfa']}، إلى {step1['phone_hint']}")
    tokens = expect("الدخول برمز الرسالة", call("POST", f"{CORE}/connect/token", form={
        "grant_type": "urn:edu-erp:grant-type:mfa", "client_id": "staff-portal",
        "mfa_token": step1["mfa_token"], "code": last_message(staff_phone, "code")}), 200)
    step2 = expect("كلمة المرور من الجهاز نفسه", call("POST", f"{CORE}/auth/password", {
        "login": staff_email, "password": "demo-staff-password", "device_token": tokens["device_token"]}), 200)
    print(f"     الخطوة الثانية: {step2['mfa']} (جهاز موثوق، بلا رمز)")
    registrar = expect("الدخول بالجهاز الموثوق", call("POST", f"{CORE}/connect/token", form={
        "grant_type": "urn:edu-erp:grant-type:mfa", "client_id": "staff-portal", "mfa_token": step2["mfa_token"]}), 200)["access_token"]
    expect("إدارة الطلاب: قائمة الطلاب", call("GET", f"{SIS}/students", token=registrar), 200)
    expect("رفض: إعدادات الرسوم للمسجّل", call("GET", f"{SIS}/fees/settings", token=registrar), 403)

    print("5) ولي الأمر")
    service = expect("رمز خدمة إدارة الطلاب", call("POST", f"{CORE}/connect/token", form={
        "grant_type": "client_credentials", "client_id": "sis-service", "client_secret": SIS_SECRET,
        "scope": "core.profiles.write"}), 200)["access_token"]
    phone = "+9665" + str(uuid.uuid4().int % 90_000_000 + 10_000_000)
    expect("إضافة ولي أمر (resolveProfile)", call("POST", f"{CORE}/tenants/{tenant}/profiles/resolve", {
        "kind": "guardian", "display_name": {"ar": "ولي أمر العرض"},
        "identifiers": [{"kind": "phone", "value": phone}], "invite": True}, service,
        headers={"Idempotency-Key": str(uuid.uuid4())}), 200)
    expect("طلب رمز OTP", call("POST", f"{CORE}/auth/otp", {"phone": phone}), 202)
    guardian = expect("الدخول بالرمز", call("POST", f"{CORE}/connect/token", form={
        "grant_type": "urn:edu-erp:grant-type:otp", "client_id": "guardian-app",
        "phone": phone, "code": last_message(phone, "code")}), 200)["access_token"]
    print(f"     أذونات ولي الأمر: {claims(guardian).get('perm')}")
    expect("أبنائي", call("GET", f"{SIS}/my/children", token=guardian), 200)
    expect("رفض: قائمة طلاب المدرسة", call("GET", f"{SIS}/students", token=guardian), 403)
    expect("رفض: إعدادات الرسوم", call("GET", f"{SIS}/fees/settings", token=guardian), 403)

    print("\nالعرض اكتمل.")


if __name__ == "__main__":
    main()
