//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class BatchRequest {
  /// Returns a new [BatchRequest] instance.
  BatchRequest({
    required this.kind,
    required this.gradeId,
    required this.sectionId,
    required this.termId,
    required this.coursework,
  });

  String? kind;

  String? gradeId;

  String? sectionId;

  String? termId;

  bool? coursework;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BatchRequest &&
          other.kind == kind &&
          other.gradeId == gradeId &&
          other.sectionId == sectionId &&
          other.termId == termId &&
          other.coursework == coursework;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (kind == null ? 0 : kind!.hashCode) +
      (gradeId == null ? 0 : gradeId!.hashCode) +
      (sectionId == null ? 0 : sectionId!.hashCode) +
      (termId == null ? 0 : termId!.hashCode) +
      (coursework == null ? 0 : coursework!.hashCode);

  @override
  String toString() =>
      'BatchRequest[kind=$kind, gradeId=$gradeId, sectionId=$sectionId, termId=$termId, coursework=$coursework]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.kind != null) {
      json[r'kind'] = this.kind;
    } else {
      json[r'kind'] = null;
    }
    if (this.gradeId != null) {
      json[r'grade_id'] = this.gradeId;
    } else {
      json[r'grade_id'] = null;
    }
    if (this.sectionId != null) {
      json[r'section_id'] = this.sectionId;
    } else {
      json[r'section_id'] = null;
    }
    if (this.termId != null) {
      json[r'term_id'] = this.termId;
    } else {
      json[r'term_id'] = null;
    }
    if (this.coursework != null) {
      json[r'coursework'] = this.coursework;
    } else {
      json[r'coursework'] = null;
    }
    return json;
  }

  /// Returns a new [BatchRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static BatchRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'kind'),
            'Required key "BatchRequest[kind]" is missing from JSON.');
        assert(json.containsKey(r'grade_id'),
            'Required key "BatchRequest[grade_id]" is missing from JSON.');
        assert(json.containsKey(r'section_id'),
            'Required key "BatchRequest[section_id]" is missing from JSON.');
        assert(json.containsKey(r'term_id'),
            'Required key "BatchRequest[term_id]" is missing from JSON.');
        assert(json.containsKey(r'coursework'),
            'Required key "BatchRequest[coursework]" is missing from JSON.');
        return true;
      }());

      return BatchRequest(
        kind: mapValueOfType<String>(json, r'kind'),
        gradeId: mapValueOfType<String>(json, r'grade_id'),
        sectionId: mapValueOfType<String>(json, r'section_id'),
        termId: mapValueOfType<String>(json, r'term_id'),
        coursework: mapValueOfType<bool>(json, r'coursework'),
      );
    }
    return null;
  }

  static List<BatchRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <BatchRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = BatchRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, BatchRequest> mapFromJson(dynamic json) {
    final map = <String, BatchRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = BatchRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of BatchRequest-objects as value to a dart map
  static Map<String, List<BatchRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<BatchRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = BatchRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'kind',
    'grade_id',
    'section_id',
    'term_id',
    'coursework',
  };
}
