//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CampusRequest {
  /// Returns a new [CampusRequest] instance.
  CampusRequest({
    required this.code,
    required this.name,
  });

  String code;

  LocalizedText name;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CampusRequest && other.code == code && other.name == name;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (code.hashCode) + (name.hashCode);

  @override
  String toString() => 'CampusRequest[code=$code, name=$name]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'code'] = this.code;
    json[r'name'] = this.name;
    return json;
  }

  /// Returns a new [CampusRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CampusRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'code'),
            'Required key "CampusRequest[code]" is missing from JSON.');
        assert(json[r'code'] != null,
            'Required key "CampusRequest[code]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "CampusRequest[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "CampusRequest[name]" has a null value in JSON.');
        return true;
      }());

      return CampusRequest(
        code: mapValueOfType<String>(json, r'code')!,
        name: LocalizedText.fromJson(json[r'name'])!,
      );
    }
    return null;
  }

  static List<CampusRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CampusRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CampusRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CampusRequest> mapFromJson(dynamic json) {
    final map = <String, CampusRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CampusRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CampusRequest-objects as value to a dart map
  static Map<String, List<CampusRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CampusRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CampusRequest.listFromJson(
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
  };
}
