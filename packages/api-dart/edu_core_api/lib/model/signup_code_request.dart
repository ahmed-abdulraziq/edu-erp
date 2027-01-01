//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SignupCodeRequest {
  /// Returns a new [SignupCodeRequest] instance.
  SignupCodeRequest({
    required this.token,
    required this.code,
  });

  String? token;

  String? code;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SignupCodeRequest && other.token == token && other.code == code;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (token == null ? 0 : token!.hashCode) +
      (code == null ? 0 : code!.hashCode);

  @override
  String toString() => 'SignupCodeRequest[token=$token, code=$code]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.token != null) {
      json[r'token'] = this.token;
    } else {
      json[r'token'] = null;
    }
    if (this.code != null) {
      json[r'code'] = this.code;
    } else {
      json[r'code'] = null;
    }
    return json;
  }

  /// Returns a new [SignupCodeRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SignupCodeRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'token'),
            'Required key "SignupCodeRequest[token]" is missing from JSON.');
        assert(json.containsKey(r'code'),
            'Required key "SignupCodeRequest[code]" is missing from JSON.');
        return true;
      }());

      return SignupCodeRequest(
        token: mapValueOfType<String>(json, r'token'),
        code: mapValueOfType<String>(json, r'code'),
      );
    }
    return null;
  }

  static List<SignupCodeRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SignupCodeRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SignupCodeRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SignupCodeRequest> mapFromJson(dynamic json) {
    final map = <String, SignupCodeRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SignupCodeRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SignupCodeRequest-objects as value to a dart map
  static Map<String, List<SignupCodeRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SignupCodeRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SignupCodeRequest.listFromJson(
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
    'code',
  };
}
