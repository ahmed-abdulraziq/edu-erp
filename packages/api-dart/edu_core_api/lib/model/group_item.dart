//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GroupItem {
  /// Returns a new [GroupItem] instance.
  GroupItem({
    required this.tenantId,
    required this.shortCode,
    required this.name,
    required this.status,
    required this.createdAt,
    this.admins = const [],
    this.schools = const [],
  });

  String tenantId;

  String shortCode;

  LocalizedText name;

  String status;

  DateTime createdAt;

  List<GroupAdmin> admins;

  List<GroupSchoolItem> schools;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GroupItem &&
          other.tenantId == tenantId &&
          other.shortCode == shortCode &&
          other.name == name &&
          other.status == status &&
          other.createdAt == createdAt &&
          _deepEquality.equals(other.admins, admins) &&
          _deepEquality.equals(other.schools, schools);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (tenantId.hashCode) +
      (shortCode.hashCode) +
      (name.hashCode) +
      (status.hashCode) +
      (createdAt.hashCode) +
      (admins.hashCode) +
      (schools.hashCode);

  @override
  String toString() =>
      'GroupItem[tenantId=$tenantId, shortCode=$shortCode, name=$name, status=$status, createdAt=$createdAt, admins=$admins, schools=$schools]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'tenant_id'] = this.tenantId;
    json[r'short_code'] = this.shortCode;
    json[r'name'] = this.name;
    json[r'status'] = this.status;
    json[r'created_at'] = this.createdAt.toUtc().toIso8601String();
    json[r'admins'] = this.admins;
    json[r'schools'] = this.schools;
    return json;
  }

  /// Returns a new [GroupItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GroupItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'tenant_id'),
            'Required key "GroupItem[tenant_id]" is missing from JSON.');
        assert(json[r'tenant_id'] != null,
            'Required key "GroupItem[tenant_id]" has a null value in JSON.');
        assert(json.containsKey(r'short_code'),
            'Required key "GroupItem[short_code]" is missing from JSON.');
        assert(json[r'short_code'] != null,
            'Required key "GroupItem[short_code]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "GroupItem[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "GroupItem[name]" has a null value in JSON.');
        assert(json.containsKey(r'status'),
            'Required key "GroupItem[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "GroupItem[status]" has a null value in JSON.');
        assert(json.containsKey(r'created_at'),
            'Required key "GroupItem[created_at]" is missing from JSON.');
        assert(json[r'created_at'] != null,
            'Required key "GroupItem[created_at]" has a null value in JSON.');
        assert(json.containsKey(r'admins'),
            'Required key "GroupItem[admins]" is missing from JSON.');
        assert(json[r'admins'] != null,
            'Required key "GroupItem[admins]" has a null value in JSON.');
        assert(json.containsKey(r'schools'),
            'Required key "GroupItem[schools]" is missing from JSON.');
        assert(json[r'schools'] != null,
            'Required key "GroupItem[schools]" has a null value in JSON.');
        return true;
      }());

      return GroupItem(
        tenantId: mapValueOfType<String>(json, r'tenant_id')!,
        shortCode: mapValueOfType<String>(json, r'short_code')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        status: mapValueOfType<String>(json, r'status')!,
        createdAt: mapDateTime(json, r'created_at', r'')!,
        admins: GroupAdmin.listFromJson(json[r'admins']),
        schools: GroupSchoolItem.listFromJson(json[r'schools']),
      );
    }
    return null;
  }

  static List<GroupItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GroupItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GroupItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GroupItem> mapFromJson(dynamic json) {
    final map = <String, GroupItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GroupItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GroupItem-objects as value to a dart map
  static Map<String, List<GroupItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GroupItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GroupItem.listFromJson(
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
    'short_code',
    'name',
    'status',
    'created_at',
    'admins',
    'schools',
  };
}
