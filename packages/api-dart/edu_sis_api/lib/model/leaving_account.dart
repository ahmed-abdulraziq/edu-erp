//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class LeavingAccount {
  /// Returns a new [LeavingAccount] instance.
  LeavingAccount({
    required this.guardianId,
    required this.guardian,
    required this.paid,
    required this.outstandingBefore,
    required this.outstandingAfter,
    required this.creditBefore,
    required this.creditAfter,
  });

  String guardianId;

  LocalizedText guardian;

  double paid;

  double outstandingBefore;

  double outstandingAfter;

  double creditBefore;

  double creditAfter;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LeavingAccount &&
          other.guardianId == guardianId &&
          other.guardian == guardian &&
          other.paid == paid &&
          other.outstandingBefore == outstandingBefore &&
          other.outstandingAfter == outstandingAfter &&
          other.creditBefore == creditBefore &&
          other.creditAfter == creditAfter;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (guardianId.hashCode) +
      (guardian.hashCode) +
      (paid.hashCode) +
      (outstandingBefore.hashCode) +
      (outstandingAfter.hashCode) +
      (creditBefore.hashCode) +
      (creditAfter.hashCode);

  @override
  String toString() =>
      'LeavingAccount[guardianId=$guardianId, guardian=$guardian, paid=$paid, outstandingBefore=$outstandingBefore, outstandingAfter=$outstandingAfter, creditBefore=$creditBefore, creditAfter=$creditAfter]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'guardian_id'] = this.guardianId;
    json[r'guardian'] = this.guardian;
    json[r'paid'] = this.paid;
    json[r'outstanding_before'] = this.outstandingBefore;
    json[r'outstanding_after'] = this.outstandingAfter;
    json[r'credit_before'] = this.creditBefore;
    json[r'credit_after'] = this.creditAfter;
    return json;
  }

  /// Returns a new [LeavingAccount] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static LeavingAccount? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'guardian_id'),
            'Required key "LeavingAccount[guardian_id]" is missing from JSON.');
        assert(json[r'guardian_id'] != null,
            'Required key "LeavingAccount[guardian_id]" has a null value in JSON.');
        assert(json.containsKey(r'guardian'),
            'Required key "LeavingAccount[guardian]" is missing from JSON.');
        assert(json[r'guardian'] != null,
            'Required key "LeavingAccount[guardian]" has a null value in JSON.');
        assert(json.containsKey(r'paid'),
            'Required key "LeavingAccount[paid]" is missing from JSON.');
        assert(json[r'paid'] != null,
            'Required key "LeavingAccount[paid]" has a null value in JSON.');
        assert(json.containsKey(r'outstanding_before'),
            'Required key "LeavingAccount[outstanding_before]" is missing from JSON.');
        assert(json[r'outstanding_before'] != null,
            'Required key "LeavingAccount[outstanding_before]" has a null value in JSON.');
        assert(json.containsKey(r'outstanding_after'),
            'Required key "LeavingAccount[outstanding_after]" is missing from JSON.');
        assert(json[r'outstanding_after'] != null,
            'Required key "LeavingAccount[outstanding_after]" has a null value in JSON.');
        assert(json.containsKey(r'credit_before'),
            'Required key "LeavingAccount[credit_before]" is missing from JSON.');
        assert(json[r'credit_before'] != null,
            'Required key "LeavingAccount[credit_before]" has a null value in JSON.');
        assert(json.containsKey(r'credit_after'),
            'Required key "LeavingAccount[credit_after]" is missing from JSON.');
        assert(json[r'credit_after'] != null,
            'Required key "LeavingAccount[credit_after]" has a null value in JSON.');
        return true;
      }());

      return LeavingAccount(
        guardianId: mapValueOfType<String>(json, r'guardian_id')!,
        guardian: LocalizedText.fromJson(json[r'guardian'])!,
        paid: mapValueOfType<double>(json, r'paid')!,
        outstandingBefore: mapValueOfType<double>(json, r'outstanding_before')!,
        outstandingAfter: mapValueOfType<double>(json, r'outstanding_after')!,
        creditBefore: mapValueOfType<double>(json, r'credit_before')!,
        creditAfter: mapValueOfType<double>(json, r'credit_after')!,
      );
    }
    return null;
  }

  static List<LeavingAccount> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <LeavingAccount>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = LeavingAccount.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, LeavingAccount> mapFromJson(dynamic json) {
    final map = <String, LeavingAccount>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = LeavingAccount.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of LeavingAccount-objects as value to a dart map
  static Map<String, List<LeavingAccount>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<LeavingAccount>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = LeavingAccount.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'guardian_id',
    'guardian',
    'paid',
    'outstanding_before',
    'outstanding_after',
    'credit_before',
    'credit_after',
  };
}
