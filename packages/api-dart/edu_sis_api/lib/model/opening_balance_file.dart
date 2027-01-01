//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class OpeningBalanceFile {
  /// Returns a new [OpeningBalanceFile] instance.
  OpeningBalanceFile({
    required this.fileName,
    required this.rows,
    required this.skipped,
    required this.guardians,
    required this.total,
    this.issues = const [],
    this.ready = const [],
    required this.issued,
  });

  String fileName;

  int rows;

  int skipped;

  int guardians;

  double total;

  List<OpeningBalanceIssue> issues;

  List<OpeningBalanceRow> ready;

  int? issued;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OpeningBalanceFile &&
          other.fileName == fileName &&
          other.rows == rows &&
          other.skipped == skipped &&
          other.guardians == guardians &&
          other.total == total &&
          _deepEquality.equals(other.issues, issues) &&
          _deepEquality.equals(other.ready, ready) &&
          other.issued == issued;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (fileName.hashCode) +
      (rows.hashCode) +
      (skipped.hashCode) +
      (guardians.hashCode) +
      (total.hashCode) +
      (issues.hashCode) +
      (ready.hashCode) +
      (issued == null ? 0 : issued!.hashCode);

  @override
  String toString() =>
      'OpeningBalanceFile[fileName=$fileName, rows=$rows, skipped=$skipped, guardians=$guardians, total=$total, issues=$issues, ready=$ready, issued=$issued]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'file_name'] = this.fileName;
    json[r'rows'] = this.rows;
    json[r'skipped'] = this.skipped;
    json[r'guardians'] = this.guardians;
    json[r'total'] = this.total;
    json[r'issues'] = this.issues;
    json[r'ready'] = this.ready;
    if (this.issued != null) {
      json[r'issued'] = this.issued;
    } else {
      json[r'issued'] = null;
    }
    return json;
  }

  /// Returns a new [OpeningBalanceFile] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static OpeningBalanceFile? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'file_name'),
            'Required key "OpeningBalanceFile[file_name]" is missing from JSON.');
        assert(json[r'file_name'] != null,
            'Required key "OpeningBalanceFile[file_name]" has a null value in JSON.');
        assert(json.containsKey(r'rows'),
            'Required key "OpeningBalanceFile[rows]" is missing from JSON.');
        assert(json[r'rows'] != null,
            'Required key "OpeningBalanceFile[rows]" has a null value in JSON.');
        assert(json.containsKey(r'skipped'),
            'Required key "OpeningBalanceFile[skipped]" is missing from JSON.');
        assert(json[r'skipped'] != null,
            'Required key "OpeningBalanceFile[skipped]" has a null value in JSON.');
        assert(json.containsKey(r'guardians'),
            'Required key "OpeningBalanceFile[guardians]" is missing from JSON.');
        assert(json[r'guardians'] != null,
            'Required key "OpeningBalanceFile[guardians]" has a null value in JSON.');
        assert(json.containsKey(r'total'),
            'Required key "OpeningBalanceFile[total]" is missing from JSON.');
        assert(json[r'total'] != null,
            'Required key "OpeningBalanceFile[total]" has a null value in JSON.');
        assert(json.containsKey(r'issues'),
            'Required key "OpeningBalanceFile[issues]" is missing from JSON.');
        assert(json[r'issues'] != null,
            'Required key "OpeningBalanceFile[issues]" has a null value in JSON.');
        assert(json.containsKey(r'ready'),
            'Required key "OpeningBalanceFile[ready]" is missing from JSON.');
        assert(json[r'ready'] != null,
            'Required key "OpeningBalanceFile[ready]" has a null value in JSON.');
        assert(json.containsKey(r'issued'),
            'Required key "OpeningBalanceFile[issued]" is missing from JSON.');
        return true;
      }());

      return OpeningBalanceFile(
        fileName: mapValueOfType<String>(json, r'file_name')!,
        rows: mapValueOfType<int>(json, r'rows')!,
        skipped: mapValueOfType<int>(json, r'skipped')!,
        guardians: mapValueOfType<int>(json, r'guardians')!,
        total: mapValueOfType<double>(json, r'total')!,
        issues: OpeningBalanceIssue.listFromJson(json[r'issues']),
        ready: OpeningBalanceRow.listFromJson(json[r'ready']),
        issued: mapValueOfType<int>(json, r'issued'),
      );
    }
    return null;
  }

  static List<OpeningBalanceFile> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <OpeningBalanceFile>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = OpeningBalanceFile.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, OpeningBalanceFile> mapFromJson(dynamic json) {
    final map = <String, OpeningBalanceFile>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = OpeningBalanceFile.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of OpeningBalanceFile-objects as value to a dart map
  static Map<String, List<OpeningBalanceFile>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<OpeningBalanceFile>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = OpeningBalanceFile.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'file_name',
    'rows',
    'skipped',
    'guardians',
    'total',
    'issues',
    'ready',
    'issued',
  };
}
