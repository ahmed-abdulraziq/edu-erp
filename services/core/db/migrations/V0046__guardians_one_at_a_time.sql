-- المرحلة 8 من 1ب: الأب نفسه يُسجَّل مرتين في اللحظة نفسها: استيرادان في مدرستين من مجموعة، أو موظفان في مدرسة واحدة.
-- كل معاملة لا ترى شخص الأخرى قبل تثبيته، فيصير الأب شخصين ويضيع خصم الإخوة حتى يدخل برمز جواله. فتنتظر إحداهما الأخرى.
-- القفل للمجموعة إن كانت المدرسة في واحدة، وافقت على الفهرس أو لا: موافقة تصل أثناء تسجيل جارٍ تنتظره أيضًا. وإلا فللمدرسة وحدها.
CREATE FUNCTION identity.lock_guardians() RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    PERFORM pg_advisory_xact_lock(hashtextextended('guardians:' || coalesce(
        (SELECT g.group_tenant_id FROM org.v_group_school g WHERE g.school_tenant_id = platform.current_tenant()), platform.current_tenant())::text, 0));
END $$;
REVOKE ALL ON FUNCTION identity.lock_guardians() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION identity.lock_guardians() TO edu_app;
