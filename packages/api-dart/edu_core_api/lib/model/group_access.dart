//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GroupAccess {
  /// Returns a new [GroupAccess] instance.
  GroupAccess({
    required this.at,
    required this.employee,
    required this.group,
    required this.area,
    required this.resourceId,
    required this.outcome,
  });

  DateTime at;

  LocalizedText? employee;

  LocalizedText group;

  String area;

  String? resourceId;

  String outcome;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GroupAccess &&
          other.at == at &&
          other.employee == employee &&
          other.group == group &&
          other.area == area &&
          other.resourceId == resourceId &&
          other.outcome == outcome;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (at.hashCode) +
      (employee == null ? 0 : employee!.hashCode) +
      (group.hashCode) +
      (area.hashCode) +
      (resourceId == null ? 0 : resourceId!.hashCode) +
      (outcome.hashCode);

  @override
  String toString() =>
      'GroupAccess[at=$at, employee=$employee, group=$group, area=$area, resourceId=$resourceId, outcome=$outcome]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'at'] = this.at.toUtc().toIso8601String();
    if (this.employee != null) {
      json[r'employee'] = this.employee;
    } else {
      json[r'employee'] = null;
    }
    json[r'group'] = this.group;
    json[r'area'] = this.area;
    if (this.resourceId != null) {
      json[r'resource_id'] = this.resourceId;
    } else {
      json[r'resource_id'] = null;
    }
    json[r'outcome'] = this.outcome;
    return json;
  }

  /// Returns a new [GroupAccess] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GroupAccess? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'at'),
            'Required key "GroupAccess[at]" is missing from JSON.');
        assert(json[r'at'] != null,
            'Required key "GroupAccess[at]" has a null value in JSON.');
        assert(json.containsKey(r'employee'),
            'Required key "GroupAccess[employee]" is missing from JSON.');
        assert(json.containsKey(r'group'),
            'Required key "GroupAccess[group]" is missing from JSON.');
        assert(json[r'group'] != null,
            'Required key "GroupAccess[group]" has a null value in JSON.');
        assert(json.containsKey(r'area'),
            'Required key "GroupAccess[area]" is missing from JSON.');
        assert(json[r'area'] != null,
            'Required key "GroupAccess[area]" has a null value in JSON.');
        assert(json.containsKey(r'resource_id'),
            'Required key "GroupAccess[resource_id]" is missing from JSON.');
        assert(json.containsKey(r'outcome'),
            'Required key "GroupAccess[outcome]" is missing from JSON.');
        assert(json[r'outcome'] != null,
            'Required key "GroupAccess[outcome]" has a null value in JSON.');
        return true;
      }());

      return GroupAccess(
        at: mapDateTime(json, r'at', r'')!,
        employee: LocalizedText.fromJson(json[r'employee']),
        group: LocalizedText.fromJson(json[r'group'])!,
        area: mapValueOfType<String>(json, r'area')!,
        resourceId: mapValueOfType<String>(json, r'resource_id'),
        outcome: mapValueOfType<String>(json, r'outcome')!,
      );
    }
    return null;
  }

  static List<GroupAccess> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GroupAccess>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GroupAccess.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GroupAccess> mapFromJson(dynamic json) {
    final map = <String, GroupAccess>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GroupAccess.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GroupAccess-objects as value to a dart map
  static Map<String, List<GroupAccess>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GroupAccess>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GroupAccess.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'at',
    'employee',
    'group',
    'area',
    'resource_id',
    'outcome',
  };
}
