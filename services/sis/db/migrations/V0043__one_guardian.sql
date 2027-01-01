-- دُمج شخصان في النواة (PersonMerged): كل مرجع إلى المدموج يصير إلى الباقي، في كل المدارس، ومنه فهرس العائلات بزناده.
CREATE FUNCTION ref.merge_person(p_merged uuid, p_surviving uuid) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
BEGIN
    -- الحدثان بلا ترتيب مضمون: قد يصل الدمج قبل نسخة أحدهما
    INSERT INTO ref.person (person_id, display_name, preferred_locale, status, version)
        SELECT p_surviving, coalesce((SELECT p.display_name FROM ref.person p WHERE p.person_id = p_merged), '{}'), 'ar', 'active', 0 ON CONFLICT (person_id) DO NOTHING;
    INSERT INTO ref.person (person_id, display_name, preferred_locale, status, version, merged_into_id) VALUES (p_merged, '{}', 'ar', 'merged', 0, p_surviving)
        ON CONFLICT (person_id) DO UPDATE SET status = 'merged', merged_into_id = p_surviving;
    UPDATE ref.person p SET merged_into_id = p_surviving WHERE p.merged_into_id = p_merged AND p.person_id <> p_surviving;
END $$;
REVOKE ALL ON FUNCTION ref.merge_person(uuid, uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION ref.merge_person(uuid, uuid) TO edu_app;

-- ما كُتب من قبل ينتقل، وما يُكتب بعد باسم المدموج (رد النواة سبق الدمج بلحظة) يُكتب باسم الباقي
CREATE FUNCTION ref.follow_merge() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
    v_school uuid;
BEGIN
    FOR v_school IN SELECT DISTINCT f.tenant_id FROM ref.profile f WHERE f.person_id = NEW.person_id ORDER BY 1 LOOP
        UPDATE student.guardian_link g SET guardian_person_id = NEW.merged_into_id WHERE g.tenant_id = v_school AND g.guardian_person_id = NEW.person_id;
    END LOOP;
    UPDATE ref.profile f SET person_id = NEW.merged_into_id WHERE f.person_id = NEW.person_id;
    RETURN NULL;
END $$;
CREATE TRIGGER follow_merge AFTER UPDATE OF merged_into_id ON ref.person FOR EACH ROW WHEN (NEW.merged_into_id IS NOT NULL AND OLD.merged_into_id IS DISTINCT FROM NEW.merged_into_id) EXECUTE FUNCTION ref.follow_merge();

CREATE FUNCTION ref.surviving_guardian() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
BEGIN
    NEW.guardian_person_id := coalesce((SELECT p.merged_into_id FROM ref.person p WHERE p.person_id = NEW.guardian_person_id), NEW.guardian_person_id);
    RETURN NEW;
END $$;
CREATE FUNCTION ref.surviving_person() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
BEGIN
    NEW.person_id := coalesce((SELECT p.merged_into_id FROM ref.person p WHERE p.person_id = NEW.person_id), NEW.person_id);
    RETURN NEW;
END $$;
CREATE TRIGGER surviving_person BEFORE INSERT ON student.guardian_link FOR EACH ROW EXECUTE FUNCTION ref.surviving_guardian();
CREATE TRIGGER surviving_person BEFORE INSERT ON ref.profile FOR EACH ROW EXECUTE FUNCTION ref.surviving_person();
CREATE INDEX person_merged_into ON ref.person (merged_into_id) WHERE merged_into_id IS NOT NULL;

-- استعادة مدرسة إلى لحظة سابقة (tools/tenant-restore): من دُمج بعدها يعود باسم الباقي، وفهرس العائلات (عند المجموعة لا عندها) يُحسب من جديد
CREATE FUNCTION platform.after_restore(p_tenant uuid) RETURNS void LANGUAGE sql SET search_path = pg_catalog, pg_temp AS $$
    UPDATE student.guardian_link g SET guardian_person_id = p.merged_into_id FROM ref.person p WHERE g.tenant_id = p_tenant AND p.person_id = g.guardian_person_id AND p.merged_into_id IS NOT NULL;
    UPDATE ref.profile f SET person_id = p.merged_into_id FROM ref.person p WHERE f.tenant_id = p_tenant AND p.person_id = f.person_id AND p.merged_into_id IS NOT NULL;
    SELECT family.sync(p_tenant, NULL);
$$;
REVOKE ALL ON FUNCTION platform.after_restore(uuid) FROM PUBLIC;
