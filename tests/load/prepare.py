"""تجهيز اختبار الحمل على المنظومة المحلية (docker compose up): مدرسة، ومسؤولها، وممرضها، وولي أمر، و400 طالب.

يكتب الرموز ومعرّفات الطلاب في artifacts/load/fixture.json لـ baseline.js. رموز الوصول تعيش 10 دقائق، فيُشغَّل قبل الاختبار مباشرة.
الاستعمال: python3 tests/load/prepare.py  (يستعمل دوال عرض المرحلة 2 للدخول)
"""
import importlib.util
import json
import os
import subprocess
import sys
import time
import uuid

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
_spec = importlib.util.spec_from_file_location("stage2", os.path.join(ROOT, "scripts", "demo-stage2.py"))
stage2 = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(stage2)
call, expect, password_login, last_message = stage2.call, stage2.expect, stage2.password_login, stage2.last_message
CORE, OPERATOR, STATE, SIS_SECRET = stage2.CORE, stage2.OPERATOR, stage2.STATE, stage2.SIS_SECRET
STUDENTS = int(os.environ.get("LOAD_STUDENTS", "400"))


def sql(db, query):
    return subprocess.run(["docker", "compose", "exec", "-T", "postgres", "psql", "-U", "postgres", "-d", db, "-tA", "-v", "ON_ERROR_STOP=1",
                           "-c", query], cwd=ROOT, check=True, capture_output=True, text=True).stdout.strip()


def staff_login(email, password, phone):
    """موظف من جهاز جديد: رمز برسالة، ثم الجهاز موثوق."""
    step = expect(f"كلمة مرور {email}", call("POST", f"{CORE}/auth/password", {"login": email, "password": password}), 200)
    return expect("الدخول برمز الرسالة", call("POST", f"{CORE}/connect/token", form={
        "grant_type": "urn:edu-erp:grant-type:mfa", "client_id": "staff-portal",
        "mfa_token": step["mfa_token"], "code": last_message(phone, "code")}), 200)["access_token"]


def main():
    secrets = json.load(open(STATE)) if os.path.exists(STATE) else {}
    op = password_login(*OPERATOR, "ops-console", secrets)
    json.dump(secrets, open(STATE, "w"))
    code = "load-" + uuid.uuid4().hex[:8]
    tenant = expect("مدرسة الاختبار", call("POST", f"{CORE}/ops/schools", {
        "name": {"ar": "مدرسة اختبار الحمل", "en": "Load test school"}, "short_code": code,
        "campuses": [{"code": "main", "name": {"ar": "الرئيسي"}}]}, op), 201)["tenant_id"]
    expect("اشتراك تجريبي", call("POST", f"{CORE}/ops/schools/{tenant}/trial", {"plan": "sis-complete", "committed_quantity": STUDENTS}, op), 201)
    stage2.go_live(tenant, STUDENTS, op)

    admin_email = f"admin.{code}@school.test"
    expect("دعوة المسؤول", call("POST", f"{CORE}/ops/schools/{tenant}/admins", {"email": admin_email, "display_name": {"ar": "مسؤول"}}, op), 201)
    expect("قبول الدعوة", call("POST", f"{CORE}/auth/invitations/accept",
           {"token": last_message(admin_email, "token"), "password": "load-admin-password"}), 204)
    admin = password_login(admin_email, "load-admin-password", "staff-portal", secrets)
    json.dump(secrets, open(STATE, "w"))

    nurse_email, nurse_phone = f"nurse.{code}@school.test", "+9665" + str(uuid.uuid4().int % 90_000_000 + 10_000_000)
    expect("دعوة الممرض", call("POST", f"{CORE}/staff/invitations", {
        "email": nurse_email, "display_name": {"ar": "ممرض"}, "role": "nurse", "phone": nurse_phone}, admin), 201)
    expect("قبول الدعوة", call("POST", f"{CORE}/auth/invitations/accept",
           {"token": last_message(nurse_email, "token"), "password": "load-nurse-password"}), 204)
    nurse = staff_login(nurse_email, "load-nurse-password", nurse_phone)

    service = expect("رمز خدمة إدارة الطلاب", call("POST", f"{CORE}/connect/token", form={
        "grant_type": "client_credentials", "client_id": "sis-service", "client_secret": SIS_SECRET, "scope": "core.profiles.write"}), 200)["access_token"]
    phone = "+9665" + str(uuid.uuid4().int % 90_000_000 + 10_000_000)
    guardian_profile = expect("ولي أمر", call("POST", f"{CORE}/tenants/{tenant}/profiles/resolve", {
        "kind": "guardian", "display_name": {"ar": "ولي أمر"}, "identifiers": [{"kind": "phone", "value": phone}], "invite": True},
        service, headers={"Idempotency-Key": str(uuid.uuid4())}), 200)
    expect("طلب رمز OTP", call("POST", f"{CORE}/auth/otp", {"phone": phone}), 202)
    guardian = expect("دخول ولي الأمر", call("POST", f"{CORE}/connect/token", form={
        "grant_type": "urn:edu-erp:grant-type:otp", "client_id": "guardian-app", "phone": phone, "code": last_message(phone, "code")}), 200)["access_token"]

    started = time.time()
    sql("edu_sis", f"""
        INSERT INTO student.student (tenant_id, profile_id, person_id, student_number, legal_name, birth_date, gender, nationality, id_type, id_number)
        SELECT '{tenant}', gen_random_uuid(), gen_random_uuid(), 'L-' || lpad(n::text, 5, '0'), jsonb_build_object('ar', 'طالب ' || n),
               date '2014-01-01' + n, CASE WHEN n % 2 = 0 THEN 'male' ELSE 'female' END, 'EG', 'passport', 'LP' || n
        FROM generate_series(1, {STUDENTS}) n""")
    sql("edu_sis", f"""
        INSERT INTO student.guardian_link (tenant_id, student_id, guardian_profile_id, guardian_person_id, relationship,
                                           is_financially_responsible, is_authorized_pickup, is_primary_contact)
        SELECT tenant_id, id, '{guardian_profile['profile_id']}', '{guardian_profile['person_id']}', 'father', true, true, true
        FROM student.student WHERE tenant_id = '{tenant}' AND student_number IN ('L-00001', 'L-00002')""")
    students = sql("edu_sis", f"SELECT id FROM student.student WHERE tenant_id = '{tenant}' ORDER BY student_number").split()
    print(f"  ✓ {len(students)} طالبًا في {time.time() - started:.1f} ثانية")

    out = os.path.join(ROOT, "artifacts", "load")
    os.makedirs(out, exist_ok=True)
    json.dump({"tenant": tenant, "admin": admin, "nurse": nurse, "guardian": guardian, "students": students},
              open(os.path.join(out, "fixture.json"), "w"))
    print(f"  ✓ artifacts/load/fixture.json (المدرسة {tenant})")


if __name__ == "__main__":
    sys.exit(main())
