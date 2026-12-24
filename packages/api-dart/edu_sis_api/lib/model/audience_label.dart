//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AudienceLabel {
  /// Returns a new [AudienceLabel] instance.
  AudienceLabel({
    required this.kind,
    this.names = const [],
    required this.students,
  });

  String kind;

  List<LocalizedText> names;

  int students;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AudienceLabel &&
          other.kind == kind &&
          _deepEquality.equals(other.names, names) &&
          other.students == students;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (kind.hashCode) + (names.hashCode) + (students.hashCode);

  @override
  String toString() =>
      'AudienceLabel[kind=$kind, names=$names, students=$students]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'kind'] = this.kind;
    json[r'names'] = this.names;
    json[r'students'] = this.students;
    return json;
  }

  /// Returns a new [AudienceLabel] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AudienceLabel? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'kind'),
            'Required key "AudienceLabel[kind]" is missing from JSON.');
        assert(json[r'kind'] != null,
            'Required key "AudienceLabel[kind]" has a null value in JSON.');
        assert(json.containsKey(r'names'),
            'Required key "AudienceLabel[names]" is missing from JSON.');
        assert(json[r'names'] != null,
            'Required key "AudienceLabel[names]" has a null value in JSON.');
        assert(json.containsKey(r'students'),
            'Required key "AudienceLabel[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "AudienceLabel[students]" has a null value in JSON.');
        return true;
      }());

      return AudienceLabel(
        kind: mapValueOfType<String>(json, r'kind')!,
        names: LocalizedText.listFromJson(json[r'names']),
        students: mapValueOfType<int>(json, r'students')!,
      );
    }
    return null;
  }

  static List<AudienceLabel> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AudienceLabel>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AudienceLabel.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AudienceLabel> mapFromJson(dynamic json) {
    final map = <String, AudienceLabel>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AudienceLabel.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AudienceLabel-objects as value to a dart map
  static Map<String, List<AudienceLabel>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AudienceLabel>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AudienceLabel.listFromJson(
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
    'names',
    'students',
  };
}
