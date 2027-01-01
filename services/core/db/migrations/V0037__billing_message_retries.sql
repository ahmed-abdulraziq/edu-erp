-- رسالة تعثرت لانقطاع عابر تعود، ولا تسقط من أول مرة. والتي أُخذت للإرسال ثم توقفت الخدمة قبل نتيجتها تعود بعد مهلتها.
ALTER TABLE commerce.collection_step
    ADD COLUMN attempts smallint NOT NULL DEFAULT 0,
    ADD COLUMN try_after timestamptz;
COMMENT ON COLUMN commerce.collection_step.try_after IS 'لا تُؤخذ للإرسال قبله: موعد المحاولة التالية، أو نهاية مهلة من أخذها';

DROP INDEX commerce.collection_step_unsent;
CREATE INDEX collection_step_unsent ON commerce.collection_step (id) WHERE outcome IN ('queued', 'sending');
