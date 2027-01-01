//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class StaffMember {
  /// Returns a new [StaffMember] instance.
  StaffMember({
    required this.profileId,
    required this.personId,
    required this.displayName,
    required this.kind,
    required this.status,
    required this.email,
    this.roles = const [],
    required this.since,
    required this.self,
  });

  String profileId;

  String personId;

  LocalizedText displayName;

  String kind;

  String status;

  String? email;

  List<StaffRole> roles;

  DateTime since;

  bool self;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StaffMember &&
          other.profileId == profileId &&
          other.personId == personId &&
          other.displayName == displayName &&
          other.kind == kind &&
          other.status == status &&
          other.email == email &&
          _deepEquality.equals(other.roles, roles) &&
          other.since == since &&
          other.self == self;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (profileId.hashCode) +
      (personId.hashCode) +
      (displayName.hashCode) +
      (kind.hashCode) +
      (status.hashCode) +
      (email == null ? 0 : email!.hashCode) +
      (roles.hashCode) +
      (since.hashCode) +
      (self.hashCode);

  @override
  String toString() =>
      'StaffMember[profileId=$profileId, personId=$personId, displayName=$displayName, kind=$kind, status=$status, email=$email, roles=$roles, since=$since, self=$self]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'profile_id'] = this.profileId;
    json[r'person_id'] = this.personId;
    json[r'display_name'] = this.displayName;
    json[r'kind'] = this.kind;
    json[r'status'] = this.status;
    if (this.email != null) {
      json[r'email'] = this.email;
    } else {
      json[r'email'] = null;
    }
    json[r'roles'] = this.roles;
    json[r'since'] = _dateFormatter.format(this.since);
    json[r'self'] = this.self;
    return json;
  }

  /// Returns a new [StaffMember] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static StaffMember? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'profile_id'),
            'Required key "StaffMember[profile_id]" is missing from JSON.');
        assert(json[r'profile_id'] != null,
            'Required key "StaffMember[profile_id]" has a null value in JSON.');
        assert(json.containsKey(r'person_id'),
            'Required key "StaffMember[person_id]" is missing from JSON.');
        assert(json[r'person_id'] != null,
            'Required key "StaffMember[person_id]" has a null value in JSON.');
        assert(json.containsKey(r'display_name'),
            'Required key "StaffMember[display_name]" is missing from JSON.');
        assert(json[r'display_name'] != null,
            'Required key "StaffMember[display_name]" has a null value in JSON.');
        assert(json.containsKey(r'kind'),
            'Required key "StaffMember[kind]" is missing from JSON.');
        assert(json[r'kind'] != null,
            'Required key "StaffMember[kind]" has a null value in JSON.');
        assert(json.containsKey(r'status'),
            'Required key "StaffMember[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "StaffMember[status]" has a null value in JSON.');
        assert(json.containsKey(r'email'),
            'Required key "StaffMember[email]" is missing from JSON.');
        assert(json.containsKey(r'roles'),
            'Required key "StaffMember[roles]" is missing from JSON.');
        assert(json[r'roles'] != null,
            'Required key "StaffMember[roles]" has a null value in JSON.');
        assert(json.containsKey(r'since'),
            'Required key "StaffMember[since]" is missing from JSON.');
        assert(json[r'since'] != null,
            'Required key "StaffMember[since]" has a null value in JSON.');
        assert(json.containsKey(r'self'),
            'Required key "StaffMember[self]" is missing from JSON.');
        assert(json[r'self'] != null,
            'Required key "StaffMember[self]" has a null value in JSON.');
        return true;
      }());

      return StaffMember(
        profileId: mapValueOfType<String>(json, r'profile_id')!,
        personId: mapValueOfType<String>(json, r'person_id')!,
        displayName: LocalizedText.fromJson(json[r'display_name'])!,
        kind: mapValueOfType<String>(json, r'kind')!,
        status: mapValueOfType<String>(json, r'status')!,
        email: mapValueOfType<String>(json, r'email'),
        roles: StaffRole.listFromJson(json[r'roles']),
        since: mapDateTime(json, r'since', r'')!,
        self: mapValueOfType<bool>(json, r'self')!,
      );
    }
    return null;
  }

  static List<StaffMember> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <StaffMember>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = StaffMember.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, StaffMember> mapFromJson(dynamic json) {
    final map = <String, StaffMember>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = StaffMember.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of StaffMember-objects as value to a dart map
  static Map<String, List<StaffMember>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<StaffMember>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = StaffMember.listFromJson(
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
    'display_name',
    'kind',
    'status',
    'email',
    'roles',
    'since',
    'self',
  };
}
