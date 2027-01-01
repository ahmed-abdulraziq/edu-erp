//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CampusCreated {
  /// Returns a new [CampusCreated] instance.
  CampusCreated({
    required this.id,
    required this.code,
  });

  String id;

  String code;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CampusCreated && other.id == id && other.code == code;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) + (code.hashCode);

  @override
  String toString() => 'CampusCreated[id=$id, code=$code]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'code'] = this.code;
    return json;
  }

  /// Returns a new [CampusCreated] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CampusCreated? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "CampusCreated[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "CampusCreated[id]" has a null value in JSON.');
        assert(json.containsKey(r'code'),
            'Required key "CampusCreated[code]" is missing from JSON.');
        assert(json[r'code'] != null,
            'Required key "CampusCreated[code]" has a null value in JSON.');
        return true;
      }());

      return CampusCreated(
        id: mapValueOfType<String>(json, r'id')!,
        code: mapValueOfType<String>(json, r'code')!,
      );
    }
    return null;
  }

  static List<CampusCreated> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CampusCreated>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CampusCreated.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CampusCreated> mapFromJson(dynamic json) {
    final map = <String, CampusCreated>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CampusCreated.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CampusCreated-objects as value to a dart map
  static Map<String, List<CampusCreated>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CampusCreated>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CampusCreated.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'code',
  };
}
