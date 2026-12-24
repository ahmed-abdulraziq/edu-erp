//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AbsenceLimits {
  /// Returns a new [AbsenceLimits] instance.
  AbsenceLimits({
    required this.yearCode,
    required this.schoolDays,
    required this.limit,
    required this.holidaysEntered,
    required this.exceeded,
    required this.near,
    this.students = const [],
  });

  String? yearCode;

  int schoolDays;

  int limit;

  bool holidaysEntered;

  int exceeded;

  int near;

  List<AbsenceLimitStudent> students;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AbsenceLimits &&
          other.yearCode == yearCode &&
          other.schoolDays == schoolDays &&
          other.limit == limit &&
          other.holidaysEntered == holidaysEntered &&
          other.exceeded == exceeded &&
          other.near == near &&
          _deepEquality.equals(other.students, students);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (yearCode == null ? 0 : yearCode!.hashCode) +
      (schoolDays.hashCode) +
      (limit.hashCode) +
      (holidaysEntered.hashCode) +
      (exceeded.hashCode) +
      (near.hashCode) +
      (students.hashCode);

  @override
  String toString() =>
      'AbsenceLimits[yearCode=$yearCode, schoolDays=$schoolDays, limit=$limit, holidaysEntered=$holidaysEntered, exceeded=$exceeded, near=$near, students=$students]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.yearCode != null) {
      json[r'year_code'] = this.yearCode;
    } else {
      json[r'year_code'] = null;
    }
    json[r'school_days'] = this.schoolDays;
    json[r'limit'] = this.limit;
    json[r'holidays_entered'] = this.holidaysEntered;
    json[r'exceeded'] = this.exceeded;
    json[r'near'] = this.near;
    json[r'students'] = this.students;
    return json;
  }

  /// Returns a new [AbsenceLimits] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AbsenceLimits? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'year_code'),
            'Required key "AbsenceLimits[year_code]" is missing from JSON.');
        assert(json.containsKey(r'school_days'),
            'Required key "AbsenceLimits[school_days]" is missing from JSON.');
        assert(json[r'school_days'] != null,
            'Required key "AbsenceLimits[school_days]" has a null value in JSON.');
        assert(json.containsKey(r'limit'),
            'Required key "AbsenceLimits[limit]" is missing from JSON.');
        assert(json[r'limit'] != null,
            'Required key "AbsenceLimits[limit]" has a null value in JSON.');
        assert(json.containsKey(r'holidays_entered'),
            'Required key "AbsenceLimits[holidays_entered]" is missing from JSON.');
        assert(json[r'holidays_entered'] != null,
            'Required key "AbsenceLimits[holidays_entered]" has a null value in JSON.');
        assert(json.containsKey(r'exceeded'),
            'Required key "AbsenceLimits[exceeded]" is missing from JSON.');
        assert(json[r'exceeded'] != null,
            'Required key "AbsenceLimits[exceeded]" has a null value in JSON.');
        assert(json.containsKey(r'near'),
            'Required key "AbsenceLimits[near]" is missing from JSON.');
        assert(json[r'near'] != null,
            'Required key "AbsenceLimits[near]" has a null value in JSON.');
        assert(json.containsKey(r'students'),
            'Required key "AbsenceLimits[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "AbsenceLimits[students]" has a null value in JSON.');
        return true;
      }());

      return AbsenceLimits(
        yearCode: mapValueOfType<String>(json, r'year_code'),
        schoolDays: mapValueOfType<int>(json, r'school_days')!,
        limit: mapValueOfType<int>(json, r'limit')!,
        holidaysEntered: mapValueOfType<bool>(json, r'holidays_entered')!,
        exceeded: mapValueOfType<int>(json, r'exceeded')!,
        near: mapValueOfType<int>(json, r'near')!,
        students: AbsenceLimitStudent.listFromJson(json[r'students']),
      );
    }
    return null;
  }

  static List<AbsenceLimits> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AbsenceLimits>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AbsenceLimits.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AbsenceLimits> mapFromJson(dynamic json) {
    final map = <String, AbsenceLimits>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AbsenceLimits.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AbsenceLimits-objects as value to a dart map
  static Map<String, List<AbsenceLimits>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AbsenceLimits>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AbsenceLimits.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'year_code',
    'school_days',
    'limit',
    'holidays_entered',
    'exceeded',
    'near',
    'students',
  };
}
