//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class TemplateOverview {
  /// Returns a new [TemplateOverview] instance.
  TemplateOverview({
    required this.term,
    this.terms = const [],
    this.grades = const [],
  });

  TermRef term;

  List<TermRef> terms;

  List<TemplateGrade> grades;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TemplateOverview &&
          other.term == term &&
          _deepEquality.equals(other.terms, terms) &&
          _deepEquality.equals(other.grades, grades);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (term.hashCode) + (terms.hashCode) + (grades.hashCode);

  @override
  String toString() =>
      'TemplateOverview[term=$term, terms=$terms, grades=$grades]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'term'] = this.term;
    json[r'terms'] = this.terms;
    json[r'grades'] = this.grades;
    return json;
  }

  /// Returns a new [TemplateOverview] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static TemplateOverview? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'term'),
            'Required key "TemplateOverview[term]" is missing from JSON.');
        assert(json[r'term'] != null,
            'Required key "TemplateOverview[term]" has a null value in JSON.');
        assert(json.containsKey(r'terms'),
            'Required key "TemplateOverview[terms]" is missing from JSON.');
        assert(json[r'terms'] != null,
            'Required key "TemplateOverview[terms]" has a null value in JSON.');
        assert(json.containsKey(r'grades'),
            'Required key "TemplateOverview[grades]" is missing from JSON.');
        assert(json[r'grades'] != null,
            'Required key "TemplateOverview[grades]" has a null value in JSON.');
        return true;
      }());

      return TemplateOverview(
        term: TermRef.fromJson(json[r'term'])!,
        terms: TermRef.listFromJson(json[r'terms']),
        grades: TemplateGrade.listFromJson(json[r'grades']),
      );
    }
    return null;
  }

  static List<TemplateOverview> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <TemplateOverview>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = TemplateOverview.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, TemplateOverview> mapFromJson(dynamic json) {
    final map = <String, TemplateOverview>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = TemplateOverview.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of TemplateOverview-objects as value to a dart map
  static Map<String, List<TemplateOverview>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<TemplateOverview>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = TemplateOverview.listFromJson(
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
    'grades',
  };
}
