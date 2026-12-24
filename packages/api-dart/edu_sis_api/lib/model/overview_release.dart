//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class OverviewRelease {
  /// Returns a new [OverviewRelease] instance.
  OverviewRelease({
    required this.kind,
    required this.publishedAt,
    required this.students,
  });

  String kind;

  DateTime publishedAt;

  int students;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OverviewRelease &&
          other.kind == kind &&
          other.publishedAt == publishedAt &&
          other.students == students;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (kind.hashCode) + (publishedAt.hashCode) + (students.hashCode);

  @override
  String toString() =>
      'OverviewRelease[kind=$kind, publishedAt=$publishedAt, students=$students]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'kind'] = this.kind;
    json[r'published_at'] = this.publishedAt.toUtc().toIso8601String();
    json[r'students'] = this.students;
    return json;
  }

  /// Returns a new [OverviewRelease] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static OverviewRelease? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'kind'),
            'Required key "OverviewRelease[kind]" is missing from JSON.');
        assert(json[r'kind'] != null,
            'Required key "OverviewRelease[kind]" has a null value in JSON.');
        assert(json.containsKey(r'published_at'),
            'Required key "OverviewRelease[published_at]" is missing from JSON.');
        assert(json[r'published_at'] != null,
            'Required key "OverviewRelease[published_at]" has a null value in JSON.');
        assert(json.containsKey(r'students'),
            'Required key "OverviewRelease[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "OverviewRelease[students]" has a null value in JSON.');
        return true;
      }());

      return OverviewRelease(
        kind: mapValueOfType<String>(json, r'kind')!,
        publishedAt: mapDateTime(json, r'published_at', r'')!,
        students: mapValueOfType<int>(json, r'students')!,
      );
    }
    return null;
  }

  static List<OverviewRelease> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <OverviewRelease>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = OverviewRelease.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, OverviewRelease> mapFromJson(dynamic json) {
    final map = <String, OverviewRelease>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = OverviewRelease.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of OverviewRelease-objects as value to a dart map
  static Map<String, List<OverviewRelease>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<OverviewRelease>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = OverviewRelease.listFromJson(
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
    'published_at',
    'students',
  };
}
