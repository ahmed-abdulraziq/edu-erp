//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GroupInstallment {
  /// Returns a new [GroupInstallment] instance.
  GroupInstallment({
    required this.seq,
    required this.firstDueOn,
    required this.lastDueOn,
    required this.billed,
    required this.collected,
    required this.notDue,
    required this.overdue,
    this.schools = const [],
  });

  int seq;

  DateTime firstDueOn;

  DateTime lastDueOn;

  double billed;

  double collected;

  double notDue;

  double overdue;

  List<GroupInstallmentSchool> schools;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GroupInstallment &&
          other.seq == seq &&
          other.firstDueOn == firstDueOn &&
          other.lastDueOn == lastDueOn &&
          other.billed == billed &&
          other.collected == collected &&
          other.notDue == notDue &&
          other.overdue == overdue &&
          _deepEquality.equals(other.schools, schools);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (seq.hashCode) +
      (firstDueOn.hashCode) +
      (lastDueOn.hashCode) +
      (billed.hashCode) +
      (collected.hashCode) +
      (notDue.hashCode) +
      (overdue.hashCode) +
      (schools.hashCode);

  @override
  String toString() =>
      'GroupInstallment[seq=$seq, firstDueOn=$firstDueOn, lastDueOn=$lastDueOn, billed=$billed, collected=$collected, notDue=$notDue, overdue=$overdue, schools=$schools]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'seq'] = this.seq;
    json[r'first_due_on'] = _dateFormatter.format(this.firstDueOn);
    json[r'last_due_on'] = _dateFormatter.format(this.lastDueOn);
    json[r'billed'] = this.billed;
    json[r'collected'] = this.collected;
    json[r'not_due'] = this.notDue;
    json[r'overdue'] = this.overdue;
    json[r'schools'] = this.schools;
    return json;
  }

  /// Returns a new [GroupInstallment] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GroupInstallment? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'seq'),
            'Required key "GroupInstallment[seq]" is missing from JSON.');
        assert(json[r'seq'] != null,
            'Required key "GroupInstallment[seq]" has a null value in JSON.');
        assert(json.containsKey(r'first_due_on'),
            'Required key "GroupInstallment[first_due_on]" is missing from JSON.');
        assert(json[r'first_due_on'] != null,
            'Required key "GroupInstallment[first_due_on]" has a null value in JSON.');
        assert(json.containsKey(r'last_due_on'),
            'Required key "GroupInstallment[last_due_on]" is missing from JSON.');
        assert(json[r'last_due_on'] != null,
            'Required key "GroupInstallment[last_due_on]" has a null value in JSON.');
        assert(json.containsKey(r'billed'),
            'Required key "GroupInstallment[billed]" is missing from JSON.');
        assert(json[r'billed'] != null,
            'Required key "GroupInstallment[billed]" has a null value in JSON.');
        assert(json.containsKey(r'collected'),
            'Required key "GroupInstallment[collected]" is missing from JSON.');
        assert(json[r'collected'] != null,
            'Required key "GroupInstallment[collected]" has a null value in JSON.');
        assert(json.containsKey(r'not_due'),
            'Required key "GroupInstallment[not_due]" is missing from JSON.');
        assert(json[r'not_due'] != null,
            'Required key "GroupInstallment[not_due]" has a null value in JSON.');
        assert(json.containsKey(r'overdue'),
            'Required key "GroupInstallment[overdue]" is missing from JSON.');
        assert(json[r'overdue'] != null,
            'Required key "GroupInstallment[overdue]" has a null value in JSON.');
        assert(json.containsKey(r'schools'),
            'Required key "GroupInstallment[schools]" is missing from JSON.');
        assert(json[r'schools'] != null,
            'Required key "GroupInstallment[schools]" has a null value in JSON.');
        return true;
      }());

      return GroupInstallment(
        seq: mapValueOfType<int>(json, r'seq')!,
        firstDueOn: mapDateTime(json, r'first_due_on', r'')!,
        lastDueOn: mapDateTime(json, r'last_due_on', r'')!,
        billed: mapValueOfType<double>(json, r'billed')!,
        collected: mapValueOfType<double>(json, r'collected')!,
        notDue: mapValueOfType<double>(json, r'not_due')!,
        overdue: mapValueOfType<double>(json, r'overdue')!,
        schools: GroupInstallmentSchool.listFromJson(json[r'schools']),
      );
    }
    return null;
  }

  static List<GroupInstallment> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GroupInstallment>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GroupInstallment.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GroupInstallment> mapFromJson(dynamic json) {
    final map = <String, GroupInstallment>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GroupInstallment.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GroupInstallment-objects as value to a dart map
  static Map<String, List<GroupInstallment>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GroupInstallment>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GroupInstallment.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'seq',
    'first_due_on',
    'last_due_on',
    'billed',
    'collected',
    'not_due',
    'overdue',
    'schools',
  };
}
