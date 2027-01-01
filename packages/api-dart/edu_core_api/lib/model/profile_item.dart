//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ProfileItem {
  /// Returns a new [ProfileItem] instance.
  ProfileItem({
    required this.profileId,
    required this.tenantId,
    required this.kind,
    required this.status,
    required this.schoolName,
  });

  String profileId;

  String tenantId;

  String kind;

  String status;

  LocalizedText schoolName;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProfileItem &&
          other.profileId == profileId &&
          other.tenantId == tenantId &&
          other.kind == kind &&
          other.status == status &&
          other.schoolName == schoolName;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (profileId.hashCode) +
      (tenantId.hashCode) +
      (kind.hashCode) +
      (status.hashCode) +
      (schoolName.hashCode);

  @override
  String toString() =>
      'ProfileItem[profileId=$profileId, tenantId=$tenantId, kind=$kind, status=$status, schoolName=$schoolName]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'profile_id'] = this.profileId;
    json[r'tenant_id'] = this.tenantId;
    json[r'kind'] = this.kind;
    json[r'status'] = this.status;
    json[r'school_name'] = this.schoolName;
    return json;
  }

  /// Returns a new [ProfileItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ProfileItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'profile_id'),
            'Required key "ProfileItem[profile_id]" is missing from JSON.');
        assert(json[r'profile_id'] != null,
            'Required key "ProfileItem[profile_id]" has a null value in JSON.');
        assert(json.containsKey(r'tenant_id'),
            'Required key "ProfileItem[tenant_id]" is missing from JSON.');
        assert(json[r'tenant_id'] != null,
            'Required key "ProfileItem[tenant_id]" has a null value in JSON.');
        assert(json.containsKey(r'kind'),
            'Required key "ProfileItem[kind]" is missing from JSON.');
        assert(json[r'kind'] != null,
            'Required key "ProfileItem[kind]" has a null value in JSON.');
        assert(json.containsKey(r'status'),
            'Required key "ProfileItem[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "ProfileItem[status]" has a null value in JSON.');
        assert(json.containsKey(r'school_name'),
            'Required key "ProfileItem[school_name]" is missing from JSON.');
        assert(json[r'school_name'] != null,
            'Required key "ProfileItem[school_name]" has a null value in JSON.');
        return true;
      }());

      return ProfileItem(
        profileId: mapValueOfType<String>(json, r'profile_id')!,
        tenantId: mapValueOfType<String>(json, r'tenant_id')!,
        kind: mapValueOfType<String>(json, r'kind')!,
        status: mapValueOfType<String>(json, r'status')!,
        schoolName: LocalizedText.fromJson(json[r'school_name'])!,
      );
    }
    return null;
  }

  static List<ProfileItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ProfileItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ProfileItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ProfileItem> mapFromJson(dynamic json) {
    final map = <String, ProfileItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ProfileItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ProfileItem-objects as value to a dart map
  static Map<String, List<ProfileItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ProfileItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ProfileItem.listFromJson(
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
    'tenant_id',
    'kind',
    'status',
    'school_name',
  };
}
