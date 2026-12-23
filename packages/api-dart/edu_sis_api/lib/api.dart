//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

library openapi.api;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:collection/collection.dart';
import 'package:http/http.dart';
import 'package:intl/intl.dart';
import 'package:meta/meta.dart';

part 'api_client.dart';
part 'api_helper.dart';
part 'api_exception.dart';
part 'auth/authentication.dart';
part 'auth/api_key_auth.dart';
part 'auth/oauth.dart';
part 'auth/http_basic_auth.dart';
part 'auth/http_bearer_auth.dart';

part 'api/academic_api.dart';
part 'api/attendance_api.dart';
part 'api/collection_api.dart';
part 'api/e_invoice_api.dart';
part 'api/fees_api.dart';
part 'api/guardian_api.dart';
part 'api/import_api.dart';
part 'api/me_api.dart';
part 'api/pay_api.dart';
part 'api/rollover_api.dart';
part 'api/students_api.dart';

part 'model/academic_structure.dart';
part 'model/account_invoice.dart';
part 'model/account_list_item.dart';
part 'model/account_student.dart';
part 'model/approve_rollover_request.dart';
part 'model/assignment_input.dart';
part 'model/assignment_item.dart';
part 'model/assignments_request.dart';
part 'model/attendance_counts.dart';
part 'model/attendance_day.dart';
part 'model/attendance_entry_day.dart';
part 'model/attendance_mark.dart';
part 'model/attendance_sheet.dart';
part 'model/attendance_teacher.dart';
part 'model/attendance_totals.dart';
part 'model/auto_placement_request.dart';
part 'model/blocked_student.dart';
part 'model/canceled_installment.dart';
part 'model/checkout_link.dart';
part 'model/child_today.dart';
part 'model/children_today.dart';
part 'model/close_till_request.dart';
part 'model/collection_summary.dart';
part 'model/connect_gateway_request.dart';
part 'model/copied_sections.dart';
part 'model/create_student_request.dart';
part 'model/create_year_request.dart';
part 'model/created_ref.dart';
part 'model/credit_line_request.dart';
part 'model/credit_note_item.dart';
part 'model/credit_note_request.dart';
part 'model/difference.dart';
part 'model/discount_type.dart';
part 'model/document_link.dart';
part 'model/e_invoice_registration.dart';
part 'model/e_invoice_status.dart';
part 'model/enrollment_info.dart';
part 'model/fee_item.dart';
part 'model/fee_options.dart';
part 'model/fee_settings.dart';
part 'model/fee_setup.dart';
part 'model/fee_setup_update.dart';
part 'model/gateway_status.dart';
part 'model/grade_brief.dart';
part 'model/grade_fees.dart';
part 'model/grade_node.dart';
part 'model/grade_ref.dart';
part 'model/grade_request.dart';
part 'model/grant_discount_request.dart';
part 'model/grantable_discount.dart';
part 'model/guardian_account.dart';
part 'model/guardian_child.dart';
part 'model/guardian_flags.dart';
part 'model/guardian_input.dart';
part 'model/guardian_link_item.dart';
part 'model/guardian_list_item.dart';
part 'model/health_record.dart';
part 'model/health_record_update.dart';
part 'model/http_validation_problem_details.dart';
part 'model/import_column.dart';
part 'model/import_issue_item.dart';
part 'model/import_mapping_entry.dart';
part 'model/import_mapping_request.dart';
part 'model/installment_collection.dart';
part 'model/installment_plan.dart';
part 'model/invoice_detail.dart';
part 'model/invoice_line.dart';
part 'model/invoice_list_item.dart';
part 'model/invoice_page.dart';
part 'model/invoice_payment.dart';
part 'model/invoice_reporting.dart';
part 'model/invoice_student.dart';
part 'model/issue_batch.dart';
part 'model/issue_overview.dart';
part 'model/issue_preview.dart';
part 'model/issue_request.dart';
part 'model/issue_result.dart';
part 'model/issue_run.dart';
part 'model/item_amount.dart';
part 'model/leaving_account.dart';
part 'model/leaving_credit.dart';
part 'model/leaving_invoice.dart';
part 'model/leaving_item.dart';
part 'model/leaving_preview.dart';
part 'model/localized_text.dart';
part 'model/method_total.dart';
part 'model/my_invoice.dart';
part 'model/my_invoice_detail.dart';
part 'model/my_invoices.dart';
part 'model/my_till.dart';
part 'model/next_installment.dart';
part 'model/open_till_request.dart';
part 'model/opening_balance_file.dart';
part 'model/opening_balance_issue.dart';
part 'model/opening_balance_row.dart';
part 'model/pay_page.dart';
part 'model/payment_allocation.dart';
part 'model/payment_item.dart';
part 'model/payment_page.dart';
part 'model/person_brief.dart';
part 'model/person_ref.dart';
part 'model/placement_item.dart';
part 'model/placement_request.dart';
part 'model/placement_result.dart';
part 'model/placements_request.dart';
part 'model/plan_choice.dart';
part 'model/plan_installment.dart';
part 'model/preview_invoice.dart';
part 'model/preview_student.dart';
part 'model/problem_details.dart';
part 'model/reconciliation_run.dart';
part 'model/reconciliation_status.dart';
part 'model/record_payment_request.dart';
part 'model/refund_request.dart';
part 'model/rollover_action_input.dart';
part 'model/rollover_actions_request.dart';
part 'model/rollover_counts.dart';
part 'model/rollover_grade.dart';
part 'model/rollover_preview.dart';
part 'model/rollover_result.dart';
part 'model/rollover_section.dart';
part 'model/rollover_student_item.dart';
part 'model/rollover_target.dart';
part 'model/rollover_year.dart';
part 'model/save_attendance_request.dart';
part 'model/section_day.dart';
part 'model/section_detail.dart';
part 'model/section_node.dart';
part 'model/section_request.dart';
part 'model/section_student.dart';
part 'model/seller_details.dart';
part 'model/sheet_student.dart';
part 'model/sibling_item.dart';
part 'model/sis_me.dart';
part 'model/stage_node.dart';
part 'model/stage_request.dart';
part 'model/status_entry.dart';
part 'model/student_attendance.dart';
part 'model/student_counts.dart';
part 'model/student_discount.dart';
part 'model/student_fee_line.dart';
part 'model/student_fees.dart';
part 'model/student_import.dart';
part 'model/student_import_item.dart';
part 'model/student_installment.dart';
part 'model/student_invoice.dart';
part 'model/student_item.dart';
part 'model/student_list_item.dart';
part 'model/student_page.dart';
part 'model/student_plan_request.dart';
part 'model/student_profile.dart';
part 'model/subject_item.dart';
part 'model/subject_request.dart';
part 'model/template_request.dart';
part 'model/term_input.dart';
part 'model/term_item.dart';
part 'model/till.dart';
part 'model/transfer_request.dart';
part 'model/update_student_request.dart';
part 'model/withdraw_request.dart';
part 'model/year_item.dart';
part 'model/year_status_request.dart';

/// An [ApiClient] instance that uses the default values obtained from
/// the OpenAPI specification file.
var defaultApiClient = ApiClient();

const _delimiters = {'csv': ',', 'ssv': ' ', 'tsv': '\t', 'pipes': '|'};
const _dateEpochMarker = 'epoch';
const _deepEquality = DeepCollectionEquality();
final _dateFormatter = DateFormat('yyyy-MM-dd');
final _regList = RegExp(r'^List<(.*)>$');
final _regSet = RegExp(r'^Set<(.*)>$');
final _regMap = RegExp(r'^Map<String,(.*)>$');

bool _isEpochMarker(String? pattern) =>
    pattern == _dateEpochMarker || pattern == '/$_dateEpochMarker/';
