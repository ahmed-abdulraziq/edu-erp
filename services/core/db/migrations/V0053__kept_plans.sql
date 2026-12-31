-- دالتان تُستدعيان مع كل فتح للتطبيق وكل رسالة. دوال SQL لا تحفظ خطتها بين النداءات فتُخطَّط كل مرة (أضعاف زمن التنفيذ)،
-- وplpgsql تحفظها على الاتصال. النص والصلاحيات كما كانت.

CREATE OR REPLACE FUNCTION identity.profiles_of_person(p_person uuid)
RETURNS TABLE (profile_id uuid, tenant_id uuid, kind identity.profile_kind, status identity.profile_status, organization_name jsonb)
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
#variable_conflict use_column
BEGIN
    RETURN QUERY
    SELECT p.id, p.tenant_id, p.kind, p.status, o.name
    FROM identity.profile p
    JOIN org.tenant t ON t.id = p.tenant_id
    JOIN org.organization o ON o.id = t.organization_id
    WHERE p.person_id = p_person
      AND (p.valid_to IS NULL OR p.valid_to > current_date)
      AND (p.kind <> 'guardian'
           OR EXISTS (SELECT 1 FROM identity.profile s WHERE s.person_id = p.person_id AND s.tenant_id = p.tenant_id AND s.kind IN ('staff', 'teacher') AND s.status = 'active')
           OR NOT commerce.on_trial(p.tenant_id))
    ORDER BY p.created_at, p.id;
END $$;

CREATE OR REPLACE FUNCTION notify.trial_stops(p_tenant uuid, p_forced boolean, p_person uuid, p_channel text, p_to text, p_template text)
RETURNS text
LANGUAGE plpgsql STABLE SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    -- أغلب الرسائل لمدارس ليست في تجربة
    IF NOT (p_forced OR commerce.on_trial(p_tenant)) THEN
        RETURN NULL;
    END IF;

    RETURN CASE
        WHEN p_template = 'auth.invitation' THEN
            CASE WHEN (SELECT count(*) FROM notify.message m WHERE m.tenant_id = p_tenant AND m.template_code = 'auth.invitation' AND m.status = 'sent' AND m.created_at > now() - interval '1 day') >= 30
                 THEN 'trial_limit' END
        WHEN p_template LIKE 'billing.%' OR p_template LIKE 'signup.%' OR p_template IN ('auth.otp', 'auth.password_reset') THEN NULL
        WHEN NOT EXISTS (
            SELECT 1 FROM identity.profile p
            WHERE p.tenant_id = p_tenant AND p.kind IN ('staff', 'teacher') AND p.status = 'active' AND (p_person IS NULL OR p.person_id = p_person)
              AND ((p_person IS NOT NULL AND p_channel NOT IN ('sms', 'email')) OR EXISTS (
                    SELECT 1 FROM identity.person_identifier i WHERE i.person_id = p.person_id AND i.verified_at IS NOT NULL
                      AND i.kind = CASE p_channel WHEN 'sms' THEN 'phone' ELSE 'email' END::identity.identifier_kind AND i.value_normalized::text = lower(p_to)))) THEN 'trial'
        WHEN p_channel = 'sms' AND (SELECT coalesce(sum(m.sms_parts), 0) FROM notify.message m WHERE m.tenant_id = p_tenant AND m.channel = 'sms' AND m.status IN ('sent', 'delivered')) >= 100 THEN 'trial_limit'
    END;
END $$;
