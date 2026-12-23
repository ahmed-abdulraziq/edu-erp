-- الفاتورة الختامية: طالب خرج بسياسة التناسب وما فُوتر له أقل من حصة أشهره. تصدر بالفرق ومعها مستندها الضريبي.
-- رقم قسطها أول قسط لم يصدر له: هي بديله، والأقساط بعده لا تصدر لأن تسجيله انتهى.
ALTER TABLE fees.invoice
    ADD COLUMN is_final boolean NOT NULL DEFAULT false,
    ADD CONSTRAINT invoice_final_not_opening CHECK (NOT (is_final AND is_opening_balance));

ALTER TABLE fees.issue_run
    DROP CONSTRAINT issue_run_kind_check,
    DROP CONSTRAINT issue_run_check,
    ADD CONSTRAINT issue_run_kind_check CHECK (kind IN ('installment', 'opening_balance', 'final')),
    ADD CONSTRAINT issue_run_due_check CHECK ((kind = 'opening_balance') = (due_on IS NULL));
