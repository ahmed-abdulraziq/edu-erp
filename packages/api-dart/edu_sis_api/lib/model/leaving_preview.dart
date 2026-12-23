//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class LeavingPreview {
  /// Returns a new [LeavingPreview] instance.
  LeavingPreview({
    required this.policy,
    required this.schoolPolicy,
    required this.months,
    required this.totalMonths,
    required this.countedUntil,
    this.canceled = const [],
    this.items = const [],
    required this.finalInvoice,
    this.credits = const [],
    required this.account,
    required this.enrolledSiblings,
  });

  String policy;

  String schoolPolicy;

  int months;

  int totalMonths;

  DateTime countedUntil;

  List<CanceledInstallment> canceled;

  List<LeavingItem> items;

  LeavingInvoice? finalInvoice;

  List<LeavingCredit> credits;

  LeavingAccount? account;

  int enrolledSiblings;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LeavingPreview &&
          other.policy == policy &&
          other.schoolPolicy == schoolPolicy &&
          other.months == months &&
          other.totalMonths == totalMonths &&
          other.countedUntil == countedUntil &&
          _deepEquality.equals(other.canceled, canceled) &&
          _deepEquality.equals(other.items, items) &&
          other.finalInvoice == finalInvoice &&
          _deepEquality.equals(other.credits, credits) &&
          other.account == account &&
          other.enrolledSiblings == enrolledSiblings;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (policy.hashCode) +
      (schoolPolicy.hashCode) +
      (months.hashCode) +
      (totalMonths.hashCode) +
      (countedUntil.hashCode) +
      (canceled.hashCode) +
      (items.hashCode) +
      (finalInvoice == null ? 0 : finalInvoice!.hashCode) +
      (credits.hashCode) +
      (account == null ? 0 : account!.hashCode) +
      (enrolledSiblings.hashCode);

  @override
  String toString() =>
      'LeavingPreview[policy=$policy, schoolPolicy=$schoolPolicy, months=$months, totalMonths=$totalMonths, countedUntil=$countedUntil, canceled=$canceled, items=$items, finalInvoice=$finalInvoice, credits=$credits, account=$account, enrolledSiblings=$enrolledSiblings]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'policy'] = this.policy;
    json[r'school_policy'] = this.schoolPolicy;
    json[r'months'] = this.months;
    json[r'total_months'] = this.totalMonths;
    json[r'counted_until'] = _dateFormatter.format(this.countedUntil);
    json[r'canceled'] = this.canceled;
    json[r'items'] = this.items;
    if (this.finalInvoice != null) {
      json[r'final_invoice'] = this.finalInvoice;
    } else {
      json[r'final_invoice'] = null;
    }
    json[r'credits'] = this.credits;
    if (this.account != null) {
      json[r'account'] = this.account;
    } else {
      json[r'account'] = null;
    }
    json[r'enrolled_siblings'] = this.enrolledSiblings;
    return json;
  }

  /// Returns a new [LeavingPreview] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static LeavingPreview? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'policy'),
            'Required key "LeavingPreview[policy]" is missing from JSON.');
        assert(json[r'policy'] != null,
            'Required key "LeavingPreview[policy]" has a null value in JSON.');
        assert(json.containsKey(r'school_policy'),
            'Required key "LeavingPreview[school_policy]" is missing from JSON.');
        assert(json[r'school_policy'] != null,
            'Required key "LeavingPreview[school_policy]" has a null value in JSON.');
        assert(json.containsKey(r'months'),
            'Required key "LeavingPreview[months]" is missing from JSON.');
        assert(json[r'months'] != null,
            'Required key "LeavingPreview[months]" has a null value in JSON.');
        assert(json.containsKey(r'total_months'),
            'Required key "LeavingPreview[total_months]" is missing from JSON.');
        assert(json[r'total_months'] != null,
            'Required key "LeavingPreview[total_months]" has a null value in JSON.');
        assert(json.containsKey(r'counted_until'),
            'Required key "LeavingPreview[counted_until]" is missing from JSON.');
        assert(json[r'counted_until'] != null,
            'Required key "LeavingPreview[counted_until]" has a null value in JSON.');
        assert(json.containsKey(r'canceled'),
            'Required key "LeavingPreview[canceled]" is missing from JSON.');
        assert(json[r'canceled'] != null,
            'Required key "LeavingPreview[canceled]" has a null value in JSON.');
        assert(json.containsKey(r'items'),
            'Required key "LeavingPreview[items]" is missing from JSON.');
        assert(json[r'items'] != null,
            'Required key "LeavingPreview[items]" has a null value in JSON.');
        assert(json.containsKey(r'final_invoice'),
            'Required key "LeavingPreview[final_invoice]" is missing from JSON.');
        assert(json.containsKey(r'credits'),
            'Required key "LeavingPreview[credits]" is missing from JSON.');
        assert(json[r'credits'] != null,
            'Required key "LeavingPreview[credits]" has a null value in JSON.');
        assert(json.containsKey(r'account'),
            'Required key "LeavingPreview[account]" is missing from JSON.');
        assert(json.containsKey(r'enrolled_siblings'),
            'Required key "LeavingPreview[enrolled_siblings]" is missing from JSON.');
        assert(json[r'enrolled_siblings'] != null,
            'Required key "LeavingPreview[enrolled_siblings]" has a null value in JSON.');
        return true;
      }());

      return LeavingPreview(
        policy: mapValueOfType<String>(json, r'policy')!,
        schoolPolicy: mapValueOfType<String>(json, r'school_policy')!,
        months: mapValueOfType<int>(json, r'months')!,
        totalMonths: mapValueOfType<int>(json, r'total_months')!,
        countedUntil: mapDateTime(json, r'counted_until', r'')!,
        canceled: CanceledInstallment.listFromJson(json[r'canceled']),
        items: LeavingItem.listFromJson(json[r'items']),
        finalInvoice: LeavingInvoice.fromJson(json[r'final_invoice']),
        credits: LeavingCredit.listFromJson(json[r'credits']),
        account: LeavingAccount.fromJson(json[r'account']),
        enrolledSiblings: mapValueOfType<int>(json, r'enrolled_siblings')!,
      );
    }
    return null;
  }

  static List<LeavingPreview> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <LeavingPreview>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = LeavingPreview.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, LeavingPreview> mapFromJson(dynamic json) {
    final map = <String, LeavingPreview>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = LeavingPreview.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of LeavingPreview-objects as value to a dart map
  static Map<String, List<LeavingPreview>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<LeavingPreview>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = LeavingPreview.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'policy',
    'school_policy',
    'months',
    'total_months',
    'counted_until',
    'canceled',
    'items',
    'final_invoice',
    'credits',
    'account',
    'enrolled_siblings',
  };
}
