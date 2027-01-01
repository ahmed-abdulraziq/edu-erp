//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PlaceOrderRequest {
  /// Returns a new [PlaceOrderRequest] instance.
  PlaceOrderRequest({
    required this.plan,
    required this.students,
    required this.termYears,
    required this.installments,
    required this.termsVersion,
  });

  String? plan;

  int students;

  int termYears;

  int installments;

  String? termsVersion;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlaceOrderRequest &&
          other.plan == plan &&
          other.students == students &&
          other.termYears == termYears &&
          other.installments == installments &&
          other.termsVersion == termsVersion;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (plan == null ? 0 : plan!.hashCode) +
      (students.hashCode) +
      (termYears.hashCode) +
      (installments.hashCode) +
      (termsVersion == null ? 0 : termsVersion!.hashCode);

  @override
  String toString() =>
      'PlaceOrderRequest[plan=$plan, students=$students, termYears=$termYears, installments=$installments, termsVersion=$termsVersion]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.plan != null) {
      json[r'plan'] = this.plan;
    } else {
      json[r'plan'] = null;
    }
    json[r'students'] = this.students;
    json[r'term_years'] = this.termYears;
    json[r'installments'] = this.installments;
    if (this.termsVersion != null) {
      json[r'terms_version'] = this.termsVersion;
    } else {
      json[r'terms_version'] = null;
    }
    return json;
  }

  /// Returns a new [PlaceOrderRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PlaceOrderRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'plan'),
            'Required key "PlaceOrderRequest[plan]" is missing from JSON.');
        assert(json.containsKey(r'students'),
            'Required key "PlaceOrderRequest[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "PlaceOrderRequest[students]" has a null value in JSON.');
        assert(json.containsKey(r'term_years'),
            'Required key "PlaceOrderRequest[term_years]" is missing from JSON.');
        assert(json[r'term_years'] != null,
            'Required key "PlaceOrderRequest[term_years]" has a null value in JSON.');
        assert(json.containsKey(r'installments'),
            'Required key "PlaceOrderRequest[installments]" is missing from JSON.');
        assert(json[r'installments'] != null,
            'Required key "PlaceOrderRequest[installments]" has a null value in JSON.');
        assert(json.containsKey(r'terms_version'),
            'Required key "PlaceOrderRequest[terms_version]" is missing from JSON.');
        return true;
      }());

      return PlaceOrderRequest(
        plan: mapValueOfType<String>(json, r'plan'),
        students: mapValueOfType<int>(json, r'students')!,
        termYears: mapValueOfType<int>(json, r'term_years')!,
        installments: mapValueOfType<int>(json, r'installments')!,
        termsVersion: mapValueOfType<String>(json, r'terms_version'),
      );
    }
    return null;
  }

  static List<PlaceOrderRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PlaceOrderRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PlaceOrderRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PlaceOrderRequest> mapFromJson(dynamic json) {
    final map = <String, PlaceOrderRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PlaceOrderRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PlaceOrderRequest-objects as value to a dart map
  static Map<String, List<PlaceOrderRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PlaceOrderRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PlaceOrderRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'plan',
    'students',
    'term_years',
    'installments',
    'terms_version',
  };
}
