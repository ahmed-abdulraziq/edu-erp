//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SameChild {
  /// Returns a new [SameChild] instance.
  SameChild({
    required this.applicationId,
    required this.number,
    required this.status,
    required this.studentId,
    required this.studentNumber,
  });

  String? applicationId;

  String? number;

  String? status;

  String? studentId;

  String? studentNumber;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SameChild &&
          other.applicationId == applicationId &&
          other.number == number &&
          other.status == status &&
          other.studentId == studentId &&
          other.studentNumber == studentNumber;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (applicationId == null ? 0 : applicationId!.hashCode) +
      (number == null ? 0 : number!.hashCode) +
      (status == null ? 0 : status!.hashCode) +
      (studentId == null ? 0 : studentId!.hashCode) +
      (studentNumber == null ? 0 : studentNumber!.hashCode);

  @override
  String toString() =>
      'SameChild[applicationId=$applicationId, number=$number, status=$status, studentId=$studentId, studentNumber=$studentNumber]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.applicationId != null) {
      json[r'application_id'] = this.applicationId;
    } else {
      json[r'application_id'] = null;
    }
    if (this.number != null) {
      json[r'number'] = this.number;
    } else {
      json[r'number'] = null;
    }
    if (this.status != null) {
      json[r'status'] = this.status;
    } else {
      json[r'status'] = null;
    }
    if (this.studentId != null) {
      json[r'student_id'] = this.studentId;
    } else {
      json[r'student_id'] = null;
    }
    if (this.studentNumber != null) {
      json[r'student_number'] = this.studentNumber;
    } else {
      json[r'student_number'] = null;
    }
    return json;
  }

  /// Returns a new [SameChild] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SameChild? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'application_id'),
            'Required key "SameChild[application_id]" is missing from JSON.');
        assert(json.containsKey(r'number'),
            'Required key "SameChild[number]" is missing from JSON.');
        assert(json.containsKey(r'status'),
            'Required key "SameChild[status]" is missing from JSON.');
        assert(json.containsKey(r'student_id'),
            'Required key "SameChild[student_id]" is missing from JSON.');
        assert(json.containsKey(r'student_number'),
            'Required key "SameChild[student_number]" is missing from JSON.');
        return true;
      }());

      return SameChild(
        applicationId: mapValueOfType<String>(json, r'application_id'),
        number: mapValueOfType<String>(json, r'number'),
        status: mapValueOfType<String>(json, r'status'),
        studentId: mapValueOfType<String>(json, r'student_id'),
        studentNumber: mapValueOfType<String>(json, r'student_number'),
      );
    }
    return null;
  }

  static List<SameChild> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SameChild>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SameChild.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SameChild> mapFromJson(dynamic json) {
    final map = <String, SameChild>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SameChild.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SameChild-objects as value to a dart map
  static Map<String, List<SameChild>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SameChild>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SameChild.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'application_id',
    'number',
    'status',
    'student_id',
    'student_number',
  };
}
