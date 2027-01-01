-- ============================================================================
-- edu-erp: قاعدة النواة، مزوّدا الرسائل القصيرة (الشريحة 1ب، المرحلة 9)
-- PostgreSQL 16+. القواعد: docs/launch-readiness-ar.md (القسم 5)
-- المحتوى: من أرسل كل رسالة، ووصولها، وإعادة رمز لم يصل من المزوّد الآخر.
-- ============================================================================

ALTER TABLE notify.message
    ADD COLUMN provider        text,          -- للرسائل القصيرة: من قبلها
    ADD COLUMN delivered_at    timestamptz,   -- إشعار الوصول من المزوّد
    ADD COLUMN second_provider text,          -- رمز لم يصل أُرسل ثانية من غيره
    ADD COLUMN second_ref      text,
    ADD CONSTRAINT second_from_another CHECK (second_provider <> provider AND num_nulls(second_provider, second_ref) IN (0, 2));
CREATE INDEX message_receipt ON notify.message (provider_ref, provider) WHERE provider IS NOT NULL;
CREATE INDEX message_second_receipt ON notify.message (second_ref, second_provider) WHERE second_provider IS NOT NULL;

-- رسائل الدخول بلا مدرسة، ولا يقرؤها دور التطبيق ولا يعدّلها. فهذه الدوال الثلاث وحدها تمسها، بالمعرّف ولا تعيد من أُرسلت إليه.

-- إشعار الوصول. وصولها من أي مزوّد وصول، و«لم تصل» من أحدهما لا تمحوه.
CREATE FUNCTION notify.record_receipt(p_provider text, p_ref text, p_delivered boolean) RETURNS TABLE (seconds double precision, is_code boolean)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE v_id uuid;
BEGIN
    SELECT m.id INTO v_id FROM notify.message m
        WHERE (m.provider_ref = p_ref AND m.provider = p_provider) OR (m.second_ref = p_ref AND m.second_provider = p_provider)
        LIMIT 1 FOR UPDATE;
    IF v_id IS NULL THEN RETURN; END IF;
    RETURN QUERY
    WITH before AS (SELECT m.delivered_at FROM notify.message m WHERE m.id = v_id)
    UPDATE notify.message m
        SET delivered_at = CASE WHEN p_delivered THEN coalesce(m.delivered_at, now()) ELSE m.delivered_at END,
            status = CASE WHEN p_delivered OR m.delivered_at IS NOT NULL THEN 'delivered'
                          WHEN coalesce(m.second_provider, p_provider) = p_provider THEN 'failed'
                          ELSE m.status END,       -- الثاني في الطريق
            error = CASE WHEN p_delivered OR m.delivered_at IS NOT NULL THEN NULL
                         WHEN coalesce(m.second_provider, p_provider) = p_provider THEN 'undelivered'
                         ELSE m.error END
        FROM before b WHERE m.id = v_id
        RETURNING CASE WHEN p_delivered AND b.delivered_at IS NULL THEN extract(epoch FROM now() - coalesce(m.sent_at, m.created_at))::double precision END, m.payload ? 'code';
END $$;

CREATE FUNCTION notify.not_delivered(p_id uuid) RETURNS boolean
LANGUAGE sql SECURITY DEFINER STABLE SET search_path = pg_catalog, pg_temp AS $$
    SELECT coalesce((SELECT m.delivered_at IS NULL AND m.second_provider IS NULL FROM notify.message m WHERE m.id = p_id AND m.channel = 'sms'), false)
$$;

CREATE FUNCTION notify.sent_again(p_id uuid, p_provider text, p_ref text) RETURNS void
LANGUAGE sql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    UPDATE notify.message SET second_provider = p_provider, second_ref = p_ref, status = 'sent', error = NULL
        WHERE id = p_id AND delivered_at IS NULL AND second_provider IS NULL
$$;

REVOKE ALL ON FUNCTION notify.record_receipt(text, text, boolean), notify.not_delivered(uuid), notify.sent_again(uuid, text, text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION notify.record_receipt(text, text, boolean), notify.not_delivered(uuid), notify.sent_again(uuid, text, text) TO edu_app;
