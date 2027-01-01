\set ON_ERROR_STOP 1
SET client_min_messages = warning;
CREATE OR REPLACE FUNCTION pg_temp.expect_fail(label text, stmt text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  BEGIN EXECUTE stmt;
  EXCEPTION WHEN others THEN RAISE NOTICE 'PASS (rejected) %: %', label, SQLERRM; RETURN; END;
  RAISE EXCEPTION 'FAIL: % was accepted', label;
END $$;
SET client_min_messages = notice;
INSERT INTO commerce.plan_price (plan_id, currency) VALUES ('00000000-0000-0000-0000-0000000007d1','EGP');
INSERT INTO commerce.plan_price_tier VALUES
 ('00000000-0000-0000-0000-0000000007d1','EGP',0,500,40,0),
 ('00000000-0000-0000-0000-0000000007d1','EGP',500,NULL,30,0);
SELECT pg_temp.expect_fail('overlapping price tiers',
 $q$INSERT INTO commerce.plan_price_tier VALUES ('00000000-0000-0000-0000-0000000007d1','EGP',400,600,35,0)$q$);
SELECT pg_temp.expect_fail('discount with both percent and amount',
 $q$INSERT INTO commerce.subscription_discount (subscription_id, percent_off, amount_off, valid_from, reason) VALUES ('00000000-0000-0000-0000-0000000008e2',10,100,'2026-09-01','x')$q$);
INSERT INTO commerce.document_series (code, fiscal_year) VALUES ('INV', 2026);
SELECT pg_temp.expect_fail('draft invoice with a number',
 $q$INSERT INTO commerce.saas_invoice (customer_account_id, number, period_start, period_end, currency, subtotal_amount) VALUES ('00000000-0000-0000-0000-0000000006c1','INV-2026-1','2026-12-01','2027-01-01','EGP',1000)$q$);
SELECT pg_temp.expect_fail('issued invoice without number',
 $q$INSERT INTO commerce.saas_invoice (customer_account_id, period_start, period_end, currency, subtotal_amount, status, issued_at, due_on) VALUES ('00000000-0000-0000-0000-0000000006c1','2026-12-01','2027-01-01','EGP',1000,'issued',now(),'2026-12-31')$q$);
-- مدرسة ثانية في المجموعة: فاتورتها على حساب المجموعة
INSERT INTO commerce.subscription_coverage (subscription_id, tenant_id, product, source, valid_from) VALUES
 ('00000000-0000-0000-0000-0000000008e1','00000000-0000-0000-0000-0000000001b2','sis','group','2026-09-01');
-- مسودة بسطورها، ثم إصدار برقم متتالٍ يُحجز معها
INSERT INTO commerce.saas_invoice (id, customer_account_id, period_start, period_end, currency, subtotal_amount, tax_amount)
VALUES ('00000000-0000-0000-0000-000000000901','00000000-0000-0000-0000-0000000006c1','2026-12-01','2027-01-01','EGP',20000,2800);
INSERT INTO commerce.saas_invoice_line (invoice_id, subscription_id, tenant_id, kind, description, service_start, service_end, quantity, unit_price, amount, tax_code, tax_rate, tax_amount)
 VALUES ('00000000-0000-0000-0000-000000000901','00000000-0000-0000-0000-0000000008e1','00000000-0000-0000-0000-0000000001b2','recurring','SIS Dec',' 2026-12-01','2027-01-01',500,40,20000,'VAT_STANDARD',14,2800);
SELECT pg_temp.expect_fail('same school billed twice for same period',
 $q$INSERT INTO commerce.saas_invoice_line (invoice_id, subscription_id, tenant_id, kind, description, service_start, service_end, quantity, unit_price, amount, tax_code, tax_rate, tax_amount)
 VALUES ('00000000-0000-0000-0000-000000000901','00000000-0000-0000-0000-0000000008e1','00000000-0000-0000-0000-0000000001b2','recurring','dup','2026-12-01','2027-01-01',500,40,20000,'VAT_STANDARD',14,2800)$q$);
WITH n AS (UPDATE commerce.document_series SET next_number = next_number + 1 WHERE code='INV' AND fiscal_year=2026 RETURNING next_number - 1 AS num)
UPDATE commerce.saas_invoice SET number = 'INV-2026-'||lpad(num::text,6,'0'), status = 'issued', issued_at = now(), due_on = '2026-12-31', e_invoice_status = 'pending' FROM n
WHERE id = '00000000-0000-0000-0000-000000000901';
SELECT 'invoice', number, total_amount FROM commerce.saas_invoice;
SELECT pg_temp.expect_fail('changing the amount of an issued invoice',
 $q$UPDATE commerce.saas_invoice SET subtotal_amount = 1 WHERE id = '00000000-0000-0000-0000-000000000901'$q$);
SELECT pg_temp.expect_fail('adding a line to an issued invoice',
 $q$INSERT INTO commerce.saas_invoice_line (invoice_id, subscription_id, tenant_id, kind, description, service_start, service_end, quantity, unit_price, amount, tax_code, tax_rate, tax_amount)
 VALUES ('00000000-0000-0000-0000-000000000901','00000000-0000-0000-0000-0000000008e1','00000000-0000-0000-0000-0000000001b2','one_time','late','2026-12-01','2026-12-02',1,1,1,'VAT_STANDARD',15,0)$q$);
SELECT pg_temp.expect_fail('deleting an issued invoice',
 $q$DELETE FROM commerce.saas_invoice WHERE id = '00000000-0000-0000-0000-000000000901'$q$);
UPDATE commerce.saas_invoice SET e_invoice_status = 'cleared' WHERE id = '00000000-0000-0000-0000-000000000901';
INSERT INTO commerce.payment_method (customer_account_id, gateway, kind, is_default) VALUES ('00000000-0000-0000-0000-0000000006c1','paymob','card',true);
SELECT pg_temp.expect_fail('two default payment methods',
 $q$INSERT INTO commerce.payment_method (customer_account_id, gateway, kind, is_default) VALUES ('00000000-0000-0000-0000-0000000006c1','fawry','wallet',true)$q$);
INSERT INTO commerce.saas_payment (invoice_id, amount, status, received_at, provider, provider_ref) VALUES ('00000000-0000-0000-0000-000000000901',22800,'succeeded',now(),'paymob','tx-1');
SELECT pg_temp.expect_fail('duplicate gateway callback',
 $q$INSERT INTO commerce.saas_payment (invoice_id, amount, status, received_at, provider, provider_ref) VALUES ('00000000-0000-0000-0000-000000000901',22800,'succeeded',now(),'paymob','tx-1')$q$);
