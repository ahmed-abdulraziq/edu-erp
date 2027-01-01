//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SchoolExportInfo {
  /// Returns a new [SchoolExportInfo] instance.
  SchoolExportInfo({
    required this.id,
    required this.status,
    required this.requestedAt,
    required this.finishedAt,
    required this.expiresAt,
    required this.rows,
    required this.files,
    this.parts = const [],
  });

  String id;

  String status;

  DateTime requestedAt;

  DateTime? finishedAt;

  DateTime? expiresAt;

  int? rows;

  int? files;

  List<ExportPartInfo> parts;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SchoolExportInfo &&
          other.id == id &&
          other.status == status &&
          other.requestedAt == requestedAt &&
          other.finishedAt == finishedAt &&
          other.expiresAt == expiresAt &&
          other.rows == rows &&
          other.files == files &&
          _deepEquality.equals(other.parts, parts);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (status.hashCode) +
      (requestedAt.hashCode) +
      (finishedAt == null ? 0 : finishedAt!.hashCode) +
      (expiresAt == null ? 0 : expiresAt!.hashCode) +
      (rows == null ? 0 : rows!.hashCode) +
      (files == null ? 0 : files!.hashCode) +
      (parts.hashCode);

  @override
  String toString() =>
      'SchoolExportInfo[id=$id, status=$status, requestedAt=$requestedAt, finishedAt=$finishedAt, expiresAt=$expiresAt, rows=$rows, files=$files, parts=$parts]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'status'] = this.status;
    json[r'requested_at'] = this.requestedAt.toUtc().toIso8601String();
    if (this.finishedAt != null) {
      json[r'finished_at'] = this.finishedAt!.toUtc().toIso8601String();
    } else {
      json[r'finished_at'] = null;
    }
    if (this.expiresAt != null) {
      json[r'expires_at'] = this.expiresAt!.toUtc().toIso8601String();
    } else {
      json[r'expires_at'] = null;
    }
    if (this.rows != null) {
      json[r'rows'] = this.rows;
    } else {
      json[r'rows'] = null;
    }
    if (this.files != null) {
      json[r'files'] = this.files;
    } else {
      json[r'files'] = null;
    }
    json[r'parts'] = this.parts;
    return json;
  }

  /// Returns a new [SchoolExportInfo] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SchoolExportInfo? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "SchoolExportInfo[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "SchoolExportInfo[id]" has a null value in JSON.');
        assert(json.containsKey(r'status'),
            'Required key "SchoolExportInfo[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "SchoolExportInfo[status]" has a null value in JSON.');
        assert(json.containsKey(r'requested_at'),
            'Required key "SchoolExportInfo[requested_at]" is missing from JSON.');
        assert(json[r'requested_at'] != null,
            'Required key "SchoolExportInfo[requested_at]" has a null value in JSON.');
        assert(json.containsKey(r'finished_at'),
            'Required key "SchoolExportInfo[finished_at]" is missing from JSON.');
        assert(json.containsKey(r'expires_at'),
            'Required key "SchoolExportInfo[expires_at]" is missing from JSON.');
        assert(json.containsKey(r'rows'),
            'Required key "SchoolExportInfo[rows]" is missing from JSON.');
        assert(json.containsKey(r'files'),
            'Required key "SchoolExportInfo[files]" is missing from JSON.');
        assert(json.containsKey(r'parts'),
            'Required key "SchoolExportInfo[parts]" is missing from JSON.');
        assert(json[r'parts'] != null,
            'Required key "SchoolExportInfo[parts]" has a null value in JSON.');
        return true;
      }());

      return SchoolExportInfo(
        id: mapValueOfType<String>(json, r'id')!,
        status: mapValueOfType<String>(json, r'status')!,
        requestedAt: mapDateTime(json, r'requested_at', r'')!,
        finishedAt: mapDateTime(json, r'finished_at', r''),
        expiresAt: mapDateTime(json, r'expires_at', r''),
        rows: mapValueOfType<int>(json, r'rows'),
        files: mapValueOfType<int>(json, r'files'),
        parts: ExportPartInfo.listFromJson(json[r'parts']),
      );
    }
    return null;
  }

  static List<SchoolExportInfo> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SchoolExportInfo>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SchoolExportInfo.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SchoolExportInfo> mapFromJson(dynamic json) {
    final map = <String, SchoolExportInfo>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SchoolExportInfo.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SchoolExportInfo-objects as value to a dart map
  static Map<String, List<SchoolExportInfo>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SchoolExportInfo>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SchoolExportInfo.listFromJson(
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
    'status',
    'requested_at',
    'finished_at',
    'expires_at',
    'rows',
    'files',
    'parts',
  };
}
