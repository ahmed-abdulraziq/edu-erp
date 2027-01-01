//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PublishedResult {
  /// Returns a new [PublishedResult] instance.
  PublishedResult({
    required this.releaseId,
    required this.academicYear,
    required this.term,
    required this.publishedAt,
    required this.corrected,
    required this.result,
  });

  String releaseId;

  String academicYear;

  TermRef term;

  DateTime publishedAt;

  bool corrected;

  ResultDetail result;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PublishedResult &&
          other.releaseId == releaseId &&
          other.academicYear == academicYear &&
          other.term == term &&
          other.publishedAt == publishedAt &&
          other.corrected == corrected &&
          other.result == result;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (releaseId.hashCode) +
      (academicYear.hashCode) +
      (term.hashCode) +
      (publishedAt.hashCode) +
      (corrected.hashCode) +
      (result.hashCode);

  @override
  String toString() =>
      'PublishedResult[releaseId=$releaseId, academicYear=$academicYear, term=$term, publishedAt=$publishedAt, corrected=$corrected, result=$result]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'release_id'] = this.releaseId;
    json[r'academic_year'] = this.academicYear;
    json[r'term'] = this.term;
    json[r'published_at'] = this.publishedAt.toUtc().toIso8601String();
    json[r'corrected'] = this.corrected;
    json[r'result'] = this.result;
    return json;
  }

  /// Returns a new [PublishedResult] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PublishedResult? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'release_id'),
            'Required key "PublishedResult[release_id]" is missing from JSON.');
        assert(json[r'release_id'] != null,
            'Required key "PublishedResult[release_id]" has a null value in JSON.');
        assert(json.containsKey(r'academic_year'),
            'Required key "PublishedResult[academic_year]" is missing from JSON.');
        assert(json[r'academic_year'] != null,
            'Required key "PublishedResult[academic_year]" has a null value in JSON.');
        assert(json.containsKey(r'term'),
            'Required key "PublishedResult[term]" is missing from JSON.');
        assert(json[r'term'] != null,
            'Required key "PublishedResult[term]" has a null value in JSON.');
        assert(json.containsKey(r'published_at'),
            'Required key "PublishedResult[published_at]" is missing from JSON.');
        assert(json[r'published_at'] != null,
            'Required key "PublishedResult[published_at]" has a null value in JSON.');
        assert(json.containsKey(r'corrected'),
            'Required key "PublishedResult[corrected]" is missing from JSON.');
        assert(json[r'corrected'] != null,
            'Required key "PublishedResult[corrected]" has a null value in JSON.');
        assert(json.containsKey(r'result'),
            'Required key "PublishedResult[result]" is missing from JSON.');
        assert(json[r'result'] != null,
            'Required key "PublishedResult[result]" has a null value in JSON.');
        return true;
      }());

      return PublishedResult(
        releaseId: mapValueOfType<String>(json, r'release_id')!,
        academicYear: mapValueOfType<String>(json, r'academic_year')!,
        term: TermRef.fromJson(json[r'term'])!,
        publishedAt: mapDateTime(json, r'published_at', r'')!,
        corrected: mapValueOfType<bool>(json, r'corrected')!,
        result: ResultDetail.fromJson(json[r'result'])!,
      );
    }
    return null;
  }

  static List<PublishedResult> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PublishedResult>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PublishedResult.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PublishedResult> mapFromJson(dynamic json) {
    final map = <String, PublishedResult>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PublishedResult.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PublishedResult-objects as value to a dart map
  static Map<String, List<PublishedResult>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PublishedResult>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PublishedResult.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'release_id',
    'academic_year',
    'term',
    'published_at',
    'corrected',
    'result',
  };
}
