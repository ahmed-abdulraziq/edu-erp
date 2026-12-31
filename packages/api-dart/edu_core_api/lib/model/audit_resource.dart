//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AuditResource {
  /// Returns a new [AuditResource] instance.
  AuditResource({
    required this.type,
    required this.name,
    required this.id,
    required this.label,
  });

  String type;

  LocalizedText name;

  String? id;

  LocalizedText? label;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AuditResource &&
          other.type == type &&
          other.name == name &&
          other.id == id &&
          other.label == label;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (type.hashCode) +
      (name.hashCode) +
      (id == null ? 0 : id!.hashCode) +
      (label == null ? 0 : label!.hashCode);

  @override
  String toString() =>
      'AuditResource[type=$type, name=$name, id=$id, label=$label]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'type'] = this.type;
    json[r'name'] = this.name;
    if (this.id != null) {
      json[r'id'] = this.id;
    } else {
      json[r'id'] = null;
    }
    if (this.label != null) {
      json[r'label'] = this.label;
    } else {
      json[r'label'] = null;
    }
    return json;
  }

  /// Returns a new [AuditResource] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AuditResource? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'type'),
            'Required key "AuditResource[type]" is missing from JSON.');
        assert(json[r'type'] != null,
            'Required key "AuditResource[type]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "AuditResource[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "AuditResource[name]" has a null value in JSON.');
        assert(json.containsKey(r'id'),
            'Required key "AuditResource[id]" is missing from JSON.');
        assert(json.containsKey(r'label'),
            'Required key "AuditResource[label]" is missing from JSON.');
        return true;
      }());

      return AuditResource(
        type: mapValueOfType<String>(json, r'type')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        id: mapValueOfType<String>(json, r'id'),
        label: LocalizedText.fromJson(json[r'label']),
      );
    }
    return null;
  }

  static List<AuditResource> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AuditResource>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AuditResource.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AuditResource> mapFromJson(dynamic json) {
    final map = <String, AuditResource>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AuditResource.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AuditResource-objects as value to a dart map
  static Map<String, List<AuditResource>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AuditResource>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AuditResource.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'type',
    'name',
    'id',
    'label',
  };
}
