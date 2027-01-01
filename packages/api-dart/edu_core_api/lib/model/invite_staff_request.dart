//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class InviteStaffRequest {
  /// Returns a new [InviteStaffRequest] instance.
  InviteStaffRequest({
    required this.email,
    required this.displayName,
    required this.role,
    required this.campusId,
    required this.kind,
    required this.locale,
    this.phone,
  });

  String? email;

  LocalizedText? displayName;

  String? role;

  String? campusId;

  String? kind;

  String? locale;

  String? phone;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InviteStaffRequest &&
          other.email == email &&
          other.displayName == displayName &&
          other.role == role &&
          other.campusId == campusId &&
          other.kind == kind &&
          other.locale == locale &&
          other.phone == phone;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (email == null ? 0 : email!.hashCode) +
      (displayName == null ? 0 : displayName!.hashCode) +
      (role == null ? 0 : role!.hashCode) +
      (campusId == null ? 0 : campusId!.hashCode) +
      (kind == null ? 0 : kind!.hashCode) +
      (locale == null ? 0 : locale!.hashCode) +
      (phone == null ? 0 : phone!.hashCode);

  @override
  String toString() =>
      'InviteStaffRequest[email=$email, displayName=$displayName, role=$role, campusId=$campusId, kind=$kind, locale=$locale, phone=$phone]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.email != null) {
      json[r'email'] = this.email;
    } else {
      json[r'email'] = null;
    }
    if (this.displayName != null) {
      json[r'display_name'] = this.displayName;
    } else {
      json[r'display_name'] = null;
    }
    if (this.role != null) {
      json[r'role'] = this.role;
    } else {
      json[r'role'] = null;
    }
    if (this.campusId != null) {
      json[r'campus_id'] = this.campusId;
    } else {
      json[r'campus_id'] = null;
    }
    if (this.kind != null) {
      json[r'kind'] = this.kind;
    } else {
      json[r'kind'] = null;
    }
    if (this.locale != null) {
      json[r'locale'] = this.locale;
    } else {
      json[r'locale'] = null;
    }
    if (this.phone != null) {
      json[r'phone'] = this.phone;
    } else {
      json[r'phone'] = null;
    }
    return json;
  }

  /// Returns a new [InviteStaffRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static InviteStaffRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'email'),
            'Required key "InviteStaffRequest[email]" is missing from JSON.');
        assert(json.containsKey(r'display_name'),
            'Required key "InviteStaffRequest[display_name]" is missing from JSON.');
        assert(json.containsKey(r'role'),
            'Required key "InviteStaffRequest[role]" is missing from JSON.');
        assert(json.containsKey(r'campus_id'),
            'Required key "InviteStaffRequest[campus_id]" is missing from JSON.');
        assert(json.containsKey(r'kind'),
            'Required key "InviteStaffRequest[kind]" is missing from JSON.');
        assert(json.containsKey(r'locale'),
            'Required key "InviteStaffRequest[locale]" is missing from JSON.');
        return true;
      }());

      return InviteStaffRequest(
        email: mapValueOfType<String>(json, r'email'),
        displayName: LocalizedText.fromJson(json[r'display_name']),
        role: mapValueOfType<String>(json, r'role'),
        campusId: mapValueOfType<String>(json, r'campus_id'),
        kind: mapValueOfType<String>(json, r'kind'),
        locale: mapValueOfType<String>(json, r'locale'),
        phone: mapValueOfType<String>(json, r'phone'),
      );
    }
    return null;
  }

  static List<InviteStaffRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <InviteStaffRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = InviteStaffRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, InviteStaffRequest> mapFromJson(dynamic json) {
    final map = <String, InviteStaffRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = InviteStaffRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of InviteStaffRequest-objects as value to a dart map
  static Map<String, List<InviteStaffRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<InviteStaffRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = InviteStaffRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'email',
    'display_name',
    'role',
    'campus_id',
    'kind',
    'locale',
  };
}
