//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ImportIssueItem {
  /// Returns a new [ImportIssueItem] instance.
  ImportIssueItem({
    required this.row,
    required this.student,
    required this.severity,
    required this.field,
    required this.code,
    required this.message,
    required this.fix,
  });

  int row;

  String? student;

  String severity;

  String? field;

  String code;

  LocalizedText message;

  LocalizedText fix;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ImportIssueItem &&
          other.row == row &&
          other.student == student &&
          other.severity == severity &&
          other.field == field &&
          other.code == code &&
          other.message == message &&
          other.fix == fix;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (row.hashCode) +
      (student == null ? 0 : student!.hashCode) +
      (severity.hashCode) +
      (field == null ? 0 : field!.hashCode) +
      (code.hashCode) +
      (message.hashCode) +
      (fix.hashCode);

  @override
  String toString() =>
      'ImportIssueItem[row=$row, student=$student, severity=$severity, field=$field, code=$code, message=$message, fix=$fix]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'row'] = this.row;
    if (this.student != null) {
      json[r'student'] = this.student;
    } else {
      json[r'student'] = null;
    }
    json[r'severity'] = this.severity;
    if (this.field != null) {
      json[r'field'] = this.field;
    } else {
      json[r'field'] = null;
    }
    json[r'code'] = this.code;
    json[r'message'] = this.message;
    json[r'fix'] = this.fix;
    return json;
  }

  /// Returns a new [ImportIssueItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ImportIssueItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'row'),
            'Required key "ImportIssueItem[row]" is missing from JSON.');
        assert(json[r'row'] != null,
            'Required key "ImportIssueItem[row]" has a null value in JSON.');
        assert(json.containsKey(r'student'),
            'Required key "ImportIssueItem[student]" is missing from JSON.');
        assert(json.containsKey(r'severity'),
            'Required key "ImportIssueItem[severity]" is missing from JSON.');
        assert(json[r'severity'] != null,
            'Required key "ImportIssueItem[severity]" has a null value in JSON.');
        assert(json.containsKey(r'field'),
            'Required key "ImportIssueItem[field]" is missing from JSON.');
        assert(json.containsKey(r'code'),
            'Required key "ImportIssueItem[code]" is missing from JSON.');
        assert(json[r'code'] != null,
            'Required key "ImportIssueItem[code]" has a null value in JSON.');
        assert(json.containsKey(r'message'),
            'Required key "ImportIssueItem[message]" is missing from JSON.');
        assert(json[r'message'] != null,
            'Required key "ImportIssueItem[message]" has a null value in JSON.');
        assert(json.containsKey(r'fix'),
            'Required key "ImportIssueItem[fix]" is missing from JSON.');
        assert(json[r'fix'] != null,
            'Required key "ImportIssueItem[fix]" has a null value in JSON.');
        return true;
      }());

      return ImportIssueItem(
        row: mapValueOfType<int>(json, r'row')!,
        student: mapValueOfType<String>(json, r'student'),
        severity: mapValueOfType<String>(json, r'severity')!,
        field: mapValueOfType<String>(json, r'field'),
        code: mapValueOfType<String>(json, r'code')!,
        message: LocalizedText.fromJson(json[r'message'])!,
        fix: LocalizedText.fromJson(json[r'fix'])!,
      );
    }
    return null;
  }

  static List<ImportIssueItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ImportIssueItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ImportIssueItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ImportIssueItem> mapFromJson(dynamic json) {
    final map = <String, ImportIssueItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ImportIssueItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ImportIssueItem-objects as value to a dart map
  static Map<String, List<ImportIssueItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ImportIssueItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ImportIssueItem.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'row',
    'student',
    'severity',
    'field',
    'code',
    'message',
    'fix',
  };
}
