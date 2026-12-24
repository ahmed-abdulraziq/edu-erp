//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PriorYearsRequest {
  /// Returns a new [PriorYearsRequest] instance.
  PriorYearsRequest({
    this.years = const [],
  });

  List<PriorYearInput>? years;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PriorYearsRequest && _deepEquality.equals(other.years, years);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (years == null ? 0 : years!.hashCode);

  @override
  String toString() => 'PriorYearsRequest[years=$years]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.years != null) {
      json[r'years'] = this.years;
    } else {
      json[r'years'] = null;
    }
    return json;
  }

  /// Returns a new [PriorYearsRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PriorYearsRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'years'),
            'Required key "PriorYearsRequest[years]" is missing from JSON.');
        return true;
      }());

      return PriorYearsRequest(
        years: PriorYearInput.listFromJson(json[r'years']),
      );
    }
    return null;
  }

  static List<PriorYearsRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PriorYearsRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PriorYearsRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PriorYearsRequest> mapFromJson(dynamic json) {
    final map = <String, PriorYearsRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PriorYearsRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PriorYearsRequest-objects as value to a dart map
  static Map<String, List<PriorYearsRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PriorYearsRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PriorYearsRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'years',
  };
}
