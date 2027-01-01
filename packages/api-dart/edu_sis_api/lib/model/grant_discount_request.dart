//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GrantDiscountRequest {
  /// Returns a new [GrantDiscountRequest] instance.
  GrantDiscountRequest({
    required this.typeCode,
    required this.value,
  });

  String? typeCode;

  double? value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GrantDiscountRequest &&
          other.typeCode == typeCode &&
          other.value == value;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (typeCode == null ? 0 : typeCode!.hashCode) +
      (value == null ? 0 : value!.hashCode);

  @override
  String toString() => 'GrantDiscountRequest[typeCode=$typeCode, value=$value]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.typeCode != null) {
      json[r'type_code'] = this.typeCode;
    } else {
      json[r'type_code'] = null;
    }
    if (this.value != null) {
      json[r'value'] = this.value;
    } else {
      json[r'value'] = null;
    }
    return json;
  }

  /// Returns a new [GrantDiscountRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GrantDiscountRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'type_code'),
            'Required key "GrantDiscountRequest[type_code]" is missing from JSON.');
        assert(json.containsKey(r'value'),
            'Required key "GrantDiscountRequest[value]" is missing from JSON.');
        return true;
      }());

      return GrantDiscountRequest(
        typeCode: mapValueOfType<String>(json, r'type_code'),
        value: mapValueOfType<double>(json, r'value'),
      );
    }
    return null;
  }

  static List<GrantDiscountRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GrantDiscountRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GrantDiscountRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GrantDiscountRequest> mapFromJson(dynamic json) {
    final map = <String, GrantDiscountRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GrantDiscountRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GrantDiscountRequest-objects as value to a dart map
  static Map<String, List<GrantDiscountRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GrantDiscountRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GrantDiscountRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'type_code',
    'value',
  };
}
