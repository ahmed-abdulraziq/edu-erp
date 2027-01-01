//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GuardianListItem {
  /// Returns a new [GuardianListItem] instance.
  GuardianListItem({
    required this.profileId,
    required this.personId,
    required this.name,
    this.children = const [],
  });

  String profileId;

  String personId;

  LocalizedText name;

  List<GuardianChild> children;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GuardianListItem &&
          other.profileId == profileId &&
          other.personId == personId &&
          other.name == name &&
          _deepEquality.equals(other.children, children);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (profileId.hashCode) +
      (personId.hashCode) +
      (name.hashCode) +
      (children.hashCode);

  @override
  String toString() =>
      'GuardianListItem[profileId=$profileId, personId=$personId, name=$name, children=$children]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'profile_id'] = this.profileId;
    json[r'person_id'] = this.personId;
    json[r'name'] = this.name;
    json[r'children'] = this.children;
    return json;
  }

  /// Returns a new [GuardianListItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GuardianListItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'profile_id'),
            'Required key "GuardianListItem[profile_id]" is missing from JSON.');
        assert(json[r'profile_id'] != null,
            'Required key "GuardianListItem[profile_id]" has a null value in JSON.');
        assert(json.containsKey(r'person_id'),
            'Required key "GuardianListItem[person_id]" is missing from JSON.');
        assert(json[r'person_id'] != null,
            'Required key "GuardianListItem[person_id]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "GuardianListItem[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "GuardianListItem[name]" has a null value in JSON.');
        assert(json.containsKey(r'children'),
            'Required key "GuardianListItem[children]" is missing from JSON.');
        assert(json[r'children'] != null,
            'Required key "GuardianListItem[children]" has a null value in JSON.');
        return true;
      }());

      return GuardianListItem(
        profileId: mapValueOfType<String>(json, r'profile_id')!,
        personId: mapValueOfType<String>(json, r'person_id')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        children: GuardianChild.listFromJson(json[r'children']),
      );
    }
    return null;
  }

  static List<GuardianListItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GuardianListItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GuardianListItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GuardianListItem> mapFromJson(dynamic json) {
    final map = <String, GuardianListItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GuardianListItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GuardianListItem-objects as value to a dart map
  static Map<String, List<GuardianListItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GuardianListItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GuardianListItem.listFromJson(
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
    'person_id',
    'name',
    'children',
  };
}
