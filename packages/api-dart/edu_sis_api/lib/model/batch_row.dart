//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class BatchRow {
  /// Returns a new [BatchRow] instance.
  BatchRow({
    required this.id,
    required this.kind,
    required this.coursework,
    required this.grade,
    required this.sectionCode,
    required this.termCode,
    required this.status,
    required this.total,
    required this.done,
    required this.skipped,
    required this.createdAt,
    required this.canDownload,
    this.skippedStudents = const [],
  });

  String id;

  String kind;

  bool coursework;

  LocalizedText grade;

  String? sectionCode;

  String? termCode;

  String status;

  int total;

  int done;

  int skipped;

  DateTime createdAt;

  bool canDownload;

  List<SkippedStudent> skippedStudents;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BatchRow &&
          other.id == id &&
          other.kind == kind &&
          other.coursework == coursework &&
          other.grade == grade &&
          other.sectionCode == sectionCode &&
          other.termCode == termCode &&
          other.status == status &&
          other.total == total &&
          other.done == done &&
          other.skipped == skipped &&
          other.createdAt == createdAt &&
          other.canDownload == canDownload &&
          _deepEquality.equals(other.skippedStudents, skippedStudents);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (kind.hashCode) +
      (coursework.hashCode) +
      (grade.hashCode) +
      (sectionCode == null ? 0 : sectionCode!.hashCode) +
      (termCode == null ? 0 : termCode!.hashCode) +
      (status.hashCode) +
      (total.hashCode) +
      (done.hashCode) +
      (skipped.hashCode) +
      (createdAt.hashCode) +
      (canDownload.hashCode) +
      (skippedStudents.hashCode);

  @override
  String toString() =>
      'BatchRow[id=$id, kind=$kind, coursework=$coursework, grade=$grade, sectionCode=$sectionCode, termCode=$termCode, status=$status, total=$total, done=$done, skipped=$skipped, createdAt=$createdAt, canDownload=$canDownload, skippedStudents=$skippedStudents]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'kind'] = this.kind;
    json[r'coursework'] = this.coursework;
    json[r'grade'] = this.grade;
    if (this.sectionCode != null) {
      json[r'section_code'] = this.sectionCode;
    } else {
      json[r'section_code'] = null;
    }
    if (this.termCode != null) {
      json[r'term_code'] = this.termCode;
    } else {
      json[r'term_code'] = null;
    }
    json[r'status'] = this.status;
    json[r'total'] = this.total;
    json[r'done'] = this.done;
    json[r'skipped'] = this.skipped;
    json[r'created_at'] = this.createdAt.toUtc().toIso8601String();
    json[r'can_download'] = this.canDownload;
    json[r'skipped_students'] = this.skippedStudents;
    return json;
  }

  /// Returns a new [BatchRow] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static BatchRow? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "BatchRow[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "BatchRow[id]" has a null value in JSON.');
        assert(json.containsKey(r'kind'),
            'Required key "BatchRow[kind]" is missing from JSON.');
        assert(json[r'kind'] != null,
            'Required key "BatchRow[kind]" has a null value in JSON.');
        assert(json.containsKey(r'coursework'),
            'Required key "BatchRow[coursework]" is missing from JSON.');
        assert(json[r'coursework'] != null,
            'Required key "BatchRow[coursework]" has a null value in JSON.');
        assert(json.containsKey(r'grade'),
            'Required key "BatchRow[grade]" is missing from JSON.');
        assert(json[r'grade'] != null,
            'Required key "BatchRow[grade]" has a null value in JSON.');
        assert(json.containsKey(r'section_code'),
            'Required key "BatchRow[section_code]" is missing from JSON.');
        assert(json.containsKey(r'term_code'),
            'Required key "BatchRow[term_code]" is missing from JSON.');
        assert(json.containsKey(r'status'),
            'Required key "BatchRow[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "BatchRow[status]" has a null value in JSON.');
        assert(json.containsKey(r'total'),
            'Required key "BatchRow[total]" is missing from JSON.');
        assert(json[r'total'] != null,
            'Required key "BatchRow[total]" has a null value in JSON.');
        assert(json.containsKey(r'done'),
            'Required key "BatchRow[done]" is missing from JSON.');
        assert(json[r'done'] != null,
            'Required key "BatchRow[done]" has a null value in JSON.');
        assert(json.containsKey(r'skipped'),
            'Required key "BatchRow[skipped]" is missing from JSON.');
        assert(json[r'skipped'] != null,
            'Required key "BatchRow[skipped]" has a null value in JSON.');
        assert(json.containsKey(r'created_at'),
            'Required key "BatchRow[created_at]" is missing from JSON.');
        assert(json[r'created_at'] != null,
            'Required key "BatchRow[created_at]" has a null value in JSON.');
        assert(json.containsKey(r'can_download'),
            'Required key "BatchRow[can_download]" is missing from JSON.');
        assert(json[r'can_download'] != null,
            'Required key "BatchRow[can_download]" has a null value in JSON.');
        assert(json.containsKey(r'skipped_students'),
            'Required key "BatchRow[skipped_students]" is missing from JSON.');
        assert(json[r'skipped_students'] != null,
            'Required key "BatchRow[skipped_students]" has a null value in JSON.');
        return true;
      }());

      return BatchRow(
        id: mapValueOfType<String>(json, r'id')!,
        kind: mapValueOfType<String>(json, r'kind')!,
        coursework: mapValueOfType<bool>(json, r'coursework')!,
        grade: LocalizedText.fromJson(json[r'grade'])!,
        sectionCode: mapValueOfType<String>(json, r'section_code'),
        termCode: mapValueOfType<String>(json, r'term_code'),
        status: mapValueOfType<String>(json, r'status')!,
        total: mapValueOfType<int>(json, r'total')!,
        done: mapValueOfType<int>(json, r'done')!,
        skipped: mapValueOfType<int>(json, r'skipped')!,
        createdAt: mapDateTime(json, r'created_at', r'')!,
        canDownload: mapValueOfType<bool>(json, r'can_download')!,
        skippedStudents: SkippedStudent.listFromJson(json[r'skipped_students']),
      );
    }
    return null;
  }

  static List<BatchRow> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <BatchRow>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = BatchRow.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, BatchRow> mapFromJson(dynamic json) {
    final map = <String, BatchRow>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = BatchRow.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of BatchRow-objects as value to a dart map
  static Map<String, List<BatchRow>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<BatchRow>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = BatchRow.listFromJson(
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
    'kind',
    'coursework',
    'grade',
    'section_code',
    'term_code',
    'status',
    'total',
    'done',
    'skipped',
    'created_at',
    'can_download',
    'skipped_students',
  };
}
