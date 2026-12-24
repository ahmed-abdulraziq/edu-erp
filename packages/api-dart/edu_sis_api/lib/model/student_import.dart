//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class StudentImport {
  /// Returns a new [StudentImport] instance.
  StudentImport({
    required this.id,
    required this.fileName,
    required this.status,
    required this.yearCode,
    required this.createdAt,
    required this.completedAt,
    required this.total,
    required this.ready,
    required this.warnings,
    required this.errors,
    required this.skipped,
    this.columns = const [],
    this.mapping = const [],
    this.missingFields = const [],
    required this.errorIssues,
    required this.warningIssues,
    this.issues = const [],
    this.missingSections = const [],
  });

  String id;

  String fileName;

  String status;

  String yearCode;

  DateTime createdAt;

  DateTime? completedAt;

  int total;

  int ready;

  int warnings;

  int errors;

  int skipped;

  List<String> columns;

  List<ImportColumn> mapping;

  List<String> missingFields;

  int errorIssues;

  int warningIssues;

  List<ImportIssueItem> issues;

  List<MissingSection> missingSections;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StudentImport &&
          other.id == id &&
          other.fileName == fileName &&
          other.status == status &&
          other.yearCode == yearCode &&
          other.createdAt == createdAt &&
          other.completedAt == completedAt &&
          other.total == total &&
          other.ready == ready &&
          other.warnings == warnings &&
          other.errors == errors &&
          other.skipped == skipped &&
          _deepEquality.equals(other.columns, columns) &&
          _deepEquality.equals(other.mapping, mapping) &&
          _deepEquality.equals(other.missingFields, missingFields) &&
          other.errorIssues == errorIssues &&
          other.warningIssues == warningIssues &&
          _deepEquality.equals(other.issues, issues) &&
          _deepEquality.equals(other.missingSections, missingSections);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (fileName.hashCode) +
      (status.hashCode) +
      (yearCode.hashCode) +
      (createdAt.hashCode) +
      (completedAt == null ? 0 : completedAt!.hashCode) +
      (total.hashCode) +
      (ready.hashCode) +
      (warnings.hashCode) +
      (errors.hashCode) +
      (skipped.hashCode) +
      (columns.hashCode) +
      (mapping.hashCode) +
      (missingFields.hashCode) +
      (errorIssues.hashCode) +
      (warningIssues.hashCode) +
      (issues.hashCode) +
      (missingSections.hashCode);

  @override
  String toString() =>
      'StudentImport[id=$id, fileName=$fileName, status=$status, yearCode=$yearCode, createdAt=$createdAt, completedAt=$completedAt, total=$total, ready=$ready, warnings=$warnings, errors=$errors, skipped=$skipped, columns=$columns, mapping=$mapping, missingFields=$missingFields, errorIssues=$errorIssues, warningIssues=$warningIssues, issues=$issues, missingSections=$missingSections]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'file_name'] = this.fileName;
    json[r'status'] = this.status;
    json[r'year_code'] = this.yearCode;
    json[r'created_at'] = this.createdAt.toUtc().toIso8601String();
    if (this.completedAt != null) {
      json[r'completed_at'] = this.completedAt!.toUtc().toIso8601String();
    } else {
      json[r'completed_at'] = null;
    }
    json[r'total'] = this.total;
    json[r'ready'] = this.ready;
    json[r'warnings'] = this.warnings;
    json[r'errors'] = this.errors;
    json[r'skipped'] = this.skipped;
    json[r'columns'] = this.columns;
    json[r'mapping'] = this.mapping;
    json[r'missing_fields'] = this.missingFields;
    json[r'error_issues'] = this.errorIssues;
    json[r'warning_issues'] = this.warningIssues;
    json[r'issues'] = this.issues;
    json[r'missing_sections'] = this.missingSections;
    return json;
  }

  /// Returns a new [StudentImport] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static StudentImport? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "StudentImport[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "StudentImport[id]" has a null value in JSON.');
        assert(json.containsKey(r'file_name'),
            'Required key "StudentImport[file_name]" is missing from JSON.');
        assert(json[r'file_name'] != null,
            'Required key "StudentImport[file_name]" has a null value in JSON.');
        assert(json.containsKey(r'status'),
            'Required key "StudentImport[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "StudentImport[status]" has a null value in JSON.');
        assert(json.containsKey(r'year_code'),
            'Required key "StudentImport[year_code]" is missing from JSON.');
        assert(json[r'year_code'] != null,
            'Required key "StudentImport[year_code]" has a null value in JSON.');
        assert(json.containsKey(r'created_at'),
            'Required key "StudentImport[created_at]" is missing from JSON.');
        assert(json[r'created_at'] != null,
            'Required key "StudentImport[created_at]" has a null value in JSON.');
        assert(json.containsKey(r'completed_at'),
            'Required key "StudentImport[completed_at]" is missing from JSON.');
        assert(json.containsKey(r'total'),
            'Required key "StudentImport[total]" is missing from JSON.');
        assert(json[r'total'] != null,
            'Required key "StudentImport[total]" has a null value in JSON.');
        assert(json.containsKey(r'ready'),
            'Required key "StudentImport[ready]" is missing from JSON.');
        assert(json[r'ready'] != null,
            'Required key "StudentImport[ready]" has a null value in JSON.');
        assert(json.containsKey(r'warnings'),
            'Required key "StudentImport[warnings]" is missing from JSON.');
        assert(json[r'warnings'] != null,
            'Required key "StudentImport[warnings]" has a null value in JSON.');
        assert(json.containsKey(r'errors'),
            'Required key "StudentImport[errors]" is missing from JSON.');
        assert(json[r'errors'] != null,
            'Required key "StudentImport[errors]" has a null value in JSON.');
        assert(json.containsKey(r'skipped'),
            'Required key "StudentImport[skipped]" is missing from JSON.');
        assert(json[r'skipped'] != null,
            'Required key "StudentImport[skipped]" has a null value in JSON.');
        assert(json.containsKey(r'columns'),
            'Required key "StudentImport[columns]" is missing from JSON.');
        assert(json[r'columns'] != null,
            'Required key "StudentImport[columns]" has a null value in JSON.');
        assert(json.containsKey(r'mapping'),
            'Required key "StudentImport[mapping]" is missing from JSON.');
        assert(json[r'mapping'] != null,
            'Required key "StudentImport[mapping]" has a null value in JSON.');
        assert(json.containsKey(r'missing_fields'),
            'Required key "StudentImport[missing_fields]" is missing from JSON.');
        assert(json[r'missing_fields'] != null,
            'Required key "StudentImport[missing_fields]" has a null value in JSON.');
        assert(json.containsKey(r'error_issues'),
            'Required key "StudentImport[error_issues]" is missing from JSON.');
        assert(json[r'error_issues'] != null,
            'Required key "StudentImport[error_issues]" has a null value in JSON.');
        assert(json.containsKey(r'warning_issues'),
            'Required key "StudentImport[warning_issues]" is missing from JSON.');
        assert(json[r'warning_issues'] != null,
            'Required key "StudentImport[warning_issues]" has a null value in JSON.');
        assert(json.containsKey(r'issues'),
            'Required key "StudentImport[issues]" is missing from JSON.');
        assert(json[r'issues'] != null,
            'Required key "StudentImport[issues]" has a null value in JSON.');
        assert(json.containsKey(r'missing_sections'),
            'Required key "StudentImport[missing_sections]" is missing from JSON.');
        assert(json[r'missing_sections'] != null,
            'Required key "StudentImport[missing_sections]" has a null value in JSON.');
        return true;
      }());

      return StudentImport(
        id: mapValueOfType<String>(json, r'id')!,
        fileName: mapValueOfType<String>(json, r'file_name')!,
        status: mapValueOfType<String>(json, r'status')!,
        yearCode: mapValueOfType<String>(json, r'year_code')!,
        createdAt: mapDateTime(json, r'created_at', r'')!,
        completedAt: mapDateTime(json, r'completed_at', r''),
        total: mapValueOfType<int>(json, r'total')!,
        ready: mapValueOfType<int>(json, r'ready')!,
        warnings: mapValueOfType<int>(json, r'warnings')!,
        errors: mapValueOfType<int>(json, r'errors')!,
        skipped: mapValueOfType<int>(json, r'skipped')!,
        columns: json[r'columns'] is Iterable
            ? (json[r'columns'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        mapping: ImportColumn.listFromJson(json[r'mapping']),
        missingFields: json[r'missing_fields'] is Iterable
            ? (json[r'missing_fields'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        errorIssues: mapValueOfType<int>(json, r'error_issues')!,
        warningIssues: mapValueOfType<int>(json, r'warning_issues')!,
        issues: ImportIssueItem.listFromJson(json[r'issues']),
        missingSections: MissingSection.listFromJson(json[r'missing_sections']),
      );
    }
    return null;
  }

  static List<StudentImport> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <StudentImport>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = StudentImport.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, StudentImport> mapFromJson(dynamic json) {
    final map = <String, StudentImport>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = StudentImport.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of StudentImport-objects as value to a dart map
  static Map<String, List<StudentImport>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<StudentImport>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = StudentImport.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'file_name',
    'status',
    'year_code',
    'created_at',
    'completed_at',
    'total',
    'ready',
    'warnings',
    'errors',
    'skipped',
    'columns',
    'mapping',
    'missing_fields',
    'error_issues',
    'warning_issues',
    'issues',
    'missing_sections',
  };
}
