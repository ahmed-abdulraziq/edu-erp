//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ArrearsAging {
  /// Returns a new [ArrearsAging] instance.
  ArrearsAging({
    required this.days30,
    required this.days60,
    required this.days90,
    required this.older,
  });

  double days30;

  double days60;

  double days90;

  double older;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ArrearsAging &&
          other.days30 == days30 &&
          other.days60 == days60 &&
          other.days90 == days90 &&
          other.older == older;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (days30.hashCode) +
      (days60.hashCode) +
      (days90.hashCode) +
      (older.hashCode);

  @override
  String toString() =>
      'ArrearsAging[days30=$days30, days60=$days60, days90=$days90, older=$older]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'days30'] = this.days30;
    json[r'days60'] = this.days60;
    json[r'days90'] = this.days90;
    json[r'older'] = this.older;
    return json;
  }

  /// Returns a new [ArrearsAging] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ArrearsAging? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'days30'),
            'Required key "ArrearsAging[days30]" is missing from JSON.');
        assert(json[r'days30'] != null,
            'Required key "ArrearsAging[days30]" has a null value in JSON.');
        assert(json.containsKey(r'days60'),
            'Required key "ArrearsAging[days60]" is missing from JSON.');
        assert(json[r'days60'] != null,
            'Required key "ArrearsAging[days60]" has a null value in JSON.');
        assert(json.containsKey(r'days90'),
            'Required key "ArrearsAging[days90]" is missing from JSON.');
        assert(json[r'days90'] != null,
            'Required key "ArrearsAging[days90]" has a null value in JSON.');
        assert(json.containsKey(r'older'),
            'Required key "ArrearsAging[older]" is missing from JSON.');
        assert(json[r'older'] != null,
            'Required key "ArrearsAging[older]" has a null value in JSON.');
        return true;
      }());

      return ArrearsAging(
        days30: mapValueOfType<double>(json, r'days30')!,
        days60: mapValueOfType<double>(json, r'days60')!,
        days90: mapValueOfType<double>(json, r'days90')!,
        older: mapValueOfType<double>(json, r'older')!,
      );
    }
    return null;
  }

  static List<ArrearsAging> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ArrearsAging>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ArrearsAging.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ArrearsAging> mapFromJson(dynamic json) {
    final map = <String, ArrearsAging>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ArrearsAging.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ArrearsAging-objects as value to a dart map
  static Map<String, List<ArrearsAging>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ArrearsAging>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ArrearsAging.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'days30',
    'days60',
    'days90',
    'older',
  };
}
