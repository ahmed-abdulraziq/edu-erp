//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PasswordLoginRequest {
  /// Returns a new [PasswordLoginRequest] instance.
  PasswordLoginRequest({
    required this.login,
    required this.password,
    required this.deviceToken,
  });

  String? login;

  String? password;

  String? deviceToken;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PasswordLoginRequest &&
          other.login == login &&
          other.password == password &&
          other.deviceToken == deviceToken;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (login == null ? 0 : login!.hashCode) +
      (password == null ? 0 : password!.hashCode) +
      (deviceToken == null ? 0 : deviceToken!.hashCode);

  @override
  String toString() =>
      'PasswordLoginRequest[login=$login, password=$password, deviceToken=$deviceToken]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.login != null) {
      json[r'login'] = this.login;
    } else {
      json[r'login'] = null;
    }
    if (this.password != null) {
      json[r'password'] = this.password;
    } else {
      json[r'password'] = null;
    }
    if (this.deviceToken != null) {
      json[r'device_token'] = this.deviceToken;
    } else {
      json[r'device_token'] = null;
    }
    return json;
  }

  /// Returns a new [PasswordLoginRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PasswordLoginRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'login'),
            'Required key "PasswordLoginRequest[login]" is missing from JSON.');
        assert(json.containsKey(r'password'),
            'Required key "PasswordLoginRequest[password]" is missing from JSON.');
        assert(json.containsKey(r'device_token'),
            'Required key "PasswordLoginRequest[device_token]" is missing from JSON.');
        return true;
      }());

      return PasswordLoginRequest(
        login: mapValueOfType<String>(json, r'login'),
        password: mapValueOfType<String>(json, r'password'),
        deviceToken: mapValueOfType<String>(json, r'device_token'),
      );
    }
    return null;
  }

  static List<PasswordLoginRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PasswordLoginRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PasswordLoginRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PasswordLoginRequest> mapFromJson(dynamic json) {
    final map = <String, PasswordLoginRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PasswordLoginRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PasswordLoginRequest-objects as value to a dart map
  static Map<String, List<PasswordLoginRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PasswordLoginRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PasswordLoginRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'login',
    'password',
    'device_token',
  };
}
