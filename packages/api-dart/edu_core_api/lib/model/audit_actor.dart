//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AuditActor {
  /// Returns a new [AuditActor] instance.
  AuditActor({
    required this.kind,
    required this.name,
    required this.organization,
    required this.profileId,
  });

  String kind;

  LocalizedText? name;

  LocalizedText? organization;

  String? profileId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AuditActor &&
          other.kind == kind &&
          other.name == name &&
          other.organization == organization &&
          other.profileId == profileId;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (kind.hashCode) +
      (name == null ? 0 : name!.hashCode) +
      (organization == null ? 0 : organization!.hashCode) +
      (profileId == null ? 0 : profileId!.hashCode);

  @override
  String toString() =>
      'AuditActor[kind=$kind, name=$name, organization=$organization, profileId=$profileId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'kind'] = this.kind;
    if (this.name != null) {
      json[r'name'] = this.name;
    } else {
      json[r'name'] = null;
    }
    if (this.organization != null) {
      json[r'organization'] = this.organization;
    } else {
      json[r'organization'] = null;
    }
    if (this.profileId != null) {
      json[r'profile_id'] = this.profileId;
    } else {
      json[r'profile_id'] = null;
    }
    return json;
  }

  /// Returns a new [AuditActor] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AuditActor? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'kind'),
            'Required key "AuditActor[kind]" is missing from JSON.');
        assert(json[r'kind'] != null,
            'Required key "AuditActor[kind]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "AuditActor[name]" is missing from JSON.');
        assert(json.containsKey(r'organization'),
            'Required key "AuditActor[organization]" is missing from JSON.');
        assert(json.containsKey(r'profile_id'),
            'Required key "AuditActor[profile_id]" is missing from JSON.');
        return true;
      }());

      return AuditActor(
        kind: mapValueOfType<String>(json, r'kind')!,
        name: LocalizedText.fromJson(json[r'name']),
        organization: LocalizedText.fromJson(json[r'organization']),
        profileId: mapValueOfType<String>(json, r'profile_id'),
      );
    }
    return null;
  }

  static List<AuditActor> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AuditActor>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AuditActor.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AuditActor> mapFromJson(dynamic json) {
    final map = <String, AuditActor>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AuditActor.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AuditActor-objects as value to a dart map
  static Map<String, List<AuditActor>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AuditActor>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AuditActor.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'kind',
    'name',
    'organization',
    'profile_id',
  };
}
