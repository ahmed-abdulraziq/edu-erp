-- الشريحة 1أ، المرحلة 3: إعداد الرسوم، وإصدار الفواتير، والإشعارات الدائنة، وفاتورة.

-- ---------------------------------------------------------------------
-- 1) إعداد الرسوم
-- ---------------------------------------------------------------------
ALTER TABLE fees.settings
    ADD COLUMN auto_issue     boolean NOT NULL DEFAULT true,   -- إصدار كل قسط آليًا قبل استحقاقه بالمدة المحددة
    ADD COLUMN auto_issued_on date;                            -- آخر يوم (بتوقيت المدرسة) فحصته المهمة المجدولة

-- الكتب مثلًا تُفوتر كلها مع القسط الأول، والدراسية والأنشطة بنسب الخطة.
ALTER TABLE fees.fee_item
    ADD COLUMN billing    text NOT NULL DEFAULT 'installments' CHECK (billing IN ('installments', 'first_installment')),
    ADD COLUMN sort_order smallint NOT NULL DEFAULT 0;
-- رصيد من النظام السابق: خارج نطاق الضريبة هنا، فقد فُوتر هناك.
ALTER TABLE fees.fee_item DROP CONSTRAINT fee_item_tax_category_check;
ALTER TABLE fees.fee_item ADD CONSTRAINT fee_item_tax_category_check CHECK (tax_category IN ('education', 'standard', 'opening_balance'));

ALTER TABLE fees.installment_plan ADD COLUMN is_default boolean NOT NULL DEFAULT false;
CREATE UNIQUE INDEX installment_plan_one_default ON fees.installment_plan (tenant_id, academic_year_id) WHERE is_default;

-- المنحة قيمتها في قرار كل طالب: النوع بلا قيمة، والقيمة عند المنح.
ALTER TABLE fees.discount_type
    ALTER COLUMN value DROP NOT NULL,
    ADD COLUMN sort_order smallint NOT NULL DEFAULT 0,
    ADD CONSTRAINT discount_type_sibling_value CHECK (kind <> 'sibling' OR value IS NOT NULL);
ALTER TABLE fees.student_discount
    ADD COLUMN value numeric(14,2) CHECK (value > 0),
    ADD COLUMN revoked_by uuid;

-- ---------------------------------------------------------------------
-- 2) الإصدار
-- ---------------------------------------------------------------------
-- عملية إصدار: قسط (بتاريخ استحقاقه) أو أرصدة افتتاحية، يدوية أو مجدولة.
CREATE TABLE fees.issue_run (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid NOT NULL,
    academic_year_id uuid NOT NULL,
    kind             text NOT NULL CHECK (kind IN ('installment', 'opening_balance')),
    installment_seq  smallint NOT NULL,
    due_on           date,
    trigger          text NOT NULL CHECK (trigger IN ('manual', 'scheduled')),
    issued_by        uuid,                    -- ملف الموظف؛ فارغ للمجدول
    issued_at        timestamptz NOT NULL,
    invoice_count    integer NOT NULL CHECK (invoice_count > 0),
    total            numeric(14,2) NOT NULL,
    UNIQUE (tenant_id, id),
    FOREIGN KEY (tenant_id, academic_year_id) REFERENCES academic.academic_year(tenant_id, id),
    CHECK ((kind = 'installment') = (due_on IS NOT NULL)),
    CHECK ((trigger = 'manual') = (issued_by IS NOT NULL))
);
CREATE INDEX issue_run_year ON fees.issue_run (tenant_id, academic_year_id, issued_at DESC);

ALTER TABLE fees.invoice
    ADD COLUMN issue_run_id uuid,
    -- الأسماء والبائع كما كانت لحظة الإصدار: يُطبع منها PDF، فلا يتغير مستند صادر بتغيير اسم أو عنوان
    ADD COLUMN snapshot jsonb NOT NULL DEFAULT '{}',
    ADD FOREIGN KEY (tenant_id, issue_run_id) REFERENCES fees.issue_run(tenant_id, id);
CREATE INDEX invoice_run ON fees.invoice (tenant_id, issue_run_id);
CREATE INDEX invoice_guardian ON fees.invoice (tenant_id, guardian_profile_id, issued_at DESC);
CREATE INDEX invoice_line_student ON fees.invoice_line (tenant_id, student_id);

-- الفاتورة تجمع أبناء ولي الأمر الذين يستحق قسطهم في اليوم نفسه، ولكل طالب خطته. فالتكرار يُمنع حيث يحدث:
-- قسط الطالب يُفوتر مرة واحدة، ولا يعود متاحًا إلا بإشعار دائن كامل طُلبت معه إعادة الإصدار.
DROP INDEX fees.invoice_one_per_installment;
CREATE TABLE fees.billed_installment (
    tenant_id        uuid NOT NULL,
    enrollment_id    uuid NOT NULL,
    installment_seq  smallint NOT NULL CHECK (installment_seq >= 0),   -- 0 = الرصيد الافتتاحي
    student_id       uuid NOT NULL,
    invoice_id       uuid NOT NULL,
    released_by      uuid,                    -- الإشعار الدائن الذي أتاح إعادة الإصدار
    PRIMARY KEY (tenant_id, invoice_id, enrollment_id),
    FOREIGN KEY (tenant_id, enrollment_id) REFERENCES student.enrollment(tenant_id, id),
    FOREIGN KEY (tenant_id, invoice_id) REFERENCES fees.invoice(tenant_id, id),
    FOREIGN KEY (tenant_id, released_by) REFERENCES fees.credit_note(tenant_id, id)
);
CREATE UNIQUE INDEX billed_once ON fees.billed_installment (tenant_id, enrollment_id, installment_seq) WHERE released_by IS NULL;

-- أرقام متتالية لدفعة فواتير في استدعاء واحد. يعيد أول رقم؛ والقفل حتى نهاية المعاملة كما في الواحد.
CREATE FUNCTION platform.next_document_numbers(p_tenant uuid, p_code text, p_year integer, p_count integer)
RETURNS bigint LANGUAGE plpgsql AS $$
DECLARE n bigint;
BEGIN
    IF p_count < 1 THEN RAISE EXCEPTION 'count must be positive'; END IF;
    INSERT INTO platform.document_series (tenant_id, code, year) VALUES (p_tenant, p_code, p_year) ON CONFLICT DO NOTHING;
    UPDATE platform.document_series SET next_number = next_number + p_count
        WHERE tenant_id = p_tenant AND code = p_code AND year = p_year
        RETURNING next_number - p_count INTO n;
    RETURN n;
END $$;
GRANT EXECUTE ON FUNCTION platform.next_document_numbers(uuid, text, integer, integer) TO edu_app;

-- ---------------------------------------------------------------------
-- 3) الإشعار الدائن بسطوره
-- ---------------------------------------------------------------------
ALTER TABLE fees.credit_note
    ADD COLUMN note       text CHECK (length(note) <= 500),
    ADD COLUMN request_id uuid,               -- تكرار الطلب نفسه يعيد الإشعار نفسه
    ADD CONSTRAINT credit_note_request UNIQUE (tenant_id, request_id);
CREATE INDEX credit_note_invoice ON fees.credit_note (tenant_id, invoice_id);

CREATE TABLE fees.credit_note_line (
    tenant_id        uuid NOT NULL,
    credit_note_id   uuid NOT NULL,
    invoice_line_id  uuid NOT NULL,
    amount           numeric(14,2) NOT NULL CHECK (amount > 0),        -- قبل الضريبة
    tax_amount       numeric(14,2) NOT NULL CHECK (tax_amount >= 0),
    PRIMARY KEY (tenant_id, credit_note_id, invoice_line_id),
    FOREIGN KEY (tenant_id, credit_note_id) REFERENCES fees.credit_note(tenant_id, id),
    FOREIGN KEY (invoice_line_id) REFERENCES fees.invoice_line(id)
);
CREATE INDEX credit_note_line_invoice_line ON fees.credit_note_line (tenant_id, invoice_line_id);
CREATE TRIGGER credit_note_line_append_only BEFORE UPDATE OR DELETE ON fees.credit_note_line
    FOR EACH ROW EXECUTE FUNCTION fees.append_only();

-- عند الالتزام: إجماليات الإشعار = سطوره، والسطور من فاتورته، ولا يتجاوز المعاد من سطر صافيه وضريبته.
CREATE FUNCTION fees.check_credit_note() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE cn fees.credit_note; s numeric; t numeric; n int; bad record; v_id uuid;
BEGIN
    IF platform.purging(NEW.tenant_id) THEN RETURN NULL; END IF;
    v_id := CASE TG_TABLE_NAME WHEN 'credit_note' THEN (to_jsonb(NEW)->>'id')::uuid ELSE (to_jsonb(NEW)->>'credit_note_id')::uuid END;
    SELECT * INTO cn FROM fees.credit_note WHERE tenant_id = NEW.tenant_id AND id = v_id;
    SELECT COALESCE(sum(l.amount), 0), COALESCE(sum(l.tax_amount), 0), count(*) FILTER (WHERE il.invoice_id IS DISTINCT FROM cn.invoice_id)
        INTO s, t, n
        FROM fees.credit_note_line l JOIN fees.invoice_line il ON il.id = l.invoice_line_id
        WHERE l.tenant_id = cn.tenant_id AND l.credit_note_id = cn.id;
    IF n > 0 THEN RAISE EXCEPTION 'credit note % has lines of another invoice', cn.number; END IF;
    IF (cn.subtotal, cn.tax_total) IS DISTINCT FROM (s, t) THEN
        RAISE EXCEPTION 'credit note % totals (%, %) do not match its lines (%, %)', cn.number, cn.subtotal, cn.tax_total, s, t;
    END IF;
    SELECT il.id INTO bad
        FROM fees.credit_note_line mine
        JOIN fees.invoice_line il ON il.id = mine.invoice_line_id
        JOIN fees.credit_note_line every ON every.tenant_id = mine.tenant_id AND every.invoice_line_id = mine.invoice_line_id
        WHERE mine.tenant_id = cn.tenant_id AND mine.credit_note_id = cn.id
        GROUP BY il.id
        HAVING sum(every.amount) > il.amount - il.discount OR sum(every.tax_amount) > il.tax_amount
        LIMIT 1;
    IF FOUND THEN RAISE EXCEPTION 'credit notes exceed invoice line %', bad.id; END IF;
    RETURN NULL;
END $$;
CREATE CONSTRAINT TRIGGER credit_note_totals AFTER INSERT ON fees.credit_note
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION fees.check_credit_note();
CREATE CONSTRAINT TRIGGER credit_note_line_totals AFTER INSERT ON fees.credit_note_line
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION fees.check_credit_note();

-- ---------------------------------------------------------------------
-- 4) فاتورة
-- ---------------------------------------------------------------------
-- بيانات البائع كما في السجل التجاري والتسجيل الضريبي: تُكتب على كل مستند.
CREATE TABLE einvoice.seller (
    tenant_id               uuid PRIMARY KEY,
    registration_name       text NOT NULL CHECK (length(registration_name) BETWEEN 3 AND 200),
    vat_number              text NOT NULL CHECK (vat_number ~ '^3[0-9]{13}3$'),
    commercial_registration text NOT NULL CHECK (commercial_registration ~ '^[0-9]{10}$'),
    street                  text NOT NULL,
    building_number         text NOT NULL CHECK (building_number ~ '^[0-9]{4}$'),
    district                text NOT NULL,
    city                    text NOT NULL,
    postal_zone             text NOT NULL CHECK (postal_zone ~ '^[0-9]{5}$'),
    updated_by              uuid NOT NULL,
    updated_at              timestamptz NOT NULL DEFAULT now()
);

-- وحدة التوقيع (EGS): مفتاح المدرسة وشهادتها من الهيئة. المفتاح والسر مشفران بمفاتيح الحقول، ولا يخرجان في أي رد.
CREATE TABLE einvoice.signing_unit (
    tenant_id        uuid PRIMARY KEY,
    environment      text NOT NULL CHECK (environment IN ('stub', 'sandbox', 'simulation', 'production')),
    serial_number    text NOT NULL,
    vat_number       text NOT NULL,           -- الرقم الضريبي الذي صدرت به الشهادة
    private_key_enc  bytea NOT NULL,
    certificate      bytea NOT NULL,          -- DER
    api_token_enc    bytea,
    api_secret_enc   bytea,
    key_version      smallint NOT NULL,
    registered_at    timestamptz NOT NULL DEFAULT now(),
    expires_at       timestamptz NOT NULL
);

-- طابور الرفع: يُعاد ما فشل لعطل بعد مهلة متزايدة، والمرفوض يُعرض للمدرسة ولا يُعاد.
ALTER TABLE einvoice.zatca_document
    ADD COLUMN environment     text NOT NULL DEFAULT 'stub' CHECK (environment IN ('stub', 'sandbox', 'simulation', 'production')),
    ADD COLUMN created_at      timestamptz NOT NULL DEFAULT now(),
    ADD COLUMN attempts        smallint NOT NULL DEFAULT 0,
    ADD COLUMN next_attempt_at timestamptz NOT NULL DEFAULT now(),
    ADD COLUMN last_error      text;
CREATE INDEX zatca_pending ON einvoice.zatca_document (next_attempt_at) WHERE status = 'pending';

-- ملف XML الأصلي مضغوطًا. هو المستند القانوني: يبقى بعد حذف بيانات المدرسة حتى تنتهي مدة حفظه.
CREATE TABLE einvoice.document_file (
    tenant_id        uuid NOT NULL,
    icv              bigint NOT NULL,
    xml_gzip         bytea NOT NULL,
    PRIMARY KEY (tenant_id, icv)
);
CREATE FUNCTION einvoice.guard_file() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP = 'DELETE' AND EXISTS (SELECT 1 FROM einvoice.retained_document r
            WHERE r.tenant_id = OLD.tenant_id AND r.icv = OLD.icv AND r.retain_until <= current_date) THEN
        RETURN OLD;
    END IF;
    RAISE EXCEPTION 'e-invoice file % is kept for the retention period', OLD.icv;
END $$;
CREATE TRIGGER document_file_guard BEFORE UPDATE OR DELETE ON einvoice.document_file
    FOR EACH ROW EXECUTE FUNCTION einvoice.guard_file();

-- الرقم الضريبي في الأرشيف من بيانات البائع.
CREATE OR REPLACE FUNCTION einvoice.archive_tenant(p_tenant uuid) RETURNS integer LANGUAGE sql AS $$
    WITH ins AS (
        INSERT INTO einvoice.retained_document
            (tenant_id, icv, document_type, document_number, uuid, issued_on, seller_vat_no, total,
             invoice_hash, previous_hash, xml_ref)
        SELECT z.tenant_id, z.icv, z.document_type, COALESCE(i.number, c.number), z.uuid, z.issued_on,
               COALESCE(e.vat_number, s.vat_registration_no), COALESCE(i.total, c.total), z.invoice_hash, z.previous_hash, z.xml_ref
        FROM einvoice.zatca_document z
        LEFT JOIN fees.invoice i ON i.tenant_id = z.tenant_id AND i.id = z.invoice_id
        LEFT JOIN fees.credit_note c ON c.tenant_id = z.tenant_id AND c.id = z.credit_note_id
        LEFT JOIN fees.settings s ON s.tenant_id = z.tenant_id
        LEFT JOIN einvoice.seller e ON e.tenant_id = z.tenant_id
        WHERE z.tenant_id = p_tenant
        ON CONFLICT DO NOTHING
        RETURNING 1)
    SELECT count(*)::int FROM ins
$$;

-- ---------------------------------------------------------------------
-- 5) أمان الصفوف والصلاحيات والإحصاءات
-- ---------------------------------------------------------------------
DO $$
DECLARE t text;
BEGIN
    FOREACH t IN ARRAY ARRAY['fees.issue_run', 'fees.billed_installment', 'fees.credit_note_line',
                             'einvoice.seller', 'einvoice.signing_unit', 'einvoice.document_file'] LOOP
        EXECUTE format('ALTER TABLE %s ENABLE ROW LEVEL SECURITY', t);
        EXECUTE format('CREATE POLICY tenant_isolation ON %s USING (tenant_id = platform.current_tenant())', t);
        EXECUTE format('GRANT SELECT, INSERT, UPDATE, DELETE ON %s TO edu_app', t);
    END LOOP;
    FOREACH t IN ARRAY ARRAY['fees.invoice', 'fees.invoice_line', 'fees.billed_installment', 'einvoice.zatca_document'] LOOP
        EXECUTE format('ALTER TABLE %s SET (autovacuum_analyze_scale_factor = 0, autovacuum_analyze_threshold = 500)', t);
    END LOOP;
END $$;

-- ---------------------------------------------------------------------
-- 6) المهام التي تعمل لكل المدارس (كما في V0015 وV0019): أقل ما تحتاجه كل مهمة
-- ---------------------------------------------------------------------
-- ما حان إصداره آليًا: من السادسة صباحًا بتوقيت المدرسة، لقسط دخل مدة الإصدار ولم يفت استحقاقه. مرة في اليوم.
CREATE FUNCTION fees.due_to_issue(p_now timestamptz DEFAULT now())
RETURNS TABLE (tenant_id uuid, academic_year_id uuid, due_on date, local_day date)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    WITH school AS (
        SELECT s.tenant_id, s.invoice_lead_days, (p_now AT TIME ZONE o.timezone)::date AS today
        FROM fees.settings s JOIN ref.organization o ON o.tenant_id = s.tenant_id
        WHERE s.auto_issue AND (p_now AT TIME ZONE o.timezone)::time >= time '06:00'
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
$$;
REVOKE ALL ON FUNCTION fees.due_to_issue(timestamptz) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fees.due_to_issue(timestamptz) TO edu_app;

-- المدارس التي لها مستندات تنتظر الرفع الآن.
CREATE FUNCTION einvoice.waiting_uploads()
RETURNS TABLE (tenant_id uuid)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
    SELECT d.tenant_id FROM einvoice.zatca_document d
    WHERE d.status = 'pending' AND d.next_attempt_at <= now()
    GROUP BY d.tenant_id ORDER BY min(d.next_attempt_at)
$$;
REVOKE ALL ON FUNCTION einvoice.waiting_uploads() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION einvoice.waiting_uploads() TO edu_app;
