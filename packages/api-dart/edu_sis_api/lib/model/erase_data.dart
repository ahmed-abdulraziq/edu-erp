//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class EraseData {
  /// Returns a new [EraseData] instance.
  EraseData({
    required this.confirm,
    required this.academic,
  });

  String? confirm;

  bool academic;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EraseData &&
          other.confirm == confirm &&
          other.academic == academic;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (confirm == null ? 0 : confirm!.hashCode) + (academic.hashCode);

  @override
  String toString() => 'EraseData[confirm=$confirm, academic=$academic]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.confirm != null) {
      json[r'confirm'] = this.confirm;
    } else {
      json[r'confirm'] = null;
    }
    json[r'academic'] = this.academic;
    return json;
  }

  /// Returns a new [EraseData] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static EraseData? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'confirm'),
            'Required key "EraseData[confirm]" is missing from JSON.');
        assert(json.containsKey(r'academic'),
            'Required key "EraseData[academic]" is missing from JSON.');
        assert(json[r'academic'] != null,
            'Required key "EraseData[academic]" has a null value in JSON.');
        return true;
      }());

      return EraseData(
        confirm: mapValueOfType<String>(json, r'confirm'),
        academic: mapValueOfType<bool>(json, r'academic')!,
      );
    }
    return null;
  }

  static List<EraseData> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <EraseData>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = EraseData.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, EraseData> mapFromJson(dynamic json) {
    final map = <String, EraseData>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = EraseData.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of EraseData-objects as value to a dart map
  static Map<String, List<EraseData>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<EraseData>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = EraseData.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'confirm',
    'academic',
  };
}
