//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GroupInstallmentSchool {
  /// Returns a new [GroupInstallmentSchool] instance.
  GroupInstallmentSchool({
    required this.schoolId,
    required this.dueOn,
    required this.billed,
    required this.collected,
    required this.notDue,
    required this.overdue,
  });

  String schoolId;

  DateTime dueOn;

  double billed;

  double collected;

  double notDue;

  double overdue;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GroupInstallmentSchool &&
          other.schoolId == schoolId &&
          other.dueOn == dueOn &&
          other.billed == billed &&
          other.collected == collected &&
          other.notDue == notDue &&
          other.overdue == overdue;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (schoolId.hashCode) +
      (dueOn.hashCode) +
      (billed.hashCode) +
      (collected.hashCode) +
      (notDue.hashCode) +
      (overdue.hashCode);

  @override
  String toString() =>
      'GroupInstallmentSchool[schoolId=$schoolId, dueOn=$dueOn, billed=$billed, collected=$collected, notDue=$notDue, overdue=$overdue]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'school_id'] = this.schoolId;
    json[r'due_on'] = _dateFormatter.format(this.dueOn);
    json[r'billed'] = this.billed;
    json[r'collected'] = this.collected;
    json[r'not_due'] = this.notDue;
    json[r'overdue'] = this.overdue;
    return json;
  }

  /// Returns a new [GroupInstallmentSchool] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GroupInstallmentSchool? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'school_id'),
            'Required key "GroupInstallmentSchool[school_id]" is missing from JSON.');
        assert(json[r'school_id'] != null,
            'Required key "GroupInstallmentSchool[school_id]" has a null value in JSON.');
        assert(json.containsKey(r'due_on'),
            'Required key "GroupInstallmentSchool[due_on]" is missing from JSON.');
        assert(json[r'due_on'] != null,
            'Required key "GroupInstallmentSchool[due_on]" has a null value in JSON.');
        assert(json.containsKey(r'billed'),
            'Required key "GroupInstallmentSchool[billed]" is missing from JSON.');
        assert(json[r'billed'] != null,
            'Required key "GroupInstallmentSchool[billed]" has a null value in JSON.');
        assert(json.containsKey(r'collected'),
            'Required key "GroupInstallmentSchool[collected]" is missing from JSON.');
        assert(json[r'collected'] != null,
            'Required key "GroupInstallmentSchool[collected]" has a null value in JSON.');
        assert(json.containsKey(r'not_due'),
            'Required key "GroupInstallmentSchool[not_due]" is missing from JSON.');
        assert(json[r'not_due'] != null,
            'Required key "GroupInstallmentSchool[not_due]" has a null value in JSON.');
        assert(json.containsKey(r'overdue'),
            'Required key "GroupInstallmentSchool[overdue]" is missing from JSON.');
        assert(json[r'overdue'] != null,
            'Required key "GroupInstallmentSchool[overdue]" has a null value in JSON.');
        return true;
      }());

      return GroupInstallmentSchool(
        schoolId: mapValueOfType<String>(json, r'school_id')!,
        dueOn: mapDateTime(json, r'due_on', r'')!,
        billed: mapValueOfType<double>(json, r'billed')!,
        collected: mapValueOfType<double>(json, r'collected')!,
        notDue: mapValueOfType<double>(json, r'not_due')!,
        overdue: mapValueOfType<double>(json, r'overdue')!,
      );
    }
    return null;
  }

  static List<GroupInstallmentSchool> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GroupInstallmentSchool>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GroupInstallmentSchool.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GroupInstallmentSchool> mapFromJson(dynamic json) {
    final map = <String, GroupInstallmentSchool>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GroupInstallmentSchool.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GroupInstallmentSchool-objects as value to a dart map
  static Map<String, List<GroupInstallmentSchool>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GroupInstallmentSchool>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GroupInstallmentSchool.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'school_id',
    'due_on',
    'billed',
    'collected',
    'not_due',
    'overdue',
  };
}
