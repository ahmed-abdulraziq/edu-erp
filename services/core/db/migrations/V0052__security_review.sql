-- من المراجعة الأمنية الداخلية (docs/security-review-ar.md).

-- مفاتيح Data Protection تحمي أسرار تطبيق المصادقة المحفوظة في القاعدة نفسها، فلا تُحفظ جانبها نصًا:
-- تُشفَّر بمفتاح الحقول الذي يأتي من خزنة الأسرار. والصف القديم يُشفَّر عند أول قراءة، ويُفرَّغ نصه.
ALTER TABLE identity.data_protection_key
    ADD COLUMN xml_enc     bytea,
    ADD COLUMN key_version smallint,
    ALTER COLUMN xml DROP NOT NULL,
    ADD CONSTRAINT data_protection_key_one_form CHECK ((xml IS NULL) = (xml_enc IS NOT NULL) AND (xml_enc IS NULL) = (key_version IS NULL));
GRANT UPDATE (xml, xml_enc, key_version) ON identity.data_protection_key TO edu_app;
