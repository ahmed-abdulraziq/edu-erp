//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CopyTemplateRequest {
  /// Returns a new [CopyTemplateRequest] instance.
  CopyTemplateRequest({
    this.gradeIds = const [],
    this.termIds = const [],
  });

  List<String>? gradeIds;

  List<String>? termIds;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CopyTemplateRequest &&
          _deepEquality.equals(other.gradeIds, gradeIds) &&
          _deepEquality.equals(other.termIds, termIds);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (gradeIds == null ? 0 : gradeIds!.hashCode) +
      (termIds == null ? 0 : termIds!.hashCode);

  @override
  String toString() =>
      'CopyTemplateRequest[gradeIds=$gradeIds, termIds=$termIds]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.gradeIds != null) {
      json[r'grade_ids'] = this.gradeIds;
    } else {
      json[r'grade_ids'] = null;
    }
    if (this.termIds != null) {
      json[r'term_ids'] = this.termIds;
    } else {
      json[r'term_ids'] = null;
    }
    return json;
  }

  /// Returns a new [CopyTemplateRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CopyTemplateRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'grade_ids'),
            'Required key "CopyTemplateRequest[grade_ids]" is missing from JSON.');
        assert(json.containsKey(r'term_ids'),
            'Required key "CopyTemplateRequest[term_ids]" is missing from JSON.');
        return true;
      }());

      return CopyTemplateRequest(
        gradeIds: json[r'grade_ids'] is Iterable
            ? (json[r'grade_ids'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        termIds: json[r'term_ids'] is Iterable
            ? (json[r'term_ids'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
      );
    }
    return null;
  }

  static List<CopyTemplateRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CopyTemplateRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CopyTemplateRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CopyTemplateRequest> mapFromJson(dynamic json) {
    final map = <String, CopyTemplateRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CopyTemplateRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CopyTemplateRequest-objects as value to a dart map
  static Map<String, List<CopyTemplateRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CopyTemplateRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CopyTemplateRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'grade_ids',
    'term_ids',
  };
}
