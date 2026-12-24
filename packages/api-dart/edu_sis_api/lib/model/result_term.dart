//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ResultTerm {
  /// Returns a new [ResultTerm] instance.
  ResultTerm({
    required this.termId,
    required this.termCode,
    required this.mark,
    required this.grade,
    required this.absence,
    required this.firstMark,
  });

  String termId;

  String termCode;

  int? mark;

  String? grade;

  String? absence;

  int? firstMark;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResultTerm &&
          other.termId == termId &&
          other.termCode == termCode &&
          other.mark == mark &&
          other.grade == grade &&
          other.absence == absence &&
          other.firstMark == firstMark;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (termId.hashCode) +
      (termCode.hashCode) +
      (mark == null ? 0 : mark!.hashCode) +
      (grade == null ? 0 : grade!.hashCode) +
      (absence == null ? 0 : absence!.hashCode) +
      (firstMark == null ? 0 : firstMark!.hashCode);

  @override
  String toString() =>
      'ResultTerm[termId=$termId, termCode=$termCode, mark=$mark, grade=$grade, absence=$absence, firstMark=$firstMark]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'term_id'] = this.termId;
    json[r'term_code'] = this.termCode;
    if (this.mark != null) {
      json[r'mark'] = this.mark;
    } else {
      json[r'mark'] = null;
    }
    if (this.grade != null) {
      json[r'grade'] = this.grade;
    } else {
      json[r'grade'] = null;
    }
    if (this.absence != null) {
      json[r'absence'] = this.absence;
    } else {
      json[r'absence'] = null;
    }
    if (this.firstMark != null) {
      json[r'first_mark'] = this.firstMark;
    } else {
      json[r'first_mark'] = null;
    }
    return json;
  }

  /// Returns a new [ResultTerm] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ResultTerm? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'term_id'),
            'Required key "ResultTerm[term_id]" is missing from JSON.');
        assert(json[r'term_id'] != null,
            'Required key "ResultTerm[term_id]" has a null value in JSON.');
        assert(json.containsKey(r'term_code'),
            'Required key "ResultTerm[term_code]" is missing from JSON.');
        assert(json[r'term_code'] != null,
            'Required key "ResultTerm[term_code]" has a null value in JSON.');
        assert(json.containsKey(r'mark'),
            'Required key "ResultTerm[mark]" is missing from JSON.');
        assert(json.containsKey(r'grade'),
            'Required key "ResultTerm[grade]" is missing from JSON.');
        assert(json.containsKey(r'absence'),
            'Required key "ResultTerm[absence]" is missing from JSON.');
        assert(json.containsKey(r'first_mark'),
            'Required key "ResultTerm[first_mark]" is missing from JSON.');
        return true;
      }());

      return ResultTerm(
        termId: mapValueOfType<String>(json, r'term_id')!,
        termCode: mapValueOfType<String>(json, r'term_code')!,
        mark: mapValueOfType<int>(json, r'mark'),
        grade: mapValueOfType<String>(json, r'grade'),
        absence: mapValueOfType<String>(json, r'absence'),
        firstMark: mapValueOfType<int>(json, r'first_mark'),
      );
    }
    return null;
  }

  static List<ResultTerm> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ResultTerm>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ResultTerm.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ResultTerm> mapFromJson(dynamic json) {
    final map = <String, ResultTerm>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ResultTerm.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ResultTerm-objects as value to a dart map
  static Map<String, List<ResultTerm>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ResultTerm>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ResultTerm.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'term_id',
    'term_code',
    'mark',
    'grade',
    'absence',
    'first_mark',
  };
}
