-- المرحلة 8 من 1ب: ولي أمر بأبناء في مدرستين شخص واحد.
-- قبل هذا: مدرستان سجّلتا رقمه قبل أن يدخل التطبيق = شخصان، فلا يدخل بأيهما (الرقم لأكثر من شخص)، ولا يُعرف أن أبناءه إخوة.
-- يُدمج في حالتين، وكلتاهما لشخص لم يدخل به أحد قط:
--   1) من أثبت أن الرقم بيده برمز الدخول. وهو الإثبات نفسه الذي يفتح له كل ملف منهما وحده.
--   2) مدرستان من مجموعة واحدة وافقتا على فهرس العائلات، والرقم نفسه عند كل منهما: كما داخل المدرسة الواحدة.

-- شخص لم يدخل به أحد: ملفاته كلها ولي أمر، ولا وسيلة موثّقة، ولا كلمة مرور، ولا دعوة
CREATE FUNCTION identity.unclaimed_guardian(p_person uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT EXISTS (SELECT 1 FROM identity.person p WHERE p.id = p_person AND p.status = 'active')
       AND EXISTS (SELECT 1 FROM identity.profile f WHERE f.person_id = p_person)
       AND NOT EXISTS (SELECT 1 FROM identity.profile f WHERE f.person_id = p_person AND f.kind <> 'guardian')
       AND NOT EXISTS (SELECT 1 FROM identity.person_identifier i WHERE i.person_id = p_person AND (i.verified_at IS NOT NULL OR i.kind = 'username'))
       AND NOT EXISTS (SELECT 1 FROM identity.person_identifier i JOIN identity.invitation v ON v.identifier_id = i.id WHERE i.person_id = p_person)
       AND NOT EXISTS (SELECT 1 FROM identity.credential c WHERE c.person_id = p_person)
       AND NOT EXISTS (SELECT 1 FROM identity.platform_operator o WHERE o.person_id = p_person)
$$;

-- false: لا يصح دمجهما (دخل به أحد، أو لكليهما ملف في المدرسة نفسها)، فلا يتغير شيء
CREATE FUNCTION identity.merge_person(p_from uuid, p_into uuid) RETURNS boolean LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    PERFORM 1 FROM identity.person p WHERE p.id IN (p_from, p_into) ORDER BY p.id FOR UPDATE;
    IF p_from = p_into OR NOT identity.unclaimed_guardian(p_from) OR NOT EXISTS (SELECT 1 FROM identity.person p WHERE p.id = p_into AND p.status = 'active')
       OR EXISTS (SELECT 1 FROM identity.profile a JOIN identity.profile b ON b.tenant_id = a.tenant_id AND b.kind = a.kind WHERE a.person_id = p_from AND b.person_id = p_into) THEN
        RETURN false;
    END IF;

    UPDATE identity.profile f SET person_id = p_into, version = f.version + 1 WHERE f.person_id = p_from;
    DELETE FROM identity.person_identifier i WHERE i.person_id = p_from
        AND EXISTS (SELECT 1 FROM identity.person_identifier o WHERE o.person_id = p_into AND o.kind = i.kind AND o.value_normalized = i.value_normalized);
    UPDATE identity.person_identifier i SET person_id = p_into,
           is_primary = i.is_primary AND NOT EXISTS (SELECT 1 FROM identity.person_identifier o WHERE o.person_id = p_into AND o.kind = i.kind AND o.is_primary)
        WHERE i.person_id = p_from;
    UPDATE notify.message m SET recipient_person_id = p_into WHERE m.recipient_person_id = p_from;
    UPDATE identity.person p SET merged_into_id = p_into WHERE p.merged_into_id = p_from;
    UPDATE identity.person p SET status = 'merged', merged_into_id = p_into, version = p.version + 1, updated_at = now() WHERE p.id = p_from;
    RETURN true;
END $$;

-- من أثبت أن الجوال بيده: كل ولي أمر مسجل به ولم يدخل به أحد يصير هو. تعيد من دُمج.
CREATE FUNCTION identity.claim_phone(p_phone text, p_person uuid) RETURNS SETOF uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public, pg_temp AS $$
DECLARE
    v_other uuid;
BEGIN
    FOR v_other IN SELECT DISTINCT i.person_id FROM identity.person_identifier i WHERE i.kind = 'phone' AND i.value_normalized = p_phone::citext AND i.verified_at IS NULL AND i.person_id <> p_person ORDER BY 1 LOOP
        IF identity.merge_person(v_other, p_person) THEN
            RETURN NEXT v_other;
        END IF;
    END LOOP;
END $$;

-- مدارس المجموعة التي وافقت على فهرس العائلات، إن كان المستأجر الجاري منها. ما زال في التجربة ليس منها: أرقامه للتدريب.
CREATE FUNCTION org.family_schools() RETURNS SETOF uuid LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT o.school_tenant_id FROM org.v_group_school me JOIN org.v_group_school o ON o.group_tenant_id = me.group_tenant_id
    WHERE me.school_tenant_id = platform.current_tenant() AND me.family_index_opt_in AND o.family_index_opt_in
      AND NOT commerce.on_trial(me.school_tenant_id) AND NOT commerce.on_trial(o.school_tenant_id)
$$;

-- ولي أمر بهذا الجوال في مدرسة أخرى منها. الموثّق أولًا، ثم الأقدم.
CREATE FUNCTION identity.guardians_in_group(p_phones text[]) RETURNS TABLE (phone text, person_id uuid) LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, public, pg_temp AS $$
    SELECT DISTINCT ON (w.phone) w.phone, i.person_id
    FROM unnest(p_phones) AS w (phone)
    JOIN identity.person_identifier i ON i.kind = 'phone' AND i.value_normalized = w.phone::citext
    JOIN identity.person p ON p.id = i.person_id AND p.status = 'active'
    WHERE EXISTS (SELECT 1 FROM identity.profile f WHERE f.person_id = i.person_id AND f.kind = 'guardian' AND f.status IN ('invited', 'active')
                  AND f.tenant_id IN (SELECT org.family_schools()) AND f.tenant_id <> platform.current_tenant())
    ORDER BY w.phone, i.verified_at IS NULL, p.created_at, p.id
$$;

-- مدرسة وافقت الآن: أولياء أمورها المسجلون بالجوال نفسه في مدرسة أخرى وافقت
CREATE FUNCTION identity.join_group_guardians() RETURNS TABLE (merged uuid, surviving uuid) LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
    v record;
BEGIN
    FOR v IN
        WITH known AS (
            SELECT i.value_normalized AS phone, f.person_id, bool_or(i.verified_at IS NOT NULL) AS verified, min(p.created_at) AS created, bool_or(f.tenant_id = platform.current_tenant()) AS mine
            FROM identity.profile f JOIN identity.person p ON p.id = f.person_id AND p.status = 'active' JOIN identity.person_identifier i ON i.person_id = f.person_id AND i.kind = 'phone'
            WHERE f.kind = 'guardian' AND f.status IN ('invited', 'active') AND f.tenant_id IN (SELECT org.family_schools())
            GROUP BY 1, 2
        ), ranked AS (
            SELECT k.person_id, first_value(k.person_id) OVER w AS surviving, bool_or(k.mine) OVER (PARTITION BY k.phone) AS mine FROM known k
            WINDOW w AS (PARTITION BY k.phone ORDER BY k.verified DESC, k.created, k.person_id)
        )
        SELECT DISTINCT ON (r.person_id) r.person_id, r.surviving FROM ranked r WHERE r.mine AND r.person_id <> r.surviving ORDER BY r.person_id, r.surviving
    LOOP
        IF identity.merge_person(v.person_id, v.surviving) THEN
            merged := v.person_id;
            surviving := v.surviving;
            RETURN NEXT;
        END IF;
    END LOOP;
END $$;

REVOKE ALL ON FUNCTION identity.unclaimed_guardian(uuid), identity.merge_person(uuid, uuid), identity.claim_phone(text, uuid), org.family_schools(), identity.guardians_in_group(text[]), identity.join_group_guardians() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION identity.unclaimed_guardian(uuid), identity.claim_phone(text, uuid), identity.guardians_in_group(text[]), identity.join_group_guardians() TO edu_app;

-- استعادة مدرسة إلى لحظة سبقت الدمج (tools/tenant-restore) تعيد ملفاتها باسم المدموج: تُنقل إلى الباقي في معاملة الاستعادة نفسها
CREATE FUNCTION platform.after_restore(p_tenant uuid) RETURNS void LANGUAGE sql SET search_path = pg_catalog, pg_temp AS $$
    UPDATE identity.profile f SET person_id = p.merged_into_id FROM identity.person p WHERE f.tenant_id = p_tenant AND p.id = f.person_id AND p.merged_into_id IS NOT NULL;
    UPDATE notify.message m SET recipient_person_id = p.merged_into_id FROM identity.person p WHERE m.tenant_id = p_tenant AND p.id = m.recipient_person_id AND p.merged_into_id IS NOT NULL;
$$;
REVOKE ALL ON FUNCTION platform.after_restore(uuid) FROM PUBLIC;
