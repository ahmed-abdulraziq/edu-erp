//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SchoolGroupState {
  /// Returns a new [SchoolGroupState] instance.
  SchoolGroupState({
    required this.group,
  });

  SchoolGroup? group;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SchoolGroupState && other.group == group;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (group == null ? 0 : group!.hashCode);

  @override
  String toString() => 'SchoolGroupState[group=$group]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.group != null) {
      json[r'group'] = this.group;
    } else {
      json[r'group'] = null;
    }
    return json;
  }

  /// Returns a new [SchoolGroupState] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SchoolGroupState? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'group'),
            'Required key "SchoolGroupState[group]" is missing from JSON.');
        return true;
      }());

      return SchoolGroupState(
        group: SchoolGroup.fromJson(json[r'group']),
      );
    }
    return null;
  }

  static List<SchoolGroupState> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SchoolGroupState>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SchoolGroupState.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SchoolGroupState> mapFromJson(dynamic json) {
    final map = <String, SchoolGroupState>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SchoolGroupState.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SchoolGroupState-objects as value to a dart map
  static Map<String, List<SchoolGroupState>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SchoolGroupState>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SchoolGroupState.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'group',
  };
}
