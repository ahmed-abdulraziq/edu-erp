//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PersonRef {
  /// Returns a new [PersonRef] instance.
  PersonRef({
    required this.profileId,
    required this.name,
  });

  String profileId;

  LocalizedText name;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PersonRef && other.profileId == profileId && other.name == name;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (profileId.hashCode) + (name.hashCode);

  @override
  String toString() => 'PersonRef[profileId=$profileId, name=$name]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'profile_id'] = this.profileId;
    json[r'name'] = this.name;
    return json;
  }

  /// Returns a new [PersonRef] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PersonRef? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'profile_id'),
            'Required key "PersonRef[profile_id]" is missing from JSON.');
        assert(json[r'profile_id'] != null,
            'Required key "PersonRef[profile_id]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "PersonRef[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "PersonRef[name]" has a null value in JSON.');
        return true;
      }());

      return PersonRef(
        profileId: mapValueOfType<String>(json, r'profile_id')!,
        name: LocalizedText.fromJson(json[r'name'])!,
      );
    }
    return null;
  }

  static List<PersonRef> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PersonRef>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PersonRef.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PersonRef> mapFromJson(dynamic json) {
    final map = <String, PersonRef>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PersonRef.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PersonRef-objects as value to a dart map
  static Map<String, List<PersonRef>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PersonRef>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PersonRef.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'profile_id',
    'name',
  };
}
