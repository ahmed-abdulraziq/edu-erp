-- المرحلة 8 من 1ب: نقل طالب بين مدرستين من مجموعة واحدة. الطالب وأولياء أمره هم الأشخاص أنفسهم، ولهم ملفات في المدرسة الثانية.
-- لا يُقرأ ملف من مدرسة أخرى إلا هكذا: بمعرّفه، ومن مدرسة تشترك مع المستأجر الجاري في مجموعة الآن، وليست إحداهما في التجربة.
CREATE FUNCTION identity.profiles_of_group_school(p_school uuid, p_profiles uuid[]) RETURNS TABLE (profile_id uuid, person_id uuid, kind text)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT f.id, f.person_id, f.kind::text FROM identity.profile f JOIN identity.person p ON p.id = f.person_id AND p.status = 'active'
    WHERE f.tenant_id = p_school AND f.id = ANY (p_profiles) AND f.kind IN ('student', 'guardian')
      AND EXISTS (SELECT 1 FROM org.v_group_school me JOIN org.v_group_school o ON o.group_tenant_id = me.group_tenant_id
                  WHERE me.school_tenant_id = platform.current_tenant() AND o.school_tenant_id = p_school AND o.school_tenant_id <> me.school_tenant_id
                    AND NOT commerce.on_trial(me.school_tenant_id) AND NOT commerce.on_trial(o.school_tenant_id))
$$;
REVOKE ALL ON FUNCTION identity.profiles_of_group_school(uuid, uuid[]) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION identity.profiles_of_group_school(uuid, uuid[]) TO edu_app;
