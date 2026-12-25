//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CompleteSignupRequest {
  /// Returns a new [CompleteSignupRequest] instance.
  CompleteSignupRequest({
    required this.token,
    required this.password,
    required this.commercialRegistration,
  });

  String? token;

  String? password;

  String? commercialRegistration;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CompleteSignupRequest &&
          other.token == token &&
          other.password == password &&
          other.commercialRegistration == commercialRegistration;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (token == null ? 0 : token!.hashCode) +
      (password == null ? 0 : password!.hashCode) +
      (commercialRegistration == null ? 0 : commercialRegistration!.hashCode);

  @override
  String toString() =>
      'CompleteSignupRequest[token=$token, password=$password, commercialRegistration=$commercialRegistration]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.token != null) {
      json[r'token'] = this.token;
    } else {
      json[r'token'] = null;
    }
    if (this.password != null) {
      json[r'password'] = this.password;
    } else {
      json[r'password'] = null;
    }
    if (this.commercialRegistration != null) {
      json[r'commercial_registration'] = this.commercialRegistration;
    } else {
      json[r'commercial_registration'] = null;
    }
    return json;
  }

  /// Returns a new [CompleteSignupRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CompleteSignupRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'token'),
            'Required key "CompleteSignupRequest[token]" is missing from JSON.');
        assert(json.containsKey(r'password'),
            'Required key "CompleteSignupRequest[password]" is missing from JSON.');
        assert(json.containsKey(r'commercial_registration'),
            'Required key "CompleteSignupRequest[commercial_registration]" is missing from JSON.');
        return true;
      }());

      return CompleteSignupRequest(
        token: mapValueOfType<String>(json, r'token'),
        password: mapValueOfType<String>(json, r'password'),
        commercialRegistration:
            mapValueOfType<String>(json, r'commercial_registration'),
      );
    }
    return null;
  }

  static List<CompleteSignupRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CompleteSignupRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CompleteSignupRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CompleteSignupRequest> mapFromJson(dynamic json) {
    final map = <String, CompleteSignupRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CompleteSignupRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CompleteSignupRequest-objects as value to a dart map
  static Map<String, List<CompleteSignupRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CompleteSignupRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CompleteSignupRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'token',
    'password',
    'commercial_registration',
  };
}
