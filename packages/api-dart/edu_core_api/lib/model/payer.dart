//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class Payer {
  /// Returns a new [Payer] instance.
  Payer({
    required this.tenantId,
    required this.name,
  });

  String tenantId;

  LocalizedText name;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Payer && other.tenantId == tenantId && other.name == name;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (tenantId.hashCode) + (name.hashCode);

  @override
  String toString() => 'Payer[tenantId=$tenantId, name=$name]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'tenant_id'] = this.tenantId;
    json[r'name'] = this.name;
    return json;
  }

  /// Returns a new [Payer] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static Payer? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'tenant_id'),
            'Required key "Payer[tenant_id]" is missing from JSON.');
        assert(json[r'tenant_id'] != null,
            'Required key "Payer[tenant_id]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "Payer[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "Payer[name]" has a null value in JSON.');
        return true;
      }());

      return Payer(
        tenantId: mapValueOfType<String>(json, r'tenant_id')!,
        name: LocalizedText.fromJson(json[r'name'])!,
      );
    }
    return null;
  }

  static List<Payer> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <Payer>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = Payer.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, Payer> mapFromJson(dynamic json) {
    final map = <String, Payer>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = Payer.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of Payer-objects as value to a dart map
  static Map<String, List<Payer>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<Payer>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = Payer.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'tenant_id',
    'name',
  };
}
