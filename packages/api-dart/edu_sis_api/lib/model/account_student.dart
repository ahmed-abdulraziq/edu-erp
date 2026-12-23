//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AccountStudent {
  /// Returns a new [AccountStudent] instance.
  AccountStudent({
    required this.studentId,
    required this.name,
    required this.number,
    required this.status,
  });

  String studentId;

  LocalizedText name;

  String number;

  String status;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AccountStudent &&
          other.studentId == studentId &&
          other.name == name &&
          other.number == number &&
          other.status == status;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (studentId.hashCode) +
      (name.hashCode) +
      (number.hashCode) +
      (status.hashCode);

  @override
  String toString() =>
      'AccountStudent[studentId=$studentId, name=$name, number=$number, status=$status]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'student_id'] = this.studentId;
    json[r'name'] = this.name;
    json[r'number'] = this.number;
    json[r'status'] = this.status;
    return json;
  }

  /// Returns a new [AccountStudent] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AccountStudent? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'student_id'),
            'Required key "AccountStudent[student_id]" is missing from JSON.');
        assert(json[r'student_id'] != null,
            'Required key "AccountStudent[student_id]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "AccountStudent[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "AccountStudent[name]" has a null value in JSON.');
        assert(json.containsKey(r'number'),
            'Required key "AccountStudent[number]" is missing from JSON.');
        assert(json[r'number'] != null,
            'Required key "AccountStudent[number]" has a null value in JSON.');
        assert(json.containsKey(r'status'),
            'Required key "AccountStudent[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "AccountStudent[status]" has a null value in JSON.');
        return true;
      }());

      return AccountStudent(
        studentId: mapValueOfType<String>(json, r'student_id')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        number: mapValueOfType<String>(json, r'number')!,
        status: mapValueOfType<String>(json, r'status')!,
      );
    }
    return null;
  }

  static List<AccountStudent> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AccountStudent>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AccountStudent.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AccountStudent> mapFromJson(dynamic json) {
    final map = <String, AccountStudent>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AccountStudent.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AccountStudent-objects as value to a dart map
  static Map<String, List<AccountStudent>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AccountStudent>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AccountStudent.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'student_id',
    'name',
    'number',
    'status',
  };
}
