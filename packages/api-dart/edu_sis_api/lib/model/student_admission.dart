//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class StudentAdmission {
  /// Returns a new [StudentAdmission] instance.
  StudentAdmission({
    required this.applicationId,
    required this.number,
    required this.submittedAt,
    this.files = const [],
  });

  String applicationId;

  String number;

  DateTime submittedAt;

  List<ApplicationFile> files;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StudentAdmission &&
          other.applicationId == applicationId &&
          other.number == number &&
          other.submittedAt == submittedAt &&
          _deepEquality.equals(other.files, files);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (applicationId.hashCode) +
      (number.hashCode) +
      (submittedAt.hashCode) +
      (files.hashCode);

  @override
  String toString() =>
      'StudentAdmission[applicationId=$applicationId, number=$number, submittedAt=$submittedAt, files=$files]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'application_id'] = this.applicationId;
    json[r'number'] = this.number;
    json[r'submitted_at'] = this.submittedAt.toUtc().toIso8601String();
    json[r'files'] = this.files;
    return json;
  }

  /// Returns a new [StudentAdmission] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static StudentAdmission? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'application_id'),
            'Required key "StudentAdmission[application_id]" is missing from JSON.');
        assert(json[r'application_id'] != null,
            'Required key "StudentAdmission[application_id]" has a null value in JSON.');
        assert(json.containsKey(r'number'),
            'Required key "StudentAdmission[number]" is missing from JSON.');
        assert(json[r'number'] != null,
            'Required key "StudentAdmission[number]" has a null value in JSON.');
        assert(json.containsKey(r'submitted_at'),
            'Required key "StudentAdmission[submitted_at]" is missing from JSON.');
        assert(json[r'submitted_at'] != null,
            'Required key "StudentAdmission[submitted_at]" has a null value in JSON.');
        assert(json.containsKey(r'files'),
            'Required key "StudentAdmission[files]" is missing from JSON.');
        assert(json[r'files'] != null,
            'Required key "StudentAdmission[files]" has a null value in JSON.');
        return true;
      }());

      return StudentAdmission(
        applicationId: mapValueOfType<String>(json, r'application_id')!,
        number: mapValueOfType<String>(json, r'number')!,
        submittedAt: mapDateTime(json, r'submitted_at', r'')!,
        files: ApplicationFile.listFromJson(json[r'files']),
      );
    }
    return null;
  }

  static List<StudentAdmission> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <StudentAdmission>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = StudentAdmission.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, StudentAdmission> mapFromJson(dynamic json) {
    final map = <String, StudentAdmission>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = StudentAdmission.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of StudentAdmission-objects as value to a dart map
  static Map<String, List<StudentAdmission>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<StudentAdmission>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = StudentAdmission.listFromJson(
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
    'submitted_at',
    'files',
  };
}
