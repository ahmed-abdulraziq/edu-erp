//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class StudentImportItem {
  /// Returns a new [StudentImportItem] instance.
  StudentImportItem({
    required this.id,
    required this.fileName,
    required this.status,
    required this.createdAt,
    required this.completedAt,
    required this.total,
    required this.imported,
    required this.errors,
  });

  String id;

  String fileName;

  String status;

  DateTime createdAt;

  DateTime? completedAt;

  int total;

  int imported;

  int errors;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StudentImportItem &&
          other.id == id &&
          other.fileName == fileName &&
          other.status == status &&
          other.createdAt == createdAt &&
          other.completedAt == completedAt &&
          other.total == total &&
          other.imported == imported &&
          other.errors == errors;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (fileName.hashCode) +
      (status.hashCode) +
      (createdAt.hashCode) +
      (completedAt == null ? 0 : completedAt!.hashCode) +
      (total.hashCode) +
      (imported.hashCode) +
      (errors.hashCode);

  @override
  String toString() =>
      'StudentImportItem[id=$id, fileName=$fileName, status=$status, createdAt=$createdAt, completedAt=$completedAt, total=$total, imported=$imported, errors=$errors]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'file_name'] = this.fileName;
    json[r'status'] = this.status;
    json[r'created_at'] = this.createdAt.toUtc().toIso8601String();
    if (this.completedAt != null) {
      json[r'completed_at'] = this.completedAt!.toUtc().toIso8601String();
    } else {
      json[r'completed_at'] = null;
    }
    json[r'total'] = this.total;
    json[r'imported'] = this.imported;
    json[r'errors'] = this.errors;
    return json;
  }

  /// Returns a new [StudentImportItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static StudentImportItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "StudentImportItem[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "StudentImportItem[id]" has a null value in JSON.');
        assert(json.containsKey(r'file_name'),
            'Required key "StudentImportItem[file_name]" is missing from JSON.');
        assert(json[r'file_name'] != null,
            'Required key "StudentImportItem[file_name]" has a null value in JSON.');
        assert(json.containsKey(r'status'),
            'Required key "StudentImportItem[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "StudentImportItem[status]" has a null value in JSON.');
        assert(json.containsKey(r'created_at'),
            'Required key "StudentImportItem[created_at]" is missing from JSON.');
        assert(json[r'created_at'] != null,
            'Required key "StudentImportItem[created_at]" has a null value in JSON.');
        assert(json.containsKey(r'completed_at'),
            'Required key "StudentImportItem[completed_at]" is missing from JSON.');
        assert(json.containsKey(r'total'),
            'Required key "StudentImportItem[total]" is missing from JSON.');
        assert(json[r'total'] != null,
            'Required key "StudentImportItem[total]" has a null value in JSON.');
        assert(json.containsKey(r'imported'),
            'Required key "StudentImportItem[imported]" is missing from JSON.');
        assert(json[r'imported'] != null,
            'Required key "StudentImportItem[imported]" has a null value in JSON.');
        assert(json.containsKey(r'errors'),
            'Required key "StudentImportItem[errors]" is missing from JSON.');
        assert(json[r'errors'] != null,
            'Required key "StudentImportItem[errors]" has a null value in JSON.');
        return true;
      }());

      return StudentImportItem(
        id: mapValueOfType<String>(json, r'id')!,
        fileName: mapValueOfType<String>(json, r'file_name')!,
        status: mapValueOfType<String>(json, r'status')!,
        createdAt: mapDateTime(json, r'created_at', r'')!,
        completedAt: mapDateTime(json, r'completed_at', r''),
        total: mapValueOfType<int>(json, r'total')!,
        imported: mapValueOfType<int>(json, r'imported')!,
        errors: mapValueOfType<int>(json, r'errors')!,
      );
    }
    return null;
  }

  static List<StudentImportItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <StudentImportItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = StudentImportItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, StudentImportItem> mapFromJson(dynamic json) {
    final map = <String, StudentImportItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = StudentImportItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of StudentImportItem-objects as value to a dart map
  static Map<String, List<StudentImportItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<StudentImportItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = StudentImportItem.listFromJson(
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
    'created_at',
    'completed_at',
    'total',
    'imported',
    'errors',
  };
}
