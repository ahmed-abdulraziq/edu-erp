//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CumulativeYear {
  /// Returns a new [CumulativeYear] instance.
  CumulativeYear({
    required this.gradeOrder,
    required this.weight,
    required this.average,
    required this.source_,
    required this.schoolName,
  });

  int gradeOrder;

  int weight;

  double? average;

  String source_;

  String? schoolName;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CumulativeYear &&
          other.gradeOrder == gradeOrder &&
          other.weight == weight &&
          other.average == average &&
          other.source_ == source_ &&
          other.schoolName == schoolName;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (gradeOrder.hashCode) +
      (weight.hashCode) +
      (average == null ? 0 : average!.hashCode) +
      (source_.hashCode) +
      (schoolName == null ? 0 : schoolName!.hashCode);

  @override
  String toString() =>
      'CumulativeYear[gradeOrder=$gradeOrder, weight=$weight, average=$average, source_=$source_, schoolName=$schoolName]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'grade_order'] = this.gradeOrder;
    json[r'weight'] = this.weight;
    if (this.average != null) {
      json[r'average'] = this.average;
    } else {
      json[r'average'] = null;
    }
    json[r'source'] = this.source_;
    if (this.schoolName != null) {
      json[r'school_name'] = this.schoolName;
    } else {
      json[r'school_name'] = null;
    }
    return json;
  }

  /// Returns a new [CumulativeYear] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CumulativeYear? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'grade_order'),
            'Required key "CumulativeYear[grade_order]" is missing from JSON.');
        assert(json[r'grade_order'] != null,
            'Required key "CumulativeYear[grade_order]" has a null value in JSON.');
        assert(json.containsKey(r'weight'),
            'Required key "CumulativeYear[weight]" is missing from JSON.');
        assert(json[r'weight'] != null,
            'Required key "CumulativeYear[weight]" has a null value in JSON.');
        assert(json.containsKey(r'average'),
            'Required key "CumulativeYear[average]" is missing from JSON.');
        assert(json.containsKey(r'source'),
            'Required key "CumulativeYear[source]" is missing from JSON.');
        assert(json[r'source'] != null,
            'Required key "CumulativeYear[source]" has a null value in JSON.');
        assert(json.containsKey(r'school_name'),
            'Required key "CumulativeYear[school_name]" is missing from JSON.');
        return true;
      }());

      return CumulativeYear(
        gradeOrder: mapValueOfType<int>(json, r'grade_order')!,
        weight: mapValueOfType<int>(json, r'weight')!,
        average: mapValueOfType<double>(json, r'average'),
        source_: mapValueOfType<String>(json, r'source')!,
        schoolName: mapValueOfType<String>(json, r'school_name'),
      );
    }
    return null;
  }

  static List<CumulativeYear> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CumulativeYear>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CumulativeYear.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CumulativeYear> mapFromJson(dynamic json) {
    final map = <String, CumulativeYear>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CumulativeYear.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CumulativeYear-objects as value to a dart map
  static Map<String, List<CumulativeYear>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CumulativeYear>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CumulativeYear.listFromJson(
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
    'weight',
    'average',
    'source',
    'school_name',
  };
}
