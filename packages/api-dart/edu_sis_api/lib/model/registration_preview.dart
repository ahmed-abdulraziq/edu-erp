//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RegistrationPreview {
  /// Returns a new [RegistrationPreview] instance.
  RegistrationPreview({
    required this.problem,
    this.sections = const [],
    required this.fees,
    required this.mayIssue,
  });

  String? problem;

  List<SectionChoice> sections;

  FeeQuote? fees;

  bool mayIssue;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RegistrationPreview &&
          other.problem == problem &&
          _deepEquality.equals(other.sections, sections) &&
          other.fees == fees &&
          other.mayIssue == mayIssue;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (problem == null ? 0 : problem!.hashCode) +
      (sections.hashCode) +
      (fees == null ? 0 : fees!.hashCode) +
      (mayIssue.hashCode);

  @override
  String toString() =>
      'RegistrationPreview[problem=$problem, sections=$sections, fees=$fees, mayIssue=$mayIssue]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.problem != null) {
      json[r'problem'] = this.problem;
    } else {
      json[r'problem'] = null;
    }
    json[r'sections'] = this.sections;
    if (this.fees != null) {
      json[r'fees'] = this.fees;
    } else {
      json[r'fees'] = null;
    }
    json[r'may_issue'] = this.mayIssue;
    return json;
  }

  /// Returns a new [RegistrationPreview] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RegistrationPreview? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'problem'),
            'Required key "RegistrationPreview[problem]" is missing from JSON.');
        assert(json.containsKey(r'sections'),
            'Required key "RegistrationPreview[sections]" is missing from JSON.');
        assert(json[r'sections'] != null,
            'Required key "RegistrationPreview[sections]" has a null value in JSON.');
        assert(json.containsKey(r'fees'),
            'Required key "RegistrationPreview[fees]" is missing from JSON.');
        assert(json.containsKey(r'may_issue'),
            'Required key "RegistrationPreview[may_issue]" is missing from JSON.');
        assert(json[r'may_issue'] != null,
            'Required key "RegistrationPreview[may_issue]" has a null value in JSON.');
        return true;
      }());

      return RegistrationPreview(
        problem: mapValueOfType<String>(json, r'problem'),
        sections: SectionChoice.listFromJson(json[r'sections']),
        fees: FeeQuote.fromJson(json[r'fees']),
        mayIssue: mapValueOfType<bool>(json, r'may_issue')!,
      );
    }
    return null;
  }

  static List<RegistrationPreview> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RegistrationPreview>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RegistrationPreview.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RegistrationPreview> mapFromJson(dynamic json) {
    final map = <String, RegistrationPreview>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RegistrationPreview.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RegistrationPreview-objects as value to a dart map
  static Map<String, List<RegistrationPreview>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RegistrationPreview>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RegistrationPreview.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'problem',
    'sections',
    'fees',
    'may_issue',
  };
}
