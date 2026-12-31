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

part 'api/audit_api.dart';
part 'api/auth_api.dart';
part 'api/billing_api.dart';
part 'api/groups_api.dart';
part 'api/notifications_api.dart';
part 'api/ops_api.dart';
part 'api/plans_api.dart';
part 'api/roles_api.dart';
part 'api/schools_api.dart';
part 'api/signup_api.dart';
part 'api/staff_api.dart';
part 'api/subscription_api.dart';

part 'model/accept_invitation_request.dart';
part 'model/audit_actor.dart';
part 'model/audit_item.dart';
part 'model/audit_page.dart';
part 'model/audit_resource.dart';
part 'model/bill_item.dart';
part 'model/bill_line_item.dart';
part 'model/campus.dart';
part 'model/campus_created.dart';
part 'model/campus_request.dart';
part 'model/complete_signup_request.dart';
part 'model/confirm_school.dart';
part 'model/contract_request.dart';
part 'model/contract_view.dart';
part 'model/create_group_request.dart';
part 'model/create_school_request.dart';
part 'model/credit_note_item.dart';
part 'model/credit_request.dart';
part 'model/deletion_record.dart';
part 'model/deletion_step.dart';
part 'model/deletion_view.dart';
part 'model/device_request.dart';
part 'model/device_token.dart';
part 'model/end_link_request.dart';
part 'model/ended_sessions.dart';
part 'model/forgot_password_request.dart';
part 'model/group_access.dart';
part 'model/group_admin.dart';
part 'model/group_contract_page.dart';
part 'model/group_contract_request.dart';
part 'model/group_item.dart';
part 'model/group_member.dart';
part 'model/group_quote.dart';
part 'model/group_school_item.dart';
part 'model/group_school_terms.dart';
part 'model/hold_request.dart';
part 'model/http_validation_problem_details.dart';
part 'model/inbox.dart';
part 'model/inbox_item.dart';
part 'model/invite_operator_request.dart';
part 'model/invite_response.dart';
part 'model/invite_staff_request.dart';
part 'model/join_offer.dart';
part 'model/link_school_request.dart';
part 'model/locale_request.dart';
part 'model/localized_text.dart';
part 'model/me_campus.dart';
part 'model/me_profile.dart';
part 'model/me_response.dart';
part 'model/mfa_token_request.dart';
part 'model/my_group.dart';
part 'model/my_group_school.dart';
part 'model/next_year.dart';
part 'model/notification_preference.dart';
part 'model/notification_preferences.dart';
part 'model/operator_item.dart';
part 'model/ops_subscription.dart';
part 'model/order_page.dart';
part 'model/order_view.dart';
part 'model/otp_request.dart';
part 'model/party_details.dart';
part 'model/password_login_request.dart';
part 'model/password_login_response.dart';
part 'model/pay_by_card_request.dart';
part 'model/pay_page.dart';
part 'model/payer.dart';
part 'model/payment_item.dart';
part 'model/permission_item.dart';
part 'model/place_order_request.dart';
part 'model/plan_item.dart';
part 'model/plan_offer.dart';
part 'model/planned_invoice.dart';
part 'model/preference_change.dart';
part 'model/problem_details.dart';
part 'model/profile_item.dart';
part 'model/proof_answer.dart';
part 'model/proof_challenge.dart';
part 'model/public_feature.dart';
part 'model/public_plan.dart';
part 'model/quote.dart';
part 'model/quoted_school.dart';
part 'model/read_request.dart';
part 'model/refund_transfer_request.dart';
part 'model/reject_deletion.dart';
part 'model/renewal_request.dart';
part 'model/reset_password_request.dart';
part 'model/role_at.dart';
part 'model/role_item.dart';
part 'model/role_template_item.dart';
part 'model/role_template_list.dart';
part 'model/sadad_info.dart';
part 'model/save_campus_request.dart';
part 'model/save_role_request.dart';
part 'model/saved_card_info.dart';
part 'model/school_created.dart';
part 'model/school_group.dart';
part 'model/school_group_state.dart';
part 'model/school_list_item.dart';
part 'model/school_share.dart';
part 'model/school_subscription.dart';
part 'model/seller_request.dart';
part 'model/seller_status.dart';
part 'model/session_item.dart';
part 'model/sharing_request.dart';
part 'model/signup_code_request.dart';
part 'model/signup_completed.dart';
part 'model/signup_page.dart';
part 'model/signup_phone_request.dart';
part 'model/signup_started.dart';
part 'model/signup_state.dart';
part 'model/signup_token_request.dart';
part 'model/staff_member.dart';
part 'model/staff_role.dart';
part 'model/staff_roles_request.dart';
part 'model/stage_change.dart';
part 'model/stage_info.dart';
part 'model/start_signup_request.dart';
part 'model/start_trial_request.dart';
part 'model/subscription_row.dart';
part 'model/subscription_view.dart';
part 'model/template_permission.dart';
part 'model/token_error.dart';
part 'model/token_response.dart';
part 'model/totp_setup_response.dart';
part 'model/transfer_request.dart';
part 'model/trial_started.dart';
part 'model/unread_count.dart';
part 'model/upgrade_offer.dart';
part 'model/upgrade_request.dart';
part 'model/usage_meter.dart';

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
