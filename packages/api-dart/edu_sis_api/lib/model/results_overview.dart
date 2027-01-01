//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ResultsOverview {
  /// Returns a new [ResultsOverview] instance.
  ResultsOverview({
    required this.term,
    this.terms = const [],
    required this.isLastTerm,
    this.sections = const [],
  });

  TermRef term;

  List<TermRef> terms;

  bool isLastTerm;

  List<OverviewSection> sections;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResultsOverview &&
          other.term == term &&
          _deepEquality.equals(other.terms, terms) &&
          other.isLastTerm == isLastTerm &&
          _deepEquality.equals(other.sections, sections);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (term.hashCode) +
      (terms.hashCode) +
      (isLastTerm.hashCode) +
      (sections.hashCode);

  @override
  String toString() =>
      'ResultsOverview[term=$term, terms=$terms, isLastTerm=$isLastTerm, sections=$sections]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'term'] = this.term;
    json[r'terms'] = this.terms;
    json[r'is_last_term'] = this.isLastTerm;
    json[r'sections'] = this.sections;
    return json;
  }

  /// Returns a new [ResultsOverview] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ResultsOverview? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'term'),
            'Required key "ResultsOverview[term]" is missing from JSON.');
        assert(json[r'term'] != null,
            'Required key "ResultsOverview[term]" has a null value in JSON.');
        assert(json.containsKey(r'terms'),
            'Required key "ResultsOverview[terms]" is missing from JSON.');
        assert(json[r'terms'] != null,
            'Required key "ResultsOverview[terms]" has a null value in JSON.');
        assert(json.containsKey(r'is_last_term'),
            'Required key "ResultsOverview[is_last_term]" is missing from JSON.');
        assert(json[r'is_last_term'] != null,
            'Required key "ResultsOverview[is_last_term]" has a null value in JSON.');
        assert(json.containsKey(r'sections'),
            'Required key "ResultsOverview[sections]" is missing from JSON.');
        assert(json[r'sections'] != null,
            'Required key "ResultsOverview[sections]" has a null value in JSON.');
        return true;
      }());

      return ResultsOverview(
        term: TermRef.fromJson(json[r'term'])!,
        terms: TermRef.listFromJson(json[r'terms']),
        isLastTerm: mapValueOfType<bool>(json, r'is_last_term')!,
        sections: OverviewSection.listFromJson(json[r'sections']),
      );
    }
    return null;
  }

  static List<ResultsOverview> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ResultsOverview>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ResultsOverview.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ResultsOverview> mapFromJson(dynamic json) {
    final map = <String, ResultsOverview>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ResultsOverview.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ResultsOverview-objects as value to a dart map
  static Map<String, List<ResultsOverview>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ResultsOverview>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ResultsOverview.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'term',
    'terms',
    'is_last_term',
    'sections',
  };
}
