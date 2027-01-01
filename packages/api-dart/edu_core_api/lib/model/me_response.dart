//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MeResponse {
  /// Returns a new [MeResponse] instance.
  MeResponse({
    required this.personId,
    required this.displayName,
    required this.locale,
    required this.isOperator,
    required this.profile,
    this.permissions = const [],
    this.campusPermissions = const [],
    this.campuses = const [],
    this.features = const [],
    required this.subscriptionState,
  });

  String personId;

  LocalizedText displayName;

  String locale;

  bool isOperator;

  MeProfile? profile;

  List<String> permissions;

  List<String> campusPermissions;

  List<MeCampus> campuses;

  List<String> features;

  String? subscriptionState;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MeResponse &&
          other.personId == personId &&
          other.displayName == displayName &&
          other.locale == locale &&
          other.isOperator == isOperator &&
          other.profile == profile &&
          _deepEquality.equals(other.permissions, permissions) &&
          _deepEquality.equals(other.campusPermissions, campusPermissions) &&
          _deepEquality.equals(other.campuses, campuses) &&
          _deepEquality.equals(other.features, features) &&
          other.subscriptionState == subscriptionState;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (personId.hashCode) +
      (displayName.hashCode) +
      (locale.hashCode) +
      (isOperator.hashCode) +
      (profile == null ? 0 : profile!.hashCode) +
      (permissions.hashCode) +
      (campusPermissions.hashCode) +
      (campuses.hashCode) +
      (features.hashCode) +
      (subscriptionState == null ? 0 : subscriptionState!.hashCode);

  @override
  String toString() =>
      'MeResponse[personId=$personId, displayName=$displayName, locale=$locale, isOperator=$isOperator, profile=$profile, permissions=$permissions, campusPermissions=$campusPermissions, campuses=$campuses, features=$features, subscriptionState=$subscriptionState]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'person_id'] = this.personId;
    json[r'display_name'] = this.displayName;
    json[r'locale'] = this.locale;
    json[r'is_operator'] = this.isOperator;
    if (this.profile != null) {
      json[r'profile'] = this.profile;
    } else {
      json[r'profile'] = null;
    }
    json[r'permissions'] = this.permissions;
    json[r'campus_permissions'] = this.campusPermissions;
    json[r'campuses'] = this.campuses;
    json[r'features'] = this.features;
    if (this.subscriptionState != null) {
      json[r'subscription_state'] = this.subscriptionState;
    } else {
      json[r'subscription_state'] = null;
    }
    return json;
  }

  /// Returns a new [MeResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MeResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'person_id'),
            'Required key "MeResponse[person_id]" is missing from JSON.');
        assert(json[r'person_id'] != null,
            'Required key "MeResponse[person_id]" has a null value in JSON.');
        assert(json.containsKey(r'display_name'),
            'Required key "MeResponse[display_name]" is missing from JSON.');
        assert(json[r'display_name'] != null,
            'Required key "MeResponse[display_name]" has a null value in JSON.');
        assert(json.containsKey(r'locale'),
            'Required key "MeResponse[locale]" is missing from JSON.');
        assert(json[r'locale'] != null,
            'Required key "MeResponse[locale]" has a null value in JSON.');
        assert(json.containsKey(r'is_operator'),
            'Required key "MeResponse[is_operator]" is missing from JSON.');
        assert(json[r'is_operator'] != null,
            'Required key "MeResponse[is_operator]" has a null value in JSON.');
        assert(json.containsKey(r'profile'),
            'Required key "MeResponse[profile]" is missing from JSON.');
        assert(json.containsKey(r'permissions'),
            'Required key "MeResponse[permissions]" is missing from JSON.');
        assert(json[r'permissions'] != null,
            'Required key "MeResponse[permissions]" has a null value in JSON.');
        assert(json.containsKey(r'campus_permissions'),
            'Required key "MeResponse[campus_permissions]" is missing from JSON.');
        assert(json[r'campus_permissions'] != null,
            'Required key "MeResponse[campus_permissions]" has a null value in JSON.');
        assert(json.containsKey(r'campuses'),
            'Required key "MeResponse[campuses]" is missing from JSON.');
        assert(json[r'campuses'] != null,
            'Required key "MeResponse[campuses]" has a null value in JSON.');
        assert(json.containsKey(r'features'),
            'Required key "MeResponse[features]" is missing from JSON.');
        assert(json[r'features'] != null,
            'Required key "MeResponse[features]" has a null value in JSON.');
        assert(json.containsKey(r'subscription_state'),
            'Required key "MeResponse[subscription_state]" is missing from JSON.');
        return true;
      }());

      return MeResponse(
        personId: mapValueOfType<String>(json, r'person_id')!,
        displayName: LocalizedText.fromJson(json[r'display_name'])!,
        locale: mapValueOfType<String>(json, r'locale')!,
        isOperator: mapValueOfType<bool>(json, r'is_operator')!,
        profile: MeProfile.fromJson(json[r'profile']),
        permissions: json[r'permissions'] is Iterable
            ? (json[r'permissions'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        campusPermissions: json[r'campus_permissions'] is Iterable
            ? (json[r'campus_permissions'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        campuses: MeCampus.listFromJson(json[r'campuses']),
        features: json[r'features'] is Iterable
            ? (json[r'features'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        subscriptionState: mapValueOfType<String>(json, r'subscription_state'),
      );
    }
    return null;
  }

  static List<MeResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <MeResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MeResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MeResponse> mapFromJson(dynamic json) {
    final map = <String, MeResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MeResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MeResponse-objects as value to a dart map
  static Map<String, List<MeResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<MeResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MeResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'person_id',
    'display_name',
    'locale',
    'is_operator',
    'profile',
    'permissions',
    'campus_permissions',
    'campuses',
    'features',
    'subscription_state',
  };
}
