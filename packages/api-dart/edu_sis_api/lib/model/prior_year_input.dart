//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PriorYearInput {
  /// Returns a new [PriorYearInput] instance.
  PriorYearInput({
    required this.gradeOrder,
    required this.average,
    required this.excluded,
    required this.schoolName,
  });

  int gradeOrder;

  double? average;

  bool excluded;

  String? schoolName;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PriorYearInput &&
          other.gradeOrder == gradeOrder &&
          other.average == average &&
          other.excluded == excluded &&
          other.schoolName == schoolName;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (gradeOrder.hashCode) +
      (average == null ? 0 : average!.hashCode) +
      (excluded.hashCode) +
      (schoolName == null ? 0 : schoolName!.hashCode);

  @override
  String toString() =>
      'PriorYearInput[gradeOrder=$gradeOrder, average=$average, excluded=$excluded, schoolName=$schoolName]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'grade_order'] = this.gradeOrder;
    if (this.average != null) {
      json[r'average'] = this.average;
    } else {
      json[r'average'] = null;
    }
    json[r'excluded'] = this.excluded;
    if (this.schoolName != null) {
      json[r'school_name'] = this.schoolName;
    } else {
      json[r'school_name'] = null;
    }
    return json;
  }

  /// Returns a new [PriorYearInput] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PriorYearInput? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'grade_order'),
            'Required key "PriorYearInput[grade_order]" is missing from JSON.');
        assert(json[r'grade_order'] != null,
            'Required key "PriorYearInput[grade_order]" has a null value in JSON.');
        assert(json.containsKey(r'average'),
            'Required key "PriorYearInput[average]" is missing from JSON.');
        assert(json.containsKey(r'excluded'),
            'Required key "PriorYearInput[excluded]" is missing from JSON.');
        assert(json[r'excluded'] != null,
            'Required key "PriorYearInput[excluded]" has a null value in JSON.');
        assert(json.containsKey(r'school_name'),
            'Required key "PriorYearInput[school_name]" is missing from JSON.');
        return true;
      }());

      return PriorYearInput(
        gradeOrder: mapValueOfType<int>(json, r'grade_order')!,
        average: mapValueOfType<double>(json, r'average'),
        excluded: mapValueOfType<bool>(json, r'excluded')!,
        schoolName: mapValueOfType<String>(json, r'school_name'),
      );
    }
    return null;
  }

  static List<PriorYearInput> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PriorYearInput>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PriorYearInput.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PriorYearInput> mapFromJson(dynamic json) {
    final map = <String, PriorYearInput>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PriorYearInput.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PriorYearInput-objects as value to a dart map
  static Map<String, List<PriorYearInput>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PriorYearInput>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PriorYearInput.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'grade_order',
    'average',
    'excluded',
    'school_name',
  };
}
