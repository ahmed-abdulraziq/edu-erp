//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AcademicStructure {
  /// Returns a new [AcademicStructure] instance.
  AcademicStructure({
    required this.year,
    required this.enrolled,
    required this.capacity,
    required this.unplaced,
    this.stages = const [],
  });

  YearItem? year;

  int enrolled;

  int capacity;

  int unplaced;

  List<StageNode> stages;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AcademicStructure &&
          other.year == year &&
          other.enrolled == enrolled &&
          other.capacity == capacity &&
          other.unplaced == unplaced &&
          _deepEquality.equals(other.stages, stages);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (year == null ? 0 : year!.hashCode) +
      (enrolled.hashCode) +
      (capacity.hashCode) +
      (unplaced.hashCode) +
      (stages.hashCode);

  @override
  String toString() =>
      'AcademicStructure[year=$year, enrolled=$enrolled, capacity=$capacity, unplaced=$unplaced, stages=$stages]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.year != null) {
      json[r'year'] = this.year;
    } else {
      json[r'year'] = null;
    }
    json[r'enrolled'] = this.enrolled;
    json[r'capacity'] = this.capacity;
    json[r'unplaced'] = this.unplaced;
    json[r'stages'] = this.stages;
    return json;
  }

  /// Returns a new [AcademicStructure] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AcademicStructure? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'year'),
            'Required key "AcademicStructure[year]" is missing from JSON.');
        assert(json.containsKey(r'enrolled'),
            'Required key "AcademicStructure[enrolled]" is missing from JSON.');
        assert(json[r'enrolled'] != null,
            'Required key "AcademicStructure[enrolled]" has a null value in JSON.');
        assert(json.containsKey(r'capacity'),
            'Required key "AcademicStructure[capacity]" is missing from JSON.');
        assert(json[r'capacity'] != null,
            'Required key "AcademicStructure[capacity]" has a null value in JSON.');
        assert(json.containsKey(r'unplaced'),
            'Required key "AcademicStructure[unplaced]" is missing from JSON.');
        assert(json[r'unplaced'] != null,
            'Required key "AcademicStructure[unplaced]" has a null value in JSON.');
        assert(json.containsKey(r'stages'),
            'Required key "AcademicStructure[stages]" is missing from JSON.');
        assert(json[r'stages'] != null,
            'Required key "AcademicStructure[stages]" has a null value in JSON.');
        return true;
      }());

      return AcademicStructure(
        year: YearItem.fromJson(json[r'year']),
        enrolled: mapValueOfType<int>(json, r'enrolled')!,
        capacity: mapValueOfType<int>(json, r'capacity')!,
        unplaced: mapValueOfType<int>(json, r'unplaced')!,
        stages: StageNode.listFromJson(json[r'stages']),
      );
    }
    return null;
  }

  static List<AcademicStructure> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AcademicStructure>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AcademicStructure.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AcademicStructure> mapFromJson(dynamic json) {
    final map = <String, AcademicStructure>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AcademicStructure.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AcademicStructure-objects as value to a dart map
  static Map<String, List<AcademicStructure>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AcademicStructure>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AcademicStructure.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'year',
    'enrolled',
    'capacity',
    'unplaced',
    'stages',
  };
}
