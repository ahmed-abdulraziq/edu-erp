//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GroupFigures {
  /// Returns a new [GroupFigures] instance.
  GroupFigures({
    required this.students,
    required this.attendance,
    required this.fees,
    required this.admission,
  });

  GroupStudents students;

  GroupAttendance? attendance;

  GroupFees? fees;

  GroupAdmission? admission;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GroupFigures &&
          other.students == students &&
          other.attendance == attendance &&
          other.fees == fees &&
          other.admission == admission;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (students.hashCode) +
      (attendance == null ? 0 : attendance!.hashCode) +
      (fees == null ? 0 : fees!.hashCode) +
      (admission == null ? 0 : admission!.hashCode);

  @override
  String toString() =>
      'GroupFigures[students=$students, attendance=$attendance, fees=$fees, admission=$admission]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'students'] = this.students;
    if (this.attendance != null) {
      json[r'attendance'] = this.attendance;
    } else {
      json[r'attendance'] = null;
    }
    if (this.fees != null) {
      json[r'fees'] = this.fees;
    } else {
      json[r'fees'] = null;
    }
    if (this.admission != null) {
      json[r'admission'] = this.admission;
    } else {
      json[r'admission'] = null;
    }
    return json;
  }

  /// Returns a new [GroupFigures] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GroupFigures? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'students'),
            'Required key "GroupFigures[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "GroupFigures[students]" has a null value in JSON.');
        assert(json.containsKey(r'attendance'),
            'Required key "GroupFigures[attendance]" is missing from JSON.');
        assert(json.containsKey(r'fees'),
            'Required key "GroupFigures[fees]" is missing from JSON.');
        assert(json.containsKey(r'admission'),
            'Required key "GroupFigures[admission]" is missing from JSON.');
        return true;
      }());

      return GroupFigures(
        students: GroupStudents.fromJson(json[r'students'])!,
        attendance: GroupAttendance.fromJson(json[r'attendance']),
        fees: GroupFees.fromJson(json[r'fees']),
        admission: GroupAdmission.fromJson(json[r'admission']),
      );
    }
    return null;
  }

  static List<GroupFigures> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GroupFigures>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GroupFigures.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GroupFigures> mapFromJson(dynamic json) {
    final map = <String, GroupFigures>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GroupFigures.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GroupFigures-objects as value to a dart map
  static Map<String, List<GroupFigures>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GroupFigures>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GroupFigures.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'students',
    'attendance',
    'fees',
    'admission',
  };
}
