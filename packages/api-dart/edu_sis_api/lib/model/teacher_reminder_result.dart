//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class TeacherReminderResult {
  /// Returns a new [TeacherReminderResult] instance.
  TeacherReminderResult({
    required this.reminded,
    required this.recentlyReminded,
    required this.withoutTeacher,
    required this.notSent,
  });

  int reminded;

  int recentlyReminded;

  int withoutTeacher;

  int notSent;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TeacherReminderResult &&
          other.reminded == reminded &&
          other.recentlyReminded == recentlyReminded &&
          other.withoutTeacher == withoutTeacher &&
          other.notSent == notSent;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (reminded.hashCode) +
      (recentlyReminded.hashCode) +
      (withoutTeacher.hashCode) +
      (notSent.hashCode);

  @override
  String toString() =>
      'TeacherReminderResult[reminded=$reminded, recentlyReminded=$recentlyReminded, withoutTeacher=$withoutTeacher, notSent=$notSent]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'reminded'] = this.reminded;
    json[r'recently_reminded'] = this.recentlyReminded;
    json[r'without_teacher'] = this.withoutTeacher;
    json[r'not_sent'] = this.notSent;
    return json;
  }

  /// Returns a new [TeacherReminderResult] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static TeacherReminderResult? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'reminded'),
            'Required key "TeacherReminderResult[reminded]" is missing from JSON.');
        assert(json[r'reminded'] != null,
            'Required key "TeacherReminderResult[reminded]" has a null value in JSON.');
        assert(json.containsKey(r'recently_reminded'),
            'Required key "TeacherReminderResult[recently_reminded]" is missing from JSON.');
        assert(json[r'recently_reminded'] != null,
            'Required key "TeacherReminderResult[recently_reminded]" has a null value in JSON.');
        assert(json.containsKey(r'without_teacher'),
            'Required key "TeacherReminderResult[without_teacher]" is missing from JSON.');
        assert(json[r'without_teacher'] != null,
            'Required key "TeacherReminderResult[without_teacher]" has a null value in JSON.');
        assert(json.containsKey(r'not_sent'),
            'Required key "TeacherReminderResult[not_sent]" is missing from JSON.');
        assert(json[r'not_sent'] != null,
            'Required key "TeacherReminderResult[not_sent]" has a null value in JSON.');
        return true;
      }());

      return TeacherReminderResult(
        reminded: mapValueOfType<int>(json, r'reminded')!,
        recentlyReminded: mapValueOfType<int>(json, r'recently_reminded')!,
        withoutTeacher: mapValueOfType<int>(json, r'without_teacher')!,
        notSent: mapValueOfType<int>(json, r'not_sent')!,
      );
    }
    return null;
  }

  static List<TeacherReminderResult> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <TeacherReminderResult>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = TeacherReminderResult.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, TeacherReminderResult> mapFromJson(dynamic json) {
    final map = <String, TeacherReminderResult>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = TeacherReminderResult.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of TeacherReminderResult-objects as value to a dart map
  static Map<String, List<TeacherReminderResult>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<TeacherReminderResult>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = TeacherReminderResult.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'reminded',
    'recently_reminded',
    'without_teacher',
    'not_sent',
  };
}
