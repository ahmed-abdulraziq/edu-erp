//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class KnownGuardian {
  /// Returns a new [KnownGuardian] instance.
  KnownGuardian({
    required this.profileId,
    this.children = const [],
  });

  String profileId;

  List<KnownChild> children;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is KnownGuardian &&
          other.profileId == profileId &&
          _deepEquality.equals(other.children, children);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (profileId.hashCode) + (children.hashCode);

  @override
  String toString() =>
      'KnownGuardian[profileId=$profileId, children=$children]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'profile_id'] = this.profileId;
    json[r'children'] = this.children;
    return json;
  }

  /// Returns a new [KnownGuardian] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static KnownGuardian? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'profile_id'),
            'Required key "KnownGuardian[profile_id]" is missing from JSON.');
        assert(json[r'profile_id'] != null,
            'Required key "KnownGuardian[profile_id]" has a null value in JSON.');
        assert(json.containsKey(r'children'),
            'Required key "KnownGuardian[children]" is missing from JSON.');
        assert(json[r'children'] != null,
            'Required key "KnownGuardian[children]" has a null value in JSON.');
        return true;
      }());

      return KnownGuardian(
        profileId: mapValueOfType<String>(json, r'profile_id')!,
        children: KnownChild.listFromJson(json[r'children']),
      );
    }
    return null;
  }

  static List<KnownGuardian> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <KnownGuardian>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = KnownGuardian.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, KnownGuardian> mapFromJson(dynamic json) {
    final map = <String, KnownGuardian>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = KnownGuardian.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of KnownGuardian-objects as value to a dart map
  static Map<String, List<KnownGuardian>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<KnownGuardian>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = KnownGuardian.listFromJson(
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
    'children',
  };
}
