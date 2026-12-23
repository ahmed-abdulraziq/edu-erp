//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class StudentSummary {
  /// Returns a new [StudentSummary] instance.
  StudentSummary({
    required this.enrolled,
    required this.joinedThisWeek,
    required this.leftThisWeek,
    required this.unplaced,
    required this.noFinancialGuardian,
  });

  int enrolled;

  int joinedThisWeek;

  int leftThisWeek;

  int unplaced;

  int noFinancialGuardian;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StudentSummary &&
          other.enrolled == enrolled &&
          other.joinedThisWeek == joinedThisWeek &&
          other.leftThisWeek == leftThisWeek &&
          other.unplaced == unplaced &&
          other.noFinancialGuardian == noFinancialGuardian;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (enrolled.hashCode) +
      (joinedThisWeek.hashCode) +
      (leftThisWeek.hashCode) +
      (unplaced.hashCode) +
      (noFinancialGuardian.hashCode);

  @override
  String toString() =>
      'StudentSummary[enrolled=$enrolled, joinedThisWeek=$joinedThisWeek, leftThisWeek=$leftThisWeek, unplaced=$unplaced, noFinancialGuardian=$noFinancialGuardian]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'enrolled'] = this.enrolled;
    json[r'joined_this_week'] = this.joinedThisWeek;
    json[r'left_this_week'] = this.leftThisWeek;
    json[r'unplaced'] = this.unplaced;
    json[r'no_financial_guardian'] = this.noFinancialGuardian;
    return json;
  }

  /// Returns a new [StudentSummary] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static StudentSummary? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'enrolled'),
            'Required key "StudentSummary[enrolled]" is missing from JSON.');
        assert(json[r'enrolled'] != null,
            'Required key "StudentSummary[enrolled]" has a null value in JSON.');
        assert(json.containsKey(r'joined_this_week'),
            'Required key "StudentSummary[joined_this_week]" is missing from JSON.');
        assert(json[r'joined_this_week'] != null,
            'Required key "StudentSummary[joined_this_week]" has a null value in JSON.');
        assert(json.containsKey(r'left_this_week'),
            'Required key "StudentSummary[left_this_week]" is missing from JSON.');
        assert(json[r'left_this_week'] != null,
            'Required key "StudentSummary[left_this_week]" has a null value in JSON.');
        assert(json.containsKey(r'unplaced'),
            'Required key "StudentSummary[unplaced]" is missing from JSON.');
        assert(json[r'unplaced'] != null,
            'Required key "StudentSummary[unplaced]" has a null value in JSON.');
        assert(json.containsKey(r'no_financial_guardian'),
            'Required key "StudentSummary[no_financial_guardian]" is missing from JSON.');
        assert(json[r'no_financial_guardian'] != null,
            'Required key "StudentSummary[no_financial_guardian]" has a null value in JSON.');
        return true;
      }());

      return StudentSummary(
        enrolled: mapValueOfType<int>(json, r'enrolled')!,
        joinedThisWeek: mapValueOfType<int>(json, r'joined_this_week')!,
        leftThisWeek: mapValueOfType<int>(json, r'left_this_week')!,
        unplaced: mapValueOfType<int>(json, r'unplaced')!,
        noFinancialGuardian:
            mapValueOfType<int>(json, r'no_financial_guardian')!,
      );
    }
    return null;
  }

  static List<StudentSummary> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <StudentSummary>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = StudentSummary.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, StudentSummary> mapFromJson(dynamic json) {
    final map = <String, StudentSummary>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = StudentSummary.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of StudentSummary-objects as value to a dart map
  static Map<String, List<StudentSummary>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<StudentSummary>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = StudentSummary.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'enrolled',
    'joined_this_week',
    'left_this_week',
    'unplaced',
    'no_financial_guardian',
  };
}
