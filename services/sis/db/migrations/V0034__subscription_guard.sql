-- الشريحة 1ب، المرحلة 6: «قراءة فقط» في الأعمال الخلفية.
-- المنع في النقاط مكانه الخدمة (SubscriptionGuard). وهنا ما يعمل بلا طلب: لا فاتورة جديدة ولا تذكير ولا رسالة جماعية لمدرسة توقفت كتابتها.
-- ويستمر ما هو التزام سابق: رفع الفواتير للهيئة، وتسجيل مال وصل حساب المدرسة، ومطابقته، والحذف الذي تفرضه الخصوصية، وتنبيهات ما حدث فعلًا.

CREATE FUNCTION ref.writable(p_tenant uuid) RETURNS boolean
LANGUAGE sql STABLE AS $$
    -- لا لقطة بعد: مدرسة قيد الإعداد
    SELECT NOT EXISTS (SELECT 1 FROM ref.entitlement e WHERE e.tenant_id = p_tenant AND e.lifecycle_state NOT IN ('trial', 'active', 'grace'))
$$;
GRANT EXECUTE ON FUNCTION ref.writable(uuid) TO edu_app;

CREATE OR REPLACE FUNCTION fees.due_to_issue(p_now timestamp with time zone DEFAULT now())
 RETURNS TABLE(tenant_id uuid, academic_year_id uuid, due_on date, local_day date)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
    WITH school AS (
        SELECT s.tenant_id, s.invoice_lead_days, (p_now AT TIME ZONE o.timezone)::date AS today
        FROM fees.settings s JOIN ref.organization o ON o.tenant_id = s.tenant_id
        WHERE s.auto_issue AND ref.writable(s.tenant_id) AND (p_now AT TIME ZONE o.timezone)::time >= time '06:00'
          AND s.auto_issued_on IS DISTINCT FROM (p_now AT TIME ZONE o.timezone)::date
          AND EXISTS (SELECT 1 FROM ref.entitlement e WHERE e.tenant_id = s.tenant_id AND e.feature_code = 'sis.fees' AND e.enabled)
          AND EXISTS (SELECT 1 FROM einvoice.signing_unit u WHERE u.tenant_id = s.tenant_id)
    )
    SELECT DISTINCT s.tenant_id, y.id, i.due_on, s.today
    FROM school s
    JOIN academic.academic_year y ON y.tenant_id = s.tenant_id AND y.status = 'open'
    JOIN fees.installment_plan p ON p.tenant_id = y.tenant_id AND p.academic_year_id = y.id
    JOIN fees.installment i ON i.tenant_id = p.tenant_id AND i.plan_id = p.id
    WHERE i.due_on >= s.today AND i.due_on - s.invoice_lead_days <= s.today
      AND EXISTS (SELECT 1 FROM fees.fee_structure f WHERE f.tenant_id = y.tenant_id AND f.academic_year_id = y.id AND f.status = 'approved')
    ORDER BY 1, 3
$function$;


CREATE OR REPLACE FUNCTION fees.due_to_remind(p_now timestamp with time zone)
 RETURNS TABLE(tenant_id uuid, local_day date)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
    SELECT s.tenant_id, (p_now AT TIME ZONE o.timezone)::date
    FROM fees.settings s JOIN ref.organization o ON o.tenant_id = s.tenant_id
    WHERE ref.writable(s.tenant_id) AND (p_now AT TIME ZONE o.timezone)::time >= time '09:00'
      AND s.reminded_on IS DISTINCT FROM (p_now AT TIME ZONE o.timezone)::date
      AND EXISTS (SELECT 1 FROM ref.entitlement e WHERE e.tenant_id = s.tenant_id AND e.feature_code = 'sis.fees' AND e.enabled)
$function$;


CREATE OR REPLACE FUNCTION comms.waiting_tenants(p_now timestamp with time zone)
 RETURNS TABLE(tenant_id uuid)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
    SELECT DISTINCT r.tenant_id FROM comms.recipient r WHERE r.status = 'waiting' AND r.next_attempt_at <= p_now AND ref.writable(r.tenant_id)
$function$;


