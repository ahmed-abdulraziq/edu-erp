//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GrantableDiscount {
  /// Returns a new [GrantableDiscount] instance.
  GrantableDiscount({
    required this.code,
    required this.name,
    required this.calc,
    required this.value,
    required this.needsValue,
  });

  String code;

  LocalizedText name;

  String calc;

  double? value;

  bool needsValue;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GrantableDiscount &&
          other.code == code &&
          other.name == name &&
          other.calc == calc &&
          other.value == value &&
          other.needsValue == needsValue;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (code.hashCode) +
      (name.hashCode) +
      (calc.hashCode) +
      (value == null ? 0 : value!.hashCode) +
      (needsValue.hashCode);

  @override
  String toString() =>
      'GrantableDiscount[code=$code, name=$name, calc=$calc, value=$value, needsValue=$needsValue]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'code'] = this.code;
    json[r'name'] = this.name;
    json[r'calc'] = this.calc;
    if (this.value != null) {
      json[r'value'] = this.value;
    } else {
      json[r'value'] = null;
    }
    json[r'needs_value'] = this.needsValue;
    return json;
  }

  /// Returns a new [GrantableDiscount] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GrantableDiscount? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'code'),
            'Required key "GrantableDiscount[code]" is missing from JSON.');
        assert(json[r'code'] != null,
            'Required key "GrantableDiscount[code]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "GrantableDiscount[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "GrantableDiscount[name]" has a null value in JSON.');
        assert(json.containsKey(r'calc'),
            'Required key "GrantableDiscount[calc]" is missing from JSON.');
        assert(json[r'calc'] != null,
            'Required key "GrantableDiscount[calc]" has a null value in JSON.');
        assert(json.containsKey(r'value'),
            'Required key "GrantableDiscount[value]" is missing from JSON.');
        assert(json.containsKey(r'needs_value'),
            'Required key "GrantableDiscount[needs_value]" is missing from JSON.');
        assert(json[r'needs_value'] != null,
            'Required key "GrantableDiscount[needs_value]" has a null value in JSON.');
        return true;
      }());

      return GrantableDiscount(
        code: mapValueOfType<String>(json, r'code')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        calc: mapValueOfType<String>(json, r'calc')!,
        value: mapValueOfType<double>(json, r'value'),
        needsValue: mapValueOfType<bool>(json, r'needs_value')!,
      );
    }
    return null;
  }

  static List<GrantableDiscount> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GrantableDiscount>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GrantableDiscount.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GrantableDiscount> mapFromJson(dynamic json) {
    final map = <String, GrantableDiscount>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GrantableDiscount.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GrantableDiscount-objects as value to a dart map
  static Map<String, List<GrantableDiscount>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GrantableDiscount>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GrantableDiscount.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'code',
    'name',
    'calc',
    'value',
    'needs_value',
  };
}
