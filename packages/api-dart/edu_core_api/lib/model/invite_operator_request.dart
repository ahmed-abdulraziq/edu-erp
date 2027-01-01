//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class InviteOperatorRequest {
  /// Returns a new [InviteOperatorRequest] instance.
  InviteOperatorRequest({
    required this.email,
    required this.name,
    required this.locale,
  });

  String? email;

  LocalizedText? name;

  String? locale;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InviteOperatorRequest &&
          other.email == email &&
          other.name == name &&
          other.locale == locale;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (email == null ? 0 : email!.hashCode) +
      (name == null ? 0 : name!.hashCode) +
      (locale == null ? 0 : locale!.hashCode);

  @override
  String toString() =>
      'InviteOperatorRequest[email=$email, name=$name, locale=$locale]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.email != null) {
      json[r'email'] = this.email;
    } else {
      json[r'email'] = null;
    }
    if (this.name != null) {
      json[r'name'] = this.name;
    } else {
      json[r'name'] = null;
    }
    if (this.locale != null) {
      json[r'locale'] = this.locale;
    } else {
      json[r'locale'] = null;
    }
    return json;
  }

  /// Returns a new [InviteOperatorRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static InviteOperatorRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'email'),
            'Required key "InviteOperatorRequest[email]" is missing from JSON.');
        assert(json.containsKey(r'name'),
            'Required key "InviteOperatorRequest[name]" is missing from JSON.');
        assert(json.containsKey(r'locale'),
            'Required key "InviteOperatorRequest[locale]" is missing from JSON.');
        return true;
      }());

      return InviteOperatorRequest(
        email: mapValueOfType<String>(json, r'email'),
        name: LocalizedText.fromJson(json[r'name']),
        locale: mapValueOfType<String>(json, r'locale'),
      );
    }
    return null;
  }

  static List<InviteOperatorRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <InviteOperatorRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = InviteOperatorRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, InviteOperatorRequest> mapFromJson(dynamic json) {
    final map = <String, InviteOperatorRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = InviteOperatorRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of InviteOperatorRequest-objects as value to a dart map
  static Map<String, List<InviteOperatorRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<InviteOperatorRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = InviteOperatorRequest.listFromJson(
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
    'name',
    'locale',
  };
}
