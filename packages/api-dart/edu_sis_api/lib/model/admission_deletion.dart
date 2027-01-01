//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AdmissionDeletion {
  /// Returns a new [AdmissionDeletion] instance.
  AdmissionDeletion({
    required this.number,
    required this.lastStatus,
    required this.grade,
    required this.academicYear,
    required this.submittedAt,
    required this.files,
    required this.reason,
    required this.deletedAt,
  });

  String? number;

  String lastStatus;

  LocalizedText grade;

  String academicYear;

  DateTime? submittedAt;

  int files;

  String reason;

  DateTime deletedAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AdmissionDeletion &&
          other.number == number &&
          other.lastStatus == lastStatus &&
          other.grade == grade &&
          other.academicYear == academicYear &&
          other.submittedAt == submittedAt &&
          other.files == files &&
          other.reason == reason &&
          other.deletedAt == deletedAt;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (number == null ? 0 : number!.hashCode) +
      (lastStatus.hashCode) +
      (grade.hashCode) +
      (academicYear.hashCode) +
      (submittedAt == null ? 0 : submittedAt!.hashCode) +
      (files.hashCode) +
      (reason.hashCode) +
      (deletedAt.hashCode);

  @override
  String toString() =>
      'AdmissionDeletion[number=$number, lastStatus=$lastStatus, grade=$grade, academicYear=$academicYear, submittedAt=$submittedAt, files=$files, reason=$reason, deletedAt=$deletedAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.number != null) {
      json[r'number'] = this.number;
    } else {
      json[r'number'] = null;
    }
    json[r'last_status'] = this.lastStatus;
    json[r'grade'] = this.grade;
    json[r'academic_year'] = this.academicYear;
    if (this.submittedAt != null) {
      json[r'submitted_at'] = this.submittedAt!.toUtc().toIso8601String();
    } else {
      json[r'submitted_at'] = null;
    }
    json[r'files'] = this.files;
    json[r'reason'] = this.reason;
    json[r'deleted_at'] = this.deletedAt.toUtc().toIso8601String();
    return json;
  }

  /// Returns a new [AdmissionDeletion] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AdmissionDeletion? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'number'),
            'Required key "AdmissionDeletion[number]" is missing from JSON.');
        assert(json.containsKey(r'last_status'),
            'Required key "AdmissionDeletion[last_status]" is missing from JSON.');
        assert(json[r'last_status'] != null,
            'Required key "AdmissionDeletion[last_status]" has a null value in JSON.');
        assert(json.containsKey(r'grade'),
            'Required key "AdmissionDeletion[grade]" is missing from JSON.');
        assert(json[r'grade'] != null,
            'Required key "AdmissionDeletion[grade]" has a null value in JSON.');
        assert(json.containsKey(r'academic_year'),
            'Required key "AdmissionDeletion[academic_year]" is missing from JSON.');
        assert(json[r'academic_year'] != null,
            'Required key "AdmissionDeletion[academic_year]" has a null value in JSON.');
        assert(json.containsKey(r'submitted_at'),
            'Required key "AdmissionDeletion[submitted_at]" is missing from JSON.');
        assert(json.containsKey(r'files'),
            'Required key "AdmissionDeletion[files]" is missing from JSON.');
        assert(json[r'files'] != null,
            'Required key "AdmissionDeletion[files]" has a null value in JSON.');
        assert(json.containsKey(r'reason'),
            'Required key "AdmissionDeletion[reason]" is missing from JSON.');
        assert(json[r'reason'] != null,
            'Required key "AdmissionDeletion[reason]" has a null value in JSON.');
        assert(json.containsKey(r'deleted_at'),
            'Required key "AdmissionDeletion[deleted_at]" is missing from JSON.');
        assert(json[r'deleted_at'] != null,
            'Required key "AdmissionDeletion[deleted_at]" has a null value in JSON.');
        return true;
      }());

      return AdmissionDeletion(
        number: mapValueOfType<String>(json, r'number'),
        lastStatus: mapValueOfType<String>(json, r'last_status')!,
        grade: LocalizedText.fromJson(json[r'grade'])!,
        academicYear: mapValueOfType<String>(json, r'academic_year')!,
        submittedAt: mapDateTime(json, r'submitted_at', r''),
        files: mapValueOfType<int>(json, r'files')!,
        reason: mapValueOfType<String>(json, r'reason')!,
        deletedAt: mapDateTime(json, r'deleted_at', r'')!,
      );
    }
    return null;
  }

  static List<AdmissionDeletion> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AdmissionDeletion>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AdmissionDeletion.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AdmissionDeletion> mapFromJson(dynamic json) {
    final map = <String, AdmissionDeletion>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AdmissionDeletion.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AdmissionDeletion-objects as value to a dart map
  static Map<String, List<AdmissionDeletion>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AdmissionDeletion>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AdmissionDeletion.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'number',
    'last_status',
    'grade',
    'academic_year',
    'submitted_at',
    'files',
    'reason',
    'deleted_at',
  };
}
