//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class StudentCounts {
  /// Returns a new [StudentCounts] instance.
  StudentCounts({
    required this.enrolled,
    required this.withdrawn,
    required this.transferredOut,
    required this.unplaced,
    required this.noFinancialGuardian,
  });

  int enrolled;

  int withdrawn;

  int transferredOut;

  int unplaced;

  int noFinancialGuardian;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StudentCounts &&
          other.enrolled == enrolled &&
          other.withdrawn == withdrawn &&
          other.transferredOut == transferredOut &&
          other.unplaced == unplaced &&
          other.noFinancialGuardian == noFinancialGuardian;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (enrolled.hashCode) +
      (withdrawn.hashCode) +
      (transferredOut.hashCode) +
      (unplaced.hashCode) +
      (noFinancialGuardian.hashCode);

  @override
  String toString() =>
      'StudentCounts[enrolled=$enrolled, withdrawn=$withdrawn, transferredOut=$transferredOut, unplaced=$unplaced, noFinancialGuardian=$noFinancialGuardian]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'enrolled'] = this.enrolled;
    json[r'withdrawn'] = this.withdrawn;
    json[r'transferred_out'] = this.transferredOut;
    json[r'unplaced'] = this.unplaced;
    json[r'no_financial_guardian'] = this.noFinancialGuardian;
    return json;
  }

  /// Returns a new [StudentCounts] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static StudentCounts? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'enrolled'),
            'Required key "StudentCounts[enrolled]" is missing from JSON.');
        assert(json[r'enrolled'] != null,
            'Required key "StudentCounts[enrolled]" has a null value in JSON.');
        assert(json.containsKey(r'withdrawn'),
            'Required key "StudentCounts[withdrawn]" is missing from JSON.');
        assert(json[r'withdrawn'] != null,
            'Required key "StudentCounts[withdrawn]" has a null value in JSON.');
        assert(json.containsKey(r'transferred_out'),
            'Required key "StudentCounts[transferred_out]" is missing from JSON.');
        assert(json[r'transferred_out'] != null,
            'Required key "StudentCounts[transferred_out]" has a null value in JSON.');
        assert(json.containsKey(r'unplaced'),
            'Required key "StudentCounts[unplaced]" is missing from JSON.');
        assert(json[r'unplaced'] != null,
            'Required key "StudentCounts[unplaced]" has a null value in JSON.');
        assert(json.containsKey(r'no_financial_guardian'),
            'Required key "StudentCounts[no_financial_guardian]" is missing from JSON.');
        assert(json[r'no_financial_guardian'] != null,
            'Required key "StudentCounts[no_financial_guardian]" has a null value in JSON.');
        return true;
      }());

      return StudentCounts(
        enrolled: mapValueOfType<int>(json, r'enrolled')!,
        withdrawn: mapValueOfType<int>(json, r'withdrawn')!,
        transferredOut: mapValueOfType<int>(json, r'transferred_out')!,
        unplaced: mapValueOfType<int>(json, r'unplaced')!,
        noFinancialGuardian:
            mapValueOfType<int>(json, r'no_financial_guardian')!,
      );
    }
    return null;
  }

  static List<StudentCounts> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <StudentCounts>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = StudentCounts.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, StudentCounts> mapFromJson(dynamic json) {
    final map = <String, StudentCounts>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = StudentCounts.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of StudentCounts-objects as value to a dart map
  static Map<String, List<StudentCounts>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<StudentCounts>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = StudentCounts.listFromJson(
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
    'withdrawn',
    'transferred_out',
    'unplaced',
    'no_financial_guardian',
  };
}
