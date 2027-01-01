-- sis-data-model.sql baseline, part 7: einvoice
-- ---------------------------------------------------------------------
-- 5) فاتورة (ZATCA)  (einvoice) — المرحلة الثانية من الفوترة الإلكترونية
-- كل مستند (فاتورة أو إشعار دائن) له عدّاد متتالٍ (ICV) لكل مستأجر، وتجزئة،
-- ويشير لتجزئة المستند السابق. السلسلة مفروضة بمفتاح أجنبي على السابق مباشرة.
-- ---------------------------------------------------------------------

CREATE TABLE einvoice.zatca_document (
    tenant_id        uuid NOT NULL,
    icv              bigint NOT NULL CHECK (icv >= 1),          -- Invoice Counter Value
    prev_icv         bigint GENERATED ALWAYS AS (CASE WHEN icv > 1 THEN icv - 1 END) STORED,
    document_type    text NOT NULL CHECK (document_type IN ('invoice', 'credit_note')),
    invoice_id       uuid,
    credit_note_id   uuid,
    uuid             uuid NOT NULL UNIQUE,
    issued_on        date NOT NULL,           -- بتوقيت الرياض؛ يحدد مدة الحفظ
    xml_ref          text NOT NULL,           -- مسار ملف XML الأصلي (UBL 2.1) في تخزين داخل المملكة
    invoice_hash     text NOT NULL,           -- SHA-256 بصيغة base64
    previous_hash    text NOT NULL,           -- للمستند الأول: القيمة الابتدائية التي تحددها الهيئة
    profile          text NOT NULL CHECK (profile IN ('simplified', 'standard')),  -- مبسطة: إبلاغ؛ ضريبية: اعتماد مسبق
    qr_payload       text NOT NULL,
    status           text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'reported', 'cleared', 'rejected')),
    submitted_at     timestamptz,
    response         jsonb,
    PRIMARY KEY (tenant_id, icv),
    UNIQUE (tenant_id, icv, invoice_hash),
    FOREIGN KEY (tenant_id, invoice_id) REFERENCES fees.invoice(tenant_id, id),
    FOREIGN KEY (tenant_id, credit_note_id) REFERENCES fees.credit_note(tenant_id, id),
    -- السلسلة: previous_hash يساوي تجزئة المستند ICV-1 في المستأجر نفسه
    FOREIGN KEY (tenant_id, prev_icv, previous_hash) REFERENCES einvoice.zatca_document(tenant_id, icv, invoice_hash),
    CHECK ((document_type = 'invoice') = (invoice_id IS NOT NULL)),
    CHECK ((document_type = 'credit_note') = (credit_note_id IS NOT NULL)),
    CHECK (status = 'pending' OR submitted_at IS NOT NULL)
);
CREATE UNIQUE INDEX zatca_one_per_invoice ON einvoice.zatca_document (tenant_id, invoice_id) WHERE invoice_id IS NOT NULL;
CREATE UNIQUE INDEX zatca_one_per_credit_note ON einvoice.zatca_document (tenant_id, credit_note_id) WHERE credit_note_id IS NOT NULL;

-- أرشيف فاتورة المحفوظ بعد إنهاء الاشتراك (أهداف الجودة، القسم 6؛ قرار معتمد).
-- حذف بيانات المدرسة عند نهاية الاحتفاظ يستثني هذا الجدول وملفاته فقط.
-- بلا مفاتيح أجنبية عمدًا: يبقى بعد حذف الفواتير والطلاب. لا أسماء ولا بيانات صحية ولا درجات.
-- مدة الحفظ: 6 سنوات من نهاية الفترة الضريبية؛ نهاية السنة الميلادية حد أعلى لأي فترة.
CREATE TABLE einvoice.retained_document (
    tenant_id        uuid NOT NULL,
    icv              bigint NOT NULL,
    document_type    text NOT NULL,
    document_number  text NOT NULL,           -- رقم الفاتورة أو الإشعار الدائن
    uuid             uuid NOT NULL,
    issued_on        date NOT NULL,
    seller_vat_no    text,
    total            numeric(14,2) NOT NULL,
    invoice_hash     text NOT NULL,
    previous_hash    text NOT NULL,
    xml_ref          text NOT NULL,
    retain_until     date GENERATED ALWAYS AS (make_date(extract(year FROM issued_on)::int + 7, 1, 1)) STORED,
    archived_at      timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (tenant_id, icv)
);

-- مستند فاتورة لا يُحذف إلا في وضع الحذف النهائي، وبعد نسخه إلى الأرشيف.
CREATE FUNCTION einvoice.guard_document_delete() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF NOT platform.purging(OLD.tenant_id) THEN
        RAISE EXCEPTION 'ZATCA document % cannot be deleted', OLD.icv;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM einvoice.retained_document r
                   WHERE r.tenant_id = OLD.tenant_id AND r.icv = OLD.icv AND r.invoice_hash = OLD.invoice_hash) THEN
        RAISE EXCEPTION 'ZATCA document % is not archived; run einvoice.archive_tenant first', OLD.icv;
    END IF;
    RETURN OLD;
END $$;
CREATE TRIGGER zatca_document_delete_guard BEFORE DELETE ON einvoice.zatca_document
    FOR EACH ROW EXECUTE FUNCTION einvoice.guard_document_delete();

-- الأرشيف إلحاق فقط، ولا يُحذف منه إلا ما انتهت مدة حفظه.
CREATE FUNCTION einvoice.guard_retained() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP = 'DELETE' AND OLD.retain_until <= current_date THEN RETURN OLD; END IF;
    RAISE EXCEPTION 'retained ZATCA document % is kept until %', OLD.document_number, OLD.retain_until;
END $$;
CREATE TRIGGER retained_document_guard BEFORE UPDATE OR DELETE ON einvoice.retained_document
    FOR EACH ROW EXECUTE FUNCTION einvoice.guard_retained();

-- تُستدعى في بداية مهمة الحذف لمستأجر: تنسخ كل مستنداته إلى الأرشيف، ثم يُحذف الباقي.
CREATE FUNCTION einvoice.archive_tenant(p_tenant uuid) RETURNS integer LANGUAGE sql AS $$
    WITH ins AS (
        INSERT INTO einvoice.retained_document
            (tenant_id, icv, document_type, document_number, uuid, issued_on, seller_vat_no, total,
             invoice_hash, previous_hash, xml_ref)
        SELECT z.tenant_id, z.icv, z.document_type, COALESCE(i.number, c.number), z.uuid, z.issued_on,
               s.vat_registration_no, COALESCE(i.total, c.total), z.invoice_hash, z.previous_hash, z.xml_ref
        FROM einvoice.zatca_document z
        LEFT JOIN fees.invoice i ON i.tenant_id = z.tenant_id AND i.id = z.invoice_id
        LEFT JOIN fees.credit_note c ON c.tenant_id = z.tenant_id AND c.id = z.credit_note_id
        LEFT JOIN fees.settings s ON s.tenant_id = z.tenant_id
        WHERE z.tenant_id = p_tenant
        ON CONFLICT DO NOTHING
        RETURNING 1)
    SELECT count(*)::int FROM ins
$$;
