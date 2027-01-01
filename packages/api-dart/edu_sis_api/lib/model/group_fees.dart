//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GroupFees {
  /// Returns a new [GroupFees] instance.
  GroupFees({
    required this.billed,
    required this.collected,
    required this.notDue,
    required this.overdue,
    required this.overdueGuardians,
  });

  double billed;

  double collected;

  double notDue;

  double overdue;

  int overdueGuardians;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GroupFees &&
          other.billed == billed &&
          other.collected == collected &&
          other.notDue == notDue &&
          other.overdue == overdue &&
          other.overdueGuardians == overdueGuardians;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (billed.hashCode) +
      (collected.hashCode) +
      (notDue.hashCode) +
      (overdue.hashCode) +
      (overdueGuardians.hashCode);

  @override
  String toString() =>
      'GroupFees[billed=$billed, collected=$collected, notDue=$notDue, overdue=$overdue, overdueGuardians=$overdueGuardians]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'billed'] = this.billed;
    json[r'collected'] = this.collected;
    json[r'not_due'] = this.notDue;
    json[r'overdue'] = this.overdue;
    json[r'overdue_guardians'] = this.overdueGuardians;
    return json;
  }

  /// Returns a new [GroupFees] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GroupFees? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'billed'),
            'Required key "GroupFees[billed]" is missing from JSON.');
        assert(json[r'billed'] != null,
            'Required key "GroupFees[billed]" has a null value in JSON.');
        assert(json.containsKey(r'collected'),
            'Required key "GroupFees[collected]" is missing from JSON.');
        assert(json[r'collected'] != null,
            'Required key "GroupFees[collected]" has a null value in JSON.');
        assert(json.containsKey(r'not_due'),
            'Required key "GroupFees[not_due]" is missing from JSON.');
        assert(json[r'not_due'] != null,
            'Required key "GroupFees[not_due]" has a null value in JSON.');
        assert(json.containsKey(r'overdue'),
            'Required key "GroupFees[overdue]" is missing from JSON.');
        assert(json[r'overdue'] != null,
            'Required key "GroupFees[overdue]" has a null value in JSON.');
        assert(json.containsKey(r'overdue_guardians'),
            'Required key "GroupFees[overdue_guardians]" is missing from JSON.');
        assert(json[r'overdue_guardians'] != null,
            'Required key "GroupFees[overdue_guardians]" has a null value in JSON.');
        return true;
      }());

      return GroupFees(
        billed: mapValueOfType<double>(json, r'billed')!,
        collected: mapValueOfType<double>(json, r'collected')!,
        notDue: mapValueOfType<double>(json, r'not_due')!,
        overdue: mapValueOfType<double>(json, r'overdue')!,
        overdueGuardians: mapValueOfType<int>(json, r'overdue_guardians')!,
      );
    }
    return null;
  }

  static List<GroupFees> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GroupFees>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GroupFees.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GroupFees> mapFromJson(dynamic json) {
    final map = <String, GroupFees>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GroupFees.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GroupFees-objects as value to a dart map
  static Map<String, List<GroupFees>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GroupFees>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GroupFees.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'billed',
    'collected',
    'not_due',
    'overdue',
    'overdue_guardians',
  };
}
