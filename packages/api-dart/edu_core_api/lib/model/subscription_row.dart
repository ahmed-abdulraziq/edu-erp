//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SubscriptionRow {
  /// Returns a new [SubscriptionRow] instance.
  SubscriptionRow({
    required this.tenantId,
    required this.shortCode,
    required this.school,
    required this.schools,
    required this.plan,
    required this.planName,
    required this.students,
    required this.state,
    required this.reason,
    required this.since,
    required this.periodEnd,
    required this.contracted,
    required this.holdUntil,
    required this.overdue,
    required this.unpaid,
    required this.rejected,
    required this.refundable,
    required this.deletion,
    required this.retentionOver,
  });

  String tenantId;

  String shortCode;

  LocalizedText school;

  int? schools;

  String plan;

  LocalizedText planName;

  double students;

  String state;

  String reason;

  DateTime since;

  DateTime periodEnd;

  bool contracted;

  DateTime? holdUntil;

  double overdue;

  double unpaid;

  bool rejected;

  bool refundable;

  String? deletion;

  bool retentionOver;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SubscriptionRow &&
          other.tenantId == tenantId &&
          other.shortCode == shortCode &&
          other.school == school &&
          other.schools == schools &&
          other.plan == plan &&
          other.planName == planName &&
          other.students == students &&
          other.state == state &&
          other.reason == reason &&
          other.since == since &&
          other.periodEnd == periodEnd &&
          other.contracted == contracted &&
          other.holdUntil == holdUntil &&
          other.overdue == overdue &&
          other.unpaid == unpaid &&
          other.rejected == rejected &&
          other.refundable == refundable &&
          other.deletion == deletion &&
          other.retentionOver == retentionOver;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (tenantId.hashCode) +
      (shortCode.hashCode) +
      (school.hashCode) +
      (schools == null ? 0 : schools!.hashCode) +
      (plan.hashCode) +
      (planName.hashCode) +
      (students.hashCode) +
      (state.hashCode) +
      (reason.hashCode) +
      (since.hashCode) +
      (periodEnd.hashCode) +
      (contracted.hashCode) +
      (holdUntil == null ? 0 : holdUntil!.hashCode) +
      (overdue.hashCode) +
      (unpaid.hashCode) +
      (rejected.hashCode) +
      (refundable.hashCode) +
      (deletion == null ? 0 : deletion!.hashCode) +
      (retentionOver.hashCode);

  @override
  String toString() =>
      'SubscriptionRow[tenantId=$tenantId, shortCode=$shortCode, school=$school, schools=$schools, plan=$plan, planName=$planName, students=$students, state=$state, reason=$reason, since=$since, periodEnd=$periodEnd, contracted=$contracted, holdUntil=$holdUntil, overdue=$overdue, unpaid=$unpaid, rejected=$rejected, refundable=$refundable, deletion=$deletion, retentionOver=$retentionOver]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'tenant_id'] = this.tenantId;
    json[r'short_code'] = this.shortCode;
    json[r'school'] = this.school;
    if (this.schools != null) {
      json[r'schools'] = this.schools;
    } else {
      json[r'schools'] = null;
    }
    json[r'plan'] = this.plan;
    json[r'plan_name'] = this.planName;
    json[r'students'] = this.students;
    json[r'state'] = this.state;
    json[r'reason'] = this.reason;
    json[r'since'] = _dateFormatter.format(this.since);
    json[r'period_end'] = _dateFormatter.format(this.periodEnd);
    json[r'contracted'] = this.contracted;
    if (this.holdUntil != null) {
      json[r'hold_until'] = _dateFormatter.format(this.holdUntil!);
    } else {
      json[r'hold_until'] = null;
    }
    json[r'overdue'] = this.overdue;
    json[r'unpaid'] = this.unpaid;
    json[r'rejected'] = this.rejected;
    json[r'refundable'] = this.refundable;
    if (this.deletion != null) {
      json[r'deletion'] = this.deletion;
    } else {
      json[r'deletion'] = null;
    }
    json[r'retention_over'] = this.retentionOver;
    return json;
  }

  /// Returns a new [SubscriptionRow] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SubscriptionRow? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'tenant_id'),
            'Required key "SubscriptionRow[tenant_id]" is missing from JSON.');
        assert(json[r'tenant_id'] != null,
            'Required key "SubscriptionRow[tenant_id]" has a null value in JSON.');
        assert(json.containsKey(r'short_code'),
            'Required key "SubscriptionRow[short_code]" is missing from JSON.');
        assert(json[r'short_code'] != null,
            'Required key "SubscriptionRow[short_code]" has a null value in JSON.');
        assert(json.containsKey(r'school'),
            'Required key "SubscriptionRow[school]" is missing from JSON.');
        assert(json[r'school'] != null,
            'Required key "SubscriptionRow[school]" has a null value in JSON.');
        assert(json.containsKey(r'schools'),
            'Required key "SubscriptionRow[schools]" is missing from JSON.');
        assert(json.containsKey(r'plan'),
            'Required key "SubscriptionRow[plan]" is missing from JSON.');
        assert(json[r'plan'] != null,
            'Required key "SubscriptionRow[plan]" has a null value in JSON.');
        assert(json.containsKey(r'plan_name'),
            'Required key "SubscriptionRow[plan_name]" is missing from JSON.');
        assert(json[r'plan_name'] != null,
            'Required key "SubscriptionRow[plan_name]" has a null value in JSON.');
        assert(json.containsKey(r'students'),
            'Required key "SubscriptionRow[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "SubscriptionRow[students]" has a null value in JSON.');
        assert(json.containsKey(r'state'),
            'Required key "SubscriptionRow[state]" is missing from JSON.');
        assert(json[r'state'] != null,
            'Required key "SubscriptionRow[state]" has a null value in JSON.');
        assert(json.containsKey(r'reason'),
            'Required key "SubscriptionRow[reason]" is missing from JSON.');
        assert(json[r'reason'] != null,
            'Required key "SubscriptionRow[reason]" has a null value in JSON.');
        assert(json.containsKey(r'since'),
            'Required key "SubscriptionRow[since]" is missing from JSON.');
        assert(json[r'since'] != null,
            'Required key "SubscriptionRow[since]" has a null value in JSON.');
        assert(json.containsKey(r'period_end'),
            'Required key "SubscriptionRow[period_end]" is missing from JSON.');
        assert(json[r'period_end'] != null,
            'Required key "SubscriptionRow[period_end]" has a null value in JSON.');
        assert(json.containsKey(r'contracted'),
            'Required key "SubscriptionRow[contracted]" is missing from JSON.');
        assert(json[r'contracted'] != null,
            'Required key "SubscriptionRow[contracted]" has a null value in JSON.');
        assert(json.containsKey(r'hold_until'),
            'Required key "SubscriptionRow[hold_until]" is missing from JSON.');
        assert(json.containsKey(r'overdue'),
            'Required key "SubscriptionRow[overdue]" is missing from JSON.');
        assert(json[r'overdue'] != null,
            'Required key "SubscriptionRow[overdue]" has a null value in JSON.');
        assert(json.containsKey(r'unpaid'),
            'Required key "SubscriptionRow[unpaid]" is missing from JSON.');
        assert(json[r'unpaid'] != null,
            'Required key "SubscriptionRow[unpaid]" has a null value in JSON.');
        assert(json.containsKey(r'rejected'),
            'Required key "SubscriptionRow[rejected]" is missing from JSON.');
        assert(json[r'rejected'] != null,
            'Required key "SubscriptionRow[rejected]" has a null value in JSON.');
        assert(json.containsKey(r'refundable'),
            'Required key "SubscriptionRow[refundable]" is missing from JSON.');
        assert(json[r'refundable'] != null,
            'Required key "SubscriptionRow[refundable]" has a null value in JSON.');
        assert(json.containsKey(r'deletion'),
            'Required key "SubscriptionRow[deletion]" is missing from JSON.');
        assert(json.containsKey(r'retention_over'),
            'Required key "SubscriptionRow[retention_over]" is missing from JSON.');
        assert(json[r'retention_over'] != null,
            'Required key "SubscriptionRow[retention_over]" has a null value in JSON.');
        return true;
      }());

      return SubscriptionRow(
        tenantId: mapValueOfType<String>(json, r'tenant_id')!,
        shortCode: mapValueOfType<String>(json, r'short_code')!,
        school: LocalizedText.fromJson(json[r'school'])!,
        schools: mapValueOfType<int>(json, r'schools'),
        plan: mapValueOfType<String>(json, r'plan')!,
        planName: LocalizedText.fromJson(json[r'plan_name'])!,
        students: mapValueOfType<double>(json, r'students')!,
        state: mapValueOfType<String>(json, r'state')!,
        reason: mapValueOfType<String>(json, r'reason')!,
        since: mapDateTime(json, r'since', r'')!,
        periodEnd: mapDateTime(json, r'period_end', r'')!,
        contracted: mapValueOfType<bool>(json, r'contracted')!,
        holdUntil: mapDateTime(json, r'hold_until', r''),
        overdue: mapValueOfType<double>(json, r'overdue')!,
        unpaid: mapValueOfType<double>(json, r'unpaid')!,
        rejected: mapValueOfType<bool>(json, r'rejected')!,
        refundable: mapValueOfType<bool>(json, r'refundable')!,
        deletion: mapValueOfType<String>(json, r'deletion'),
        retentionOver: mapValueOfType<bool>(json, r'retention_over')!,
      );
    }
    return null;
  }

  static List<SubscriptionRow> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SubscriptionRow>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SubscriptionRow.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SubscriptionRow> mapFromJson(dynamic json) {
    final map = <String, SubscriptionRow>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SubscriptionRow.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SubscriptionRow-objects as value to a dart map
  static Map<String, List<SubscriptionRow>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SubscriptionRow>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SubscriptionRow.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'tenant_id',
    'short_code',
    'school',
    'schools',
    'plan',
    'plan_name',
    'students',
    'state',
    'reason',
    'since',
    'period_end',
    'contracted',
    'hold_until',
    'overdue',
    'unpaid',
    'rejected',
    'refundable',
    'deletion',
    'retention_over',
  };
}
