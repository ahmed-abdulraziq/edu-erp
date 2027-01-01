//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RolloverTarget {
  /// Returns a new [RolloverTarget] instance.
  RolloverTarget({
    required this.grade,
    required this.incoming,
    required this.unplaced,
    this.sections = const [],
  });

  GradeBrief grade;

  int incoming;

  int unplaced;

  List<RolloverSection> sections;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RolloverTarget &&
          other.grade == grade &&
          other.incoming == incoming &&
          other.unplaced == unplaced &&
          _deepEquality.equals(other.sections, sections);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (grade.hashCode) +
      (incoming.hashCode) +
      (unplaced.hashCode) +
      (sections.hashCode);

  @override
  String toString() =>
      'RolloverTarget[grade=$grade, incoming=$incoming, unplaced=$unplaced, sections=$sections]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'grade'] = this.grade;
    json[r'incoming'] = this.incoming;
    json[r'unplaced'] = this.unplaced;
    json[r'sections'] = this.sections;
    return json;
  }

  /// Returns a new [RolloverTarget] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RolloverTarget? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'grade'),
            'Required key "RolloverTarget[grade]" is missing from JSON.');
        assert(json[r'grade'] != null,
            'Required key "RolloverTarget[grade]" has a null value in JSON.');
        assert(json.containsKey(r'incoming'),
            'Required key "RolloverTarget[incoming]" is missing from JSON.');
        assert(json[r'incoming'] != null,
            'Required key "RolloverTarget[incoming]" has a null value in JSON.');
        assert(json.containsKey(r'unplaced'),
            'Required key "RolloverTarget[unplaced]" is missing from JSON.');
        assert(json[r'unplaced'] != null,
            'Required key "RolloverTarget[unplaced]" has a null value in JSON.');
        assert(json.containsKey(r'sections'),
            'Required key "RolloverTarget[sections]" is missing from JSON.');
        assert(json[r'sections'] != null,
            'Required key "RolloverTarget[sections]" has a null value in JSON.');
        return true;
      }());

      return RolloverTarget(
        grade: GradeBrief.fromJson(json[r'grade'])!,
        incoming: mapValueOfType<int>(json, r'incoming')!,
        unplaced: mapValueOfType<int>(json, r'unplaced')!,
        sections: RolloverSection.listFromJson(json[r'sections']),
      );
    }
    return null;
  }

  static List<RolloverTarget> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RolloverTarget>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RolloverTarget.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RolloverTarget> mapFromJson(dynamic json) {
    final map = <String, RolloverTarget>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RolloverTarget.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RolloverTarget-objects as value to a dart map
  static Map<String, List<RolloverTarget>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RolloverTarget>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RolloverTarget.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'grade',
    'incoming',
    'unplaced',
    'sections',
  };
}
