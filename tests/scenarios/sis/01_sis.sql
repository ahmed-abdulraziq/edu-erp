\set ON_ERROR_STOP 1
SET client_min_messages = warning;
-- يشغّل الأمر ثم يفرض القيود المؤجلة فورًا، ويتوقع الرفض
CREATE OR REPLACE FUNCTION pg_temp.expect_fail(label text, stmt text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  BEGIN EXECUTE stmt; SET CONSTRAINTS ALL IMMEDIATE;
  EXCEPTION WHEN others THEN SET CONSTRAINTS ALL DEFERRED; RAISE NOTICE 'PASS (rejected) %: %', label, SQLERRM; RETURN; END;
  RAISE EXCEPTION 'FAIL: % was accepted', label;
END $$;
SET client_min_messages = notice;

-- مستأجران: مدرسة 1 ومدرسة 2
\set t1 '''a0000000-0000-0000-0000-000000000001'''
\set t2 '''a0000000-0000-0000-0000-000000000002'''

INSERT INTO academic.academic_year (id, tenant_id, code, starts_on, ends_on, status) VALUES
 ('b0000000-0000-0000-0000-000000000001', :t1, '2027-2028', '2027-08-22', '2028-06-15', 'open'),
 ('b0000000-0000-0000-0000-000000000002', :t1, '2028-2029', '2028-08-20', '2029-06-14', 'planned'),
 ('b0000000-0000-0000-0000-000000000003', :t2, '2027-2028', '2027-08-22', '2028-06-15', 'open');
SELECT pg_temp.expect_fail('second open academic year',
 $q$UPDATE academic.academic_year SET status='open' WHERE id='b0000000-0000-0000-0000-000000000002'$q$);
SELECT pg_temp.expect_fail('overlapping terms',
 $q$INSERT INTO academic.term (tenant_id, academic_year_id, code, starts_on, ends_on) VALUES
   ('a0000000-0000-0000-0000-000000000001','b0000000-0000-0000-0000-000000000001','T1','2027-08-22','2027-12-31'),
   ('a0000000-0000-0000-0000-000000000001','b0000000-0000-0000-0000-000000000001','T2','2027-12-15','2028-03-31')$q$);
INSERT INTO academic.term (id, tenant_id, academic_year_id, code, starts_on, ends_on) VALUES
 ('b1000000-0000-0000-0000-000000000001', :t1, 'b0000000-0000-0000-0000-000000000001', 'T1', '2027-08-22', '2027-11-30'),
 ('b1000000-0000-0000-0000-000000000002', :t1, 'b0000000-0000-0000-0000-000000000001', 'T2', '2027-12-01', '2028-03-10'),
 ('b1000000-0000-0000-0000-000000000003', :t1, 'b0000000-0000-0000-0000-000000000001', 'T3', '2028-03-11', '2028-06-15');

INSERT INTO academic.stage (id, tenant_id, code, name) VALUES
 ('c0000000-0000-0000-0000-000000000001', :t1, 'PRI', '{"ar":"ابتدائي"}');
INSERT INTO academic.grade (id, tenant_id, stage_id, code, grade_order, name) VALUES
 ('c1000000-0000-0000-0000-000000000004', :t1, 'c0000000-0000-0000-0000-000000000001', 'G4', 4, '{"ar":"الرابع"}'),
 ('c1000000-0000-0000-0000-000000000006', :t1, 'c0000000-0000-0000-0000-000000000001', 'G6', 6, '{"ar":"السادس"}');
INSERT INTO academic.section (id, tenant_id, academic_year_id, grade_id, code, capacity, gender) VALUES
 ('c2000000-0000-0000-0000-000000000041', :t1, 'b0000000-0000-0000-0000-000000000001', 'c1000000-0000-0000-0000-000000000004', '4A', 30, 'boys'),
 ('c2000000-0000-0000-0000-000000000061', :t1, 'b0000000-0000-0000-0000-000000000001', 'c1000000-0000-0000-0000-000000000006', '6A', 30, 'boys'),
 ('c2000000-0000-0000-0000-000000000099', :t1, 'b0000000-0000-0000-0000-000000000002', 'c1000000-0000-0000-0000-000000000004', '4A', 30, 'boys');
INSERT INTO academic.teaching_assignment (tenant_id, section_id, teacher_profile_id, is_homeroom) VALUES
 (:t1, 'c2000000-0000-0000-0000-000000000041', 'e0000000-0000-0000-0000-0000000000f1', true);
SELECT pg_temp.expect_fail('second homeroom teacher',
 $q$INSERT INTO academic.teaching_assignment (tenant_id, section_id, teacher_profile_id, is_homeroom) VALUES
   ('a0000000-0000-0000-0000-000000000001','c2000000-0000-0000-0000-000000000041','e0000000-0000-0000-0000-0000000000f2', true)$q$);

-- طلاب: سعودي (هوية 1...) ومقيم (إقامة 2...)
INSERT INTO student.student (id, tenant_id, profile_id, person_id, student_number, legal_name, birth_date, gender, nationality, id_type, id_number) VALUES
 ('d0000000-0000-0000-0000-000000000001', :t1, 'd1000000-0000-0000-0000-000000000001', 'd2000000-0000-0000-0000-000000000001', 'S-0001', '{"ar":"أحمد"}', '2016-03-10', 'male', 'SA', 'national_id', '1098765432'),
 ('d0000000-0000-0000-0000-000000000002', :t1, 'd1000000-0000-0000-0000-000000000002', 'd2000000-0000-0000-0000-000000000002', 'S-0002', '{"ar":"عمر"}',  '2018-05-01', 'male', 'EG', 'iqama', '2123456789'),
 ('d0000000-0000-0000-0000-000000000003', :t1, 'd1000000-0000-0000-0000-000000000003', 'd2000000-0000-0000-0000-000000000003', 'S-0003', '{"ar":"خالد"}', '2018-01-20', 'male', 'EG', 'iqama', '2123456790');
SELECT pg_temp.expect_fail('iqama not starting with 2',
 $q$INSERT INTO student.student (tenant_id, profile_id, person_id, student_number, legal_name, birth_date, gender, nationality, id_type, id_number) VALUES
   ('a0000000-0000-0000-0000-000000000001', gen_random_uuid(), gen_random_uuid(), 'S-0009', '{}', '2018-01-01', 'male', 'EG', 'iqama', '1123456789')$q$);
SELECT pg_temp.expect_fail('Saudi national id with 9 digits',
 $q$INSERT INTO student.student (tenant_id, profile_id, person_id, student_number, legal_name, birth_date, gender, nationality, id_type, id_number) VALUES
   ('a0000000-0000-0000-0000-000000000001', gen_random_uuid(), gen_random_uuid(), 'S-0010', '{}', '2018-01-01', 'male', 'SA', 'national_id', '109876543')$q$);
SELECT pg_temp.expect_fail('duplicate id number in school',
 $q$INSERT INTO student.student (tenant_id, profile_id, person_id, student_number, legal_name, birth_date, gender, nationality, id_type, id_number) VALUES
   ('a0000000-0000-0000-0000-000000000001', gen_random_uuid(), gen_random_uuid(), 'S-0011', '{}', '2018-01-01', 'male', 'SA', 'national_id', '1098765432')$q$);

-- خطة أقساط: فصلية 40/30/30
BEGIN;
INSERT INTO fees.installment_plan (id, tenant_id, academic_year_id, code, name) VALUES
 ('f0000000-0000-0000-0000-000000000001', :t1, 'b0000000-0000-0000-0000-000000000001', 'termly', '{"ar":"فصلي"}');
INSERT INTO fees.installment (tenant_id, plan_id, seq, due_on, percent) VALUES
 (:t1, 'f0000000-0000-0000-0000-000000000001', 1, '2027-08-15', 40),
 (:t1, 'f0000000-0000-0000-0000-000000000001', 2, '2027-12-01', 30),
 (:t1, 'f0000000-0000-0000-0000-000000000001', 3, '2028-03-01', 30);
COMMIT;
SELECT pg_temp.expect_fail('installments not summing to 100',
 $q$UPDATE fees.installment SET percent = 20 WHERE plan_id='f0000000-0000-0000-0000-000000000001' AND seq=3$q$);

INSERT INTO student.enrollment (id, tenant_id, student_id, academic_year_id, enrolled_on, installment_plan_id) VALUES
 ('d3000000-0000-0000-0000-000000000001', :t1, 'd0000000-0000-0000-0000-000000000001', 'b0000000-0000-0000-0000-000000000001', '2027-08-22', 'f0000000-0000-0000-0000-000000000001'),
 ('d3000000-0000-0000-0000-000000000002', :t1, 'd0000000-0000-0000-0000-000000000002', 'b0000000-0000-0000-0000-000000000001', '2027-08-22', 'f0000000-0000-0000-0000-000000000001'),
 ('d3000000-0000-0000-0000-000000000003', :t1, 'd0000000-0000-0000-0000-000000000003', 'b0000000-0000-0000-0000-000000000001', '2027-08-22', 'f0000000-0000-0000-0000-000000000001');
SELECT pg_temp.expect_fail('second enrollment same year',
 $q$INSERT INTO student.enrollment (tenant_id, student_id, academic_year_id, enrolled_on) VALUES
   ('a0000000-0000-0000-0000-000000000001','d0000000-0000-0000-0000-000000000001','b0000000-0000-0000-0000-000000000001','2027-09-01')$q$);
SELECT pg_temp.expect_fail('withdrawal without fee policy',
 $q$UPDATE student.enrollment SET ended_on='2027-10-01', end_reason='withdrawn' WHERE id='d3000000-0000-0000-0000-000000000003'$q$);

INSERT INTO student.placement (tenant_id, enrollment_id, academic_year_id, grade_id, section_id, valid_from, reason) VALUES
 (:t1, 'd3000000-0000-0000-0000-000000000001', 'b0000000-0000-0000-0000-000000000001', 'c1000000-0000-0000-0000-000000000006', 'c2000000-0000-0000-0000-000000000061', '2027-08-22', 'initial'),
 (:t1, 'd3000000-0000-0000-0000-000000000002', 'b0000000-0000-0000-0000-000000000001', 'c1000000-0000-0000-0000-000000000004', 'c2000000-0000-0000-0000-000000000041', '2027-08-22', 'initial'),
 (:t1, 'd3000000-0000-0000-0000-000000000003', 'b0000000-0000-0000-0000-000000000001', 'c1000000-0000-0000-0000-000000000004', 'c2000000-0000-0000-0000-000000000041', '2027-08-22', 'initial');
SELECT pg_temp.expect_fail('placement in section of another grade',
 $q$INSERT INTO student.placement (tenant_id, enrollment_id, academic_year_id, grade_id, section_id, valid_from, valid_to, reason) VALUES
   ('a0000000-0000-0000-0000-000000000001','d3000000-0000-0000-0000-000000000002','b0000000-0000-0000-0000-000000000001','c1000000-0000-0000-0000-000000000004','c2000000-0000-0000-0000-000000000061','2027-08-01','2027-08-22','section_change')$q$);
SELECT pg_temp.expect_fail('placement in section of another year',
 $q$INSERT INTO student.placement (tenant_id, enrollment_id, academic_year_id, grade_id, section_id, valid_from, valid_to, reason) VALUES
   ('a0000000-0000-0000-0000-000000000001','d3000000-0000-0000-0000-000000000002','b0000000-0000-0000-0000-000000000001','c1000000-0000-0000-0000-000000000004','c2000000-0000-0000-0000-000000000099','2027-08-01','2027-08-22','section_change')$q$);
SELECT pg_temp.expect_fail('overlapping placements',
 $q$INSERT INTO student.placement (tenant_id, enrollment_id, academic_year_id, grade_id, section_id, valid_from, reason) VALUES
   ('a0000000-0000-0000-0000-000000000001','d3000000-0000-0000-0000-000000000002','b0000000-0000-0000-0000-000000000001','c1000000-0000-0000-0000-000000000004','c2000000-0000-0000-0000-000000000041','2028-01-01','section_change')$q$);

-- ولي أمر واحد للطلاب الثلاثة (المقيمان أخوان؛ السعودي ابن أخ بولي أمر مختلف)
INSERT INTO student.guardian_link (tenant_id, student_id, guardian_profile_id, guardian_person_id, relationship, is_financially_responsible, is_authorized_pickup, is_primary_contact, valid_from) VALUES
 (:t1, 'd0000000-0000-0000-0000-000000000001', 'e1000000-0000-0000-0000-000000000001', 'e2000000-0000-0000-0000-000000000001', 'father', true, true, true, '2027-08-01'),
 (:t1, 'd0000000-0000-0000-0000-000000000002', 'e1000000-0000-0000-0000-000000000002', 'e2000000-0000-0000-0000-000000000002', 'father', true, true, true, '2027-08-01'),
 (:t1, 'd0000000-0000-0000-0000-000000000003', 'e1000000-0000-0000-0000-000000000002', 'e2000000-0000-0000-0000-000000000002', 'father', true, true, true, '2027-08-01'),
 (:t1, 'd0000000-0000-0000-0000-000000000003', 'e1000000-0000-0000-0000-000000000003', 'e2000000-0000-0000-0000-000000000003', 'mother', false, true, false, '2027-08-01');
SELECT pg_temp.expect_fail('second primary contact',
 $q$UPDATE student.guardian_link SET is_primary_contact = true WHERE guardian_profile_id='e1000000-0000-0000-0000-000000000003'$q$);
SELECT pg_temp.expect_fail('duplicate active guardian link',
 $q$INSERT INTO student.guardian_link (tenant_id, student_id, guardian_profile_id, guardian_person_id, relationship, is_financially_responsible, is_authorized_pickup, is_primary_contact, valid_from) VALUES
   ('a0000000-0000-0000-0000-000000000001','d0000000-0000-0000-0000-000000000002','e1000000-0000-0000-0000-000000000002','e2000000-0000-0000-0000-000000000002','father',true,true,false,'2027-09-01')$q$);

\echo '--- sibling rank (same grade: older birth date first) ---'
SELECT guardian_person_id, student_id, sibling_rank FROM student.v_sibling_rank ORDER BY 1, 3;

-- الحضور
INSERT INTO attendance.session (id, tenant_id, section_id, session_date, recorded_by_profile_id) VALUES
 ('a1000000-0000-0000-0000-000000000001', :t1, 'c2000000-0000-0000-0000-000000000041', '2027-09-05', 'e0000000-0000-0000-0000-0000000000f1');
INSERT INTO attendance.entry (tenant_id, session_id, student_id, status, minutes_late) VALUES
 (:t1, 'a1000000-0000-0000-0000-000000000001', 'd0000000-0000-0000-0000-000000000002', 'present', NULL),
 (:t1, 'a1000000-0000-0000-0000-000000000001', 'd0000000-0000-0000-0000-000000000003', 'late', 12);
SELECT pg_temp.expect_fail('second daily session for section',
 $q$INSERT INTO attendance.session (tenant_id, section_id, session_date, recorded_by_profile_id) VALUES
   ('a0000000-0000-0000-0000-000000000001','c2000000-0000-0000-0000-000000000041','2027-09-05','e0000000-0000-0000-0000-0000000000f1')$q$);
SELECT pg_temp.expect_fail('minutes_late on absent',
 $q$UPDATE attendance.entry SET status='absent' WHERE student_id='d0000000-0000-0000-0000-000000000003'$q$);

-- الرسوم
INSERT INTO fees.settings (tenant_id, currency, vat_registration_no) VALUES (:t1, 'SAR', '300000000000003');
INSERT INTO fees.fee_item (id, tenant_id, code, name, discountable, tax_category) VALUES
 ('a2000000-0000-0000-0000-000000000001', :t1, 'TUITION', '{"ar":"رسوم دراسية"}', true, 'education'),
 ('a2000000-0000-0000-0000-000000000002', :t1, 'BOOKS', '{"ar":"كتب"}', false, 'standard');
SELECT pg_temp.expect_fail('sibling discount without rank',
 $q$INSERT INTO fees.discount_type (tenant_id, code, kind, calc, value, name) VALUES
   ('a0000000-0000-0000-0000-000000000001','SIB','sibling','percent',10,'{}')$q$);
SELECT pg_temp.expect_fail('percent discount above 100',
 $q$INSERT INTO fees.discount_type (tenant_id, code, kind, calc, value, name) VALUES
   ('a0000000-0000-0000-0000-000000000001','BIG','merit','percent',120,'{}')$q$);
INSERT INTO fees.discount_type (id, tenant_id, code, kind, calc, value, min_sibling_rank, name) VALUES
 ('a3000000-0000-0000-0000-000000000001', :t1, 'SIB2', 'sibling', 'percent', 10, 2, '{"ar":"خصم الإخوة"}');

-- فاتورة القسط الأول لولي الأمر 2 (طالبان مقيمان، ضريبة 15%): مسودة متوازنة ثم إصدار
BEGIN;
INSERT INTO fees.invoice (id, tenant_id, guardian_profile_id, academic_year_id, installment_seq, due_on, currency, subtotal, discount_total, tax_total) VALUES
 ('a4000000-0000-0000-0000-000000000001', :t1, 'e1000000-0000-0000-0000-000000000002', 'b0000000-0000-0000-0000-000000000001', 1, '2027-08-15', 'SAR', 13000, 600, 1860);
INSERT INTO fees.invoice_line (tenant_id, invoice_id, student_id, fee_item_id, amount, discount, discount_type_ids, tax_code, tax_rate, tax_amount) VALUES
 (:t1, 'a4000000-0000-0000-0000-000000000001', 'd0000000-0000-0000-0000-000000000002', 'a2000000-0000-0000-0000-000000000001', 6000, 600, '{a3000000-0000-0000-0000-000000000001}', 'VAT_STANDARD', 15, 810),
 (:t1, 'a4000000-0000-0000-0000-000000000001', 'd0000000-0000-0000-0000-000000000003', 'a2000000-0000-0000-0000-000000000001', 6000, 0, NULL, 'VAT_STANDARD', 15, 900),
 (:t1, 'a4000000-0000-0000-0000-000000000001', 'd0000000-0000-0000-0000-000000000003', 'a2000000-0000-0000-0000-000000000002', 1000, 0, NULL, 'VAT_STANDARD', 15, 150);
UPDATE fees.invoice SET status='issued', issued_at='2027-07-20 09:00+03',
       number = platform.next_document_number(tenant_id, 'FEE', 2027)
 WHERE id='a4000000-0000-0000-0000-000000000001';
COMMIT;
-- فاتورة ولي الأمر 1 (سعودي، رسوم تعليم: تتحملها الدولة 0%)
BEGIN;
INSERT INTO fees.invoice (id, tenant_id, guardian_profile_id, academic_year_id, installment_seq, due_on, currency, subtotal, discount_total, tax_total) VALUES
 ('a4000000-0000-0000-0000-000000000002', :t1, 'e1000000-0000-0000-0000-000000000001', 'b0000000-0000-0000-0000-000000000001', 1, '2027-08-15', 'SAR', 7000, 0, 0);
INSERT INTO fees.invoice_line (tenant_id, invoice_id, student_id, fee_item_id, amount, tax_code, tax_rate, tax_amount) VALUES
 (:t1, 'a4000000-0000-0000-0000-000000000002', 'd0000000-0000-0000-0000-000000000001', 'a2000000-0000-0000-0000-000000000001', 7000, 'VAT_EDU_CITIZEN', 0, 0);
UPDATE fees.invoice SET status='issued', issued_at='2027-07-20 09:05+03',
       number = platform.next_document_number(tenant_id, 'FEE', 2027)
 WHERE id='a4000000-0000-0000-0000-000000000002';
COMMIT;
\echo '--- gapless numbers ---'
SELECT number, total FROM fees.invoice ORDER BY number;

SELECT pg_temp.expect_fail('update issued invoice',
 $q$UPDATE fees.invoice SET due_on='2027-09-01' WHERE id='a4000000-0000-0000-0000-000000000001'$q$);
SELECT pg_temp.expect_fail('delete issued invoice',
 $q$DELETE FROM fees.invoice WHERE id='a4000000-0000-0000-0000-000000000001'$q$);
SELECT pg_temp.expect_fail('add line to issued invoice',
 $q$INSERT INTO fees.invoice_line (tenant_id, invoice_id, student_id, fee_item_id, amount, tax_code, tax_rate, tax_amount) VALUES
   ('a0000000-0000-0000-0000-000000000001','a4000000-0000-0000-0000-000000000001','d0000000-0000-0000-0000-000000000002','a2000000-0000-0000-0000-000000000002',500,'VAT_STANDARD',15,75)$q$);
-- قسط الطالب يُفوتر مرة واحدة، ولو في فاتورة أخرى
INSERT INTO fees.billed_installment (tenant_id, enrollment_id, installment_seq, student_id, invoice_id) VALUES
 (:t1, 'd3000000-0000-0000-0000-000000000002', 1, 'd0000000-0000-0000-0000-000000000002', 'a4000000-0000-0000-0000-000000000001'),
 (:t1, 'd3000000-0000-0000-0000-000000000003', 1, 'd0000000-0000-0000-0000-000000000003', 'a4000000-0000-0000-0000-000000000001'),
 (:t1, 'd3000000-0000-0000-0000-000000000001', 1, 'd0000000-0000-0000-0000-000000000001', 'a4000000-0000-0000-0000-000000000002');
SELECT pg_temp.expect_fail('second billing of a student installment',
 $q$INSERT INTO fees.billed_installment (tenant_id, enrollment_id, installment_seq, student_id, invoice_id) VALUES
   ('a0000000-0000-0000-0000-000000000001','d3000000-0000-0000-0000-000000000002',1,'d0000000-0000-0000-0000-000000000002','a4000000-0000-0000-0000-000000000002')$q$);
SELECT pg_temp.expect_fail('invoice header totals differ from lines',
 $q$WITH h AS (INSERT INTO fees.invoice (id, tenant_id, guardian_profile_id, academic_year_id, installment_seq, due_on, currency, subtotal) VALUES
   ('a4000000-0000-0000-0000-000000000009','a0000000-0000-0000-0000-000000000001','e1000000-0000-0000-0000-000000000002','b0000000-0000-0000-0000-000000000001',2,'2027-12-01','SAR',5000) RETURNING id)
   INSERT INTO fees.invoice_line (tenant_id, invoice_id, student_id, fee_item_id, amount, tax_code, tax_rate, tax_amount)
   SELECT 'a0000000-0000-0000-0000-000000000001', id, 'd0000000-0000-0000-0000-000000000002','a2000000-0000-0000-0000-000000000001',4500,'VAT_STANDARD',0,0 FROM h$q$);
SELECT pg_temp.expect_fail('wrong line tax amount (draft)',
 $q$WITH h AS (INSERT INTO fees.invoice (tenant_id, guardian_profile_id, academic_year_id, installment_seq, due_on, currency, subtotal, tax_total) VALUES
   ('a0000000-0000-0000-0000-000000000001','e1000000-0000-0000-0000-000000000001','b0000000-0000-0000-0000-000000000001',2,'2027-12-01','SAR',1000,140) RETURNING id)
   INSERT INTO fees.invoice_line (tenant_id, invoice_id, student_id, fee_item_id, amount, tax_code, tax_rate, tax_amount)
   SELECT 'a0000000-0000-0000-0000-000000000001', id, 'd0000000-0000-0000-0000-000000000001','a2000000-0000-0000-0000-000000000002',1000,'VAT_STANDARD',15,140 FROM h$q$);
SELECT pg_temp.expect_fail('draft with a number',
 $q$INSERT INTO fees.invoice (tenant_id, number, guardian_profile_id, academic_year_id, installment_seq, due_on, currency) VALUES
   ('a0000000-0000-0000-0000-000000000001','FEE-2027-000099','e1000000-0000-0000-0000-000000000009','b0000000-0000-0000-0000-000000000001',1,'2027-08-15','SAR')$q$);

-- الخزينة والدفعات
INSERT INTO fees.cash_session (id, tenant_id, cashier_profile_id, till_number) VALUES
 ('a5000000-0000-0000-0000-000000000001', :t1, 'e0000000-0000-0000-0000-0000000000c1', 1);
SELECT pg_temp.expect_fail('second open cash session',
 $q$INSERT INTO fees.cash_session (tenant_id, cashier_profile_id, till_number) VALUES ('a0000000-0000-0000-0000-000000000001','e0000000-0000-0000-0000-0000000000c1', 1)$q$);
SELECT pg_temp.expect_fail('cash payment without session',
 $q$INSERT INTO fees.payment (tenant_id, guardian_profile_id, amount, currency, method, status) VALUES
   ('a0000000-0000-0000-0000-000000000001','e1000000-0000-0000-0000-000000000002',100,'SAR','cash','pending')$q$);
SELECT pg_temp.expect_fail('succeeded payment without receipt',
 $q$INSERT INTO fees.payment (tenant_id, guardian_profile_id, amount, currency, method, status, received_at, gateway, gateway_ref) VALUES
   ('a0000000-0000-0000-0000-000000000001','e1000000-0000-0000-0000-000000000002',100,'SAR','mada','succeeded',now(),'hyperpay','X1')$q$);

-- دفعة مدى 10000 من ولي الأمر 2: 10000 على فاتورته (14260)
BEGIN;
INSERT INTO fees.payment (id, tenant_id, receipt_number, guardian_profile_id, amount, currency, method, status, received_at, gateway, gateway_ref) VALUES
 ('a6000000-0000-0000-0000-000000000001', :t1, platform.next_document_number(:t1, 'RC', 2027), 'e1000000-0000-0000-0000-000000000002', 10000, 'SAR', 'mada', 'succeeded', '2027-08-01 10:00+03', 'hyperpay', 'HP-777');
INSERT INTO fees.allocation (id, tenant_id, payment_id, invoice_id, amount, reason) VALUES
 ('a7000000-0000-0000-0000-000000000001', :t1, 'a6000000-0000-0000-0000-000000000001', 'a4000000-0000-0000-0000-000000000001', 10000, 'auto_oldest_first');
COMMIT;
SELECT pg_temp.expect_fail('duplicate gateway notification',
 $q$INSERT INTO fees.payment (tenant_id, guardian_profile_id, amount, currency, method, status, gateway, gateway_ref) VALUES
   ('a0000000-0000-0000-0000-000000000001','e1000000-0000-0000-0000-000000000002',10000,'SAR','mada','pending','hyperpay','HP-777')$q$);
SELECT pg_temp.expect_fail('payment over-allocated',
 $q$INSERT INTO fees.allocation (tenant_id, payment_id, invoice_id, amount, reason) VALUES
   ('a0000000-0000-0000-0000-000000000001','a6000000-0000-0000-0000-000000000001','a4000000-0000-0000-0000-000000000002',1,'cashier_choice')$q$);
SELECT pg_temp.expect_fail('modify succeeded payment',
 $q$UPDATE fees.payment SET amount = 5 WHERE id='a6000000-0000-0000-0000-000000000001'$q$);
SELECT pg_temp.expect_fail('delete allocation (append-only)',
 $q$DELETE FROM fees.allocation WHERE id='a7000000-0000-0000-0000-000000000001'$q$);

-- دفعة نقدية 6000: 4260 تسدّد الباقي، و1740 تبقى رصيدًا دائنًا. توزيع 4261 مرفوض.
BEGIN;
INSERT INTO fees.payment (id, tenant_id, receipt_number, guardian_profile_id, amount, currency, method, status, received_at, cash_session_id, recorded_by) VALUES
 ('a6000000-0000-0000-0000-000000000002', :t1, platform.next_document_number(:t1, 'RC', 2027), 'e1000000-0000-0000-0000-000000000002', 6000, 'SAR', 'cash', 'succeeded', '2027-08-02 11:00+03', 'a5000000-0000-0000-0000-000000000001', 'e0000000-0000-0000-0000-0000000000c1');
COMMIT;
SELECT pg_temp.expect_fail('invoice over-allocated',
 $q$INSERT INTO fees.allocation (tenant_id, payment_id, invoice_id, amount, reason) VALUES
   ('a0000000-0000-0000-0000-000000000001','a6000000-0000-0000-0000-000000000002','a4000000-0000-0000-0000-000000000001',4261,'cashier_choice')$q$);
BEGIN;
INSERT INTO fees.allocation (tenant_id, payment_id, invoice_id, amount, reason) VALUES
 (:t1, 'a6000000-0000-0000-0000-000000000002', 'a4000000-0000-0000-0000-000000000001', 4260, 'cashier_choice');
COMMIT;

-- من الرصيد الدائن 1740: رد 1000 يُقبل، ورد 741 بعده مرفوض
INSERT INTO fees.credit_refund (tenant_id, request_id, guardian_profile_id, payment_id, amount, refunded_on, note, recorded_by) VALUES
 (:t1, gen_random_uuid(), 'e1000000-0000-0000-0000-000000000002', 'a6000000-0000-0000-0000-000000000002', 1000, '2027-08-05', 'سند صرف 12', 'e0000000-0000-0000-0000-0000000000c1');
SELECT pg_temp.expect_fail('refund beyond the credit',
 $q$INSERT INTO fees.credit_refund (tenant_id, request_id, guardian_profile_id, payment_id, amount, refunded_on, note, recorded_by) VALUES
   ('a0000000-0000-0000-0000-000000000001', gen_random_uuid(), 'e1000000-0000-0000-0000-000000000002', 'a6000000-0000-0000-0000-000000000002', 741, '2027-08-05', 'سند صرف 13', 'e0000000-0000-0000-0000-0000000000c1')$q$);

-- الإقفال: عهدة 0 + نقد 6000. نقص 50 بلا تفسير مرفوض، وبعد الإقفال لا دفعة ولا تعديل
SELECT pg_temp.expect_fail('close with an unexplained difference',
 $q$UPDATE fees.cash_session SET closed_at = now(), counted_amount = 5950, expected_amount = 6000 WHERE id = 'a5000000-0000-0000-0000-000000000001'$q$);
UPDATE fees.cash_session SET closed_at = now(), counted_amount = 6000, expected_amount = 6000 WHERE id = 'a5000000-0000-0000-0000-000000000001';
SELECT pg_temp.expect_fail('payment into a closed till',
 $q$INSERT INTO fees.payment (tenant_id, receipt_number, guardian_profile_id, amount, currency, method, status, received_at, cash_session_id) VALUES
   ('a0000000-0000-0000-0000-000000000001', 'RC-2027-000099', 'e1000000-0000-0000-0000-000000000002', 10, 'SAR', 'cash', 'succeeded', now(), 'a5000000-0000-0000-0000-000000000001')$q$);
SELECT pg_temp.expect_fail('reopen a closed till',
 $q$UPDATE fees.cash_session SET closed_at = NULL, counted_amount = NULL, expected_amount = NULL WHERE id = 'a5000000-0000-0000-0000-000000000001'$q$);

-- الرصيد المحفوظ = المحسوب من المستندات
SELECT 'stored balances match documents' AS check, count(*) = 0 AS ok
FROM fees.v_guardian_source s FULL JOIN fees.guardian_balance b USING (tenant_id, guardian_profile_id)
WHERE (s.billed, s.credited, s.received, s.refunded, s.allocated) IS DISTINCT FROM (b.billed, b.credited, b.received, b.refunded, b.allocated);

-- إشعار دائن على فاتورة ولي الأمر 1 (7000، غير مدفوعة)
BEGIN;
INSERT INTO fees.credit_note (id, tenant_id, number, invoice_id, subtotal, reason_code, issued_by) VALUES
 ('a8000000-0000-0000-0000-000000000001', :t1, platform.next_document_number(:t1, 'CN', 2027), 'a4000000-0000-0000-0000-000000000002', 2000, 'withdrawal_prorate', 'e0000000-0000-0000-0000-0000000000c1');
INSERT INTO fees.credit_note_line (tenant_id, credit_note_id, invoice_line_id, amount, tax_amount)
SELECT :t1, 'a8000000-0000-0000-0000-000000000001', id, 2000, 0 FROM fees.invoice_line WHERE invoice_id = 'a4000000-0000-0000-0000-000000000002';
COMMIT;
SELECT pg_temp.expect_fail('credit note without lines',
 $q$INSERT INTO fees.credit_note (tenant_id, number, invoice_id, subtotal, reason_code, issued_by) VALUES
   ('a0000000-0000-0000-0000-000000000001','CN-2027-000097','a4000000-0000-0000-0000-000000000002',100,'correction','e0000000-0000-0000-0000-0000000000c1')$q$);
SELECT pg_temp.expect_fail('credit note tax above the line tax',
 $q$WITH h AS (INSERT INTO fees.credit_note (tenant_id, number, invoice_id, subtotal, tax_total, reason_code, issued_by) VALUES
   ('a0000000-0000-0000-0000-000000000001','CN-2027-000096','a4000000-0000-0000-0000-000000000002',100,15,'correction','e0000000-0000-0000-0000-0000000000c1') RETURNING id)
   INSERT INTO fees.credit_note_line (tenant_id, credit_note_id, invoice_line_id, amount, tax_amount)
   SELECT 'a0000000-0000-0000-0000-000000000001', h.id, l.id, 100, 15 FROM h, fees.invoice_line l WHERE l.invoice_id = 'a4000000-0000-0000-0000-000000000002'$q$);
SELECT pg_temp.expect_fail('credit notes exceed invoice',
 $q$INSERT INTO fees.credit_note (tenant_id, number, invoice_id, subtotal, reason_code, issued_by) VALUES
   ('a0000000-0000-0000-0000-000000000001','CN-2027-000099','a4000000-0000-0000-0000-000000000002',5001,'correction','e0000000-0000-0000-0000-0000000000c1')$q$);
SELECT pg_temp.expect_fail('credit note on paid invoice beyond outstanding',
 $q$INSERT INTO fees.credit_note (tenant_id, number, invoice_id, subtotal, reason_code, issued_by) VALUES
   ('a0000000-0000-0000-0000-000000000001','CN-2027-000098','a4000000-0000-0000-0000-000000000001',1,'correction','e0000000-0000-0000-0000-0000000000c1')$q$);

\echo '--- balances ---'
SELECT invoice_id, total, credited, paid, outstanding FROM fees.v_invoice_balance ORDER BY invoice_id;
SELECT guardian_profile_id, unallocated FROM fees.v_guardian_credit;

-- فاتورة: سلسلة التجزئة
INSERT INTO einvoice.zatca_document (tenant_id, icv, document_type, invoice_id, uuid, issued_on, xml_ref, invoice_hash, previous_hash, profile, qr_payload) VALUES
 (:t1, 1, 'invoice', 'a4000000-0000-0000-0000-000000000001', gen_random_uuid(), '2027-07-20', 'ksa://einv/x.xml', 'H1', 'NWZlY2ViNjZmZmM4NmYzOGQ5NTI3ODZjNmQ2OTZjNzljMmRiYzIzOWRkNGU5MWI0NjcyOWQ3M2EyN2ZiNTdlOQ==', 'simplified', 'qr1'),
 (:t1, 2, 'invoice', 'a4000000-0000-0000-0000-000000000002', gen_random_uuid(), '2027-07-20', 'ksa://einv/x.xml', 'H2', 'H1', 'simplified', 'qr2');
SELECT pg_temp.expect_fail('broken hash chain',
 $q$INSERT INTO einvoice.zatca_document (tenant_id, icv, document_type, credit_note_id, uuid, issued_on, xml_ref, invoice_hash, previous_hash, profile, qr_payload) VALUES
   ('a0000000-0000-0000-0000-000000000001',3,'credit_note','a8000000-0000-0000-0000-000000000001',gen_random_uuid(),'2027-07-20','ksa://einv/x.xml','H3','H1','simplified','qr3')$q$);
SELECT pg_temp.expect_fail('gap in ICV counter',
 $q$INSERT INTO einvoice.zatca_document (tenant_id, icv, document_type, credit_note_id, uuid, issued_on, xml_ref, invoice_hash, previous_hash, profile, qr_payload) VALUES
   ('a0000000-0000-0000-0000-000000000001',4,'credit_note','a8000000-0000-0000-0000-000000000001',gen_random_uuid(),'2027-07-20','ksa://einv/x.xml','H4','H3','simplified','qr4')$q$);
SELECT pg_temp.expect_fail('second document for same invoice',
 $q$INSERT INTO einvoice.zatca_document (tenant_id, icv, document_type, invoice_id, uuid, issued_on, xml_ref, invoice_hash, previous_hash, profile, qr_payload) VALUES
   ('a0000000-0000-0000-0000-000000000001',3,'invoice','a4000000-0000-0000-0000-000000000001',gen_random_uuid(),'2027-07-20','ksa://einv/x.xml','H3','H2','simplified','qr3')$q$);
INSERT INTO einvoice.zatca_document (tenant_id, icv, document_type, credit_note_id, uuid, issued_on, xml_ref, invoice_hash, previous_hash, profile, qr_payload) VALUES
 (:t1, 3, 'credit_note', 'a8000000-0000-0000-0000-000000000001', gen_random_uuid(), '2027-07-20', 'ksa://einv/x.xml', 'H3', 'H2', 'simplified', 'qr3');

-- ملف XML يبقى مدة الحفظ، حتى في الحذف النهائي
INSERT INTO einvoice.document_file (tenant_id, icv, xml_gzip) VALUES (:t1, 1, '\x1f8b'), (:t1, 2, '\x1f8b'), (:t1, 3, '\x1f8b');

-- أرشيف فاتورة يبقى بعد حذف بيانات المدرسة
CREATE OR REPLACE FUNCTION pg_temp.expect_fail_purging(label text, tenant uuid, stmt text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  BEGIN PERFORM set_config('app.purge_tenant', tenant::text, true); EXECUTE stmt; SET CONSTRAINTS ALL IMMEDIATE;
  EXCEPTION WHEN others THEN SET CONSTRAINTS ALL DEFERRED; RAISE NOTICE 'PASS (rejected) %: %', label, SQLERRM; RETURN; END;
  RAISE EXCEPTION 'FAIL: % was accepted', label;
END $$;
SELECT pg_temp.expect_fail('delete ZATCA document outside purge',
 $q$DELETE FROM einvoice.zatca_document WHERE icv = 1$q$);
SELECT pg_temp.expect_fail_purging('purge ZATCA document before archiving', 'a0000000-0000-0000-0000-000000000001',
 $q$DELETE FROM einvoice.zatca_document WHERE tenant_id = 'a0000000-0000-0000-0000-000000000001'$q$);
SELECT pg_temp.expect_fail_purging('purge of another tenant does not unlock this one', 'a0000000-0000-0000-0000-000000000002',
 $q$DELETE FROM fees.invoice WHERE id = 'a4000000-0000-0000-0000-000000000001'$q$);
SELECT pg_temp.expect_fail_purging('delete e-invoice file before archiving', 'a0000000-0000-0000-0000-000000000001',
 $q$DELETE FROM einvoice.document_file WHERE icv = 1$q$);
\echo '--- ZATCA archive survives tenant purge ---'
SELECT einvoice.archive_tenant(:t1) AS archived;
SELECT einvoice.archive_tenant(:t1) AS archived_again;
SELECT pg_temp.expect_fail('delete retained document before its date',
 $q$DELETE FROM einvoice.retained_document WHERE icv = 1$q$);
SELECT pg_temp.expect_fail('modify retained document',
 $q$UPDATE einvoice.retained_document SET total = 0 WHERE icv = 1$q$);
BEGIN;
SELECT set_config('app.purge_tenant', 'a0000000-0000-0000-0000-000000000001', true) AS purge;
DELETE FROM einvoice.zatca_document WHERE tenant_id = :t1;
DELETE FROM fees.allocation WHERE tenant_id = :t1;
DELETE FROM fees.billed_installment WHERE tenant_id = :t1;
DELETE FROM fees.credit_note_line WHERE tenant_id = :t1;
DELETE FROM fees.credit_note WHERE tenant_id = :t1;
DELETE FROM fees.invoice_line WHERE tenant_id = :t1;
DELETE FROM fees.invoice WHERE tenant_id = :t1;
DELETE FROM fees.credit_refund WHERE tenant_id = :t1;
DELETE FROM fees.payment WHERE tenant_id = :t1;
DELETE FROM fees.guardian_balance WHERE tenant_id = :t1;
DELETE FROM fees.cash_session WHERE tenant_id = :t1;
SET CONSTRAINTS ALL IMMEDIATE;
SELECT (SELECT count(*) FROM fees.invoice WHERE tenant_id = :t1) AS invoices_left,
       (SELECT count(*) FROM fees.payment WHERE tenant_id = :t1) AS payments_left,
       (SELECT count(*) FROM einvoice.retained_document WHERE tenant_id = :t1) AS retained;
SELECT document_number, total, retain_until FROM einvoice.retained_document ORDER BY icv;
ROLLBACK;

-- الانسحاب: سياسة الرسوم مطلوبة ثم تُقبل
UPDATE student.enrollment SET ended_on='2027-10-01', end_reason='withdrawn', withdrawal_fee_policy='prorate_credit'
 WHERE id='d3000000-0000-0000-0000-000000000001';

-- فهرس العائلة
SELECT pg_temp.expect_fail('family birth_month not first of month',
 $q$INSERT INTO family.member (tenant_id, school_tenant_id, student_id, guardian_person_id, grade_order, birth_month, active) VALUES
   ('a0000000-0000-0000-0000-0000000000ff','a0000000-0000-0000-0000-000000000001',gen_random_uuid(),gen_random_uuid(),4,'2018-05-14',true)$q$);

-- أخوان في مدرستين بالمجموعة نفسها، وثالث في مدرسة ثانية
INSERT INTO family.member (tenant_id, school_tenant_id, student_id, guardian_person_id, grade_order, birth_month, active) VALUES
 ('a0000000-0000-0000-0000-0000000000ff', :t1, 'd0000000-0000-0000-0000-000000000002', 'e2000000-0000-0000-0000-000000000002', 4, '2018-05-01', true),
 ('a0000000-0000-0000-0000-0000000000ff', :t1, 'd0000000-0000-0000-0000-000000000003', 'e2000000-0000-0000-0000-000000000002', 4, '2018-01-01', true),
 ('a0000000-0000-0000-0000-0000000000ff', :t2, 'd9000000-0000-0000-0000-000000000001', 'e2000000-0000-0000-0000-000000000002', 9, '2013-02-01', true);
\echo '--- family index rank across schools ---'
SELECT school_tenant_id, student_id, sibling_rank FROM family.v_sibling_rank ORDER BY sibling_rank;

-- عزل المستأجرين
INSERT INTO student.student (tenant_id, profile_id, person_id, student_number, legal_name, birth_date, gender, nationality, id_type, id_number) VALUES
 (:t2, gen_random_uuid(), gen_random_uuid(), 'S-0001', '{"ar":"سعد"}', '2017-02-02', 'male', 'SA', 'national_id', '1098765432');
-- دور التطبيق edu_app من الترحيل V0013
SET ROLE edu_app;
\echo '--- RLS: school 1 / school 2 / no tenant ---'
SET app.tenant_id = 'a0000000-0000-0000-0000-000000000001';
SELECT 'school1' AS t, (SELECT count(*) FROM student.student) AS students, (SELECT count(*) FROM fees.invoice) AS invoices;
SET app.tenant_id = 'a0000000-0000-0000-0000-000000000002';
SELECT 'school2' AS t, (SELECT count(*) FROM student.student) AS students, (SELECT count(*) FROM fees.invoice) AS invoices;
RESET app.tenant_id;
SELECT 'none' AS t, (SELECT count(*) FROM student.student) AS students, (SELECT count(*) FROM fees.invoice) AS invoices;
RESET ROLE;
