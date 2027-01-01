//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PasswordLoginResponse {
  /// Returns a new [PasswordLoginResponse] instance.
  PasswordLoginResponse({
    required this.mfaToken,
    required this.mfa,
    this.phoneHint,
  });

  String mfaToken;

  String mfa;

  String? phoneHint;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PasswordLoginResponse &&
          other.mfaToken == mfaToken &&
          other.mfa == mfa &&
          other.phoneHint == phoneHint;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (mfaToken.hashCode) +
      (mfa.hashCode) +
      (phoneHint == null ? 0 : phoneHint!.hashCode);

  @override
  String toString() =>
      'PasswordLoginResponse[mfaToken=$mfaToken, mfa=$mfa, phoneHint=$phoneHint]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'mfa_token'] = this.mfaToken;
    json[r'mfa'] = this.mfa;
    if (this.phoneHint != null) {
      json[r'phone_hint'] = this.phoneHint;
    } else {
      json[r'phone_hint'] = null;
    }
    return json;
  }

  /// Returns a new [PasswordLoginResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PasswordLoginResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'mfa_token'),
            'Required key "PasswordLoginResponse[mfa_token]" is missing from JSON.');
        assert(json[r'mfa_token'] != null,
            'Required key "PasswordLoginResponse[mfa_token]" has a null value in JSON.');
        assert(json.containsKey(r'mfa'),
            'Required key "PasswordLoginResponse[mfa]" is missing from JSON.');
        assert(json[r'mfa'] != null,
            'Required key "PasswordLoginResponse[mfa]" has a null value in JSON.');
        return true;
      }());

      return PasswordLoginResponse(
        mfaToken: mapValueOfType<String>(json, r'mfa_token')!,
        mfa: mapValueOfType<String>(json, r'mfa')!,
        phoneHint: mapValueOfType<String>(json, r'phone_hint'),
      );
    }
    return null;
  }

  static List<PasswordLoginResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PasswordLoginResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PasswordLoginResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PasswordLoginResponse> mapFromJson(dynamic json) {
    final map = <String, PasswordLoginResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PasswordLoginResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PasswordLoginResponse-objects as value to a dart map
  static Map<String, List<PasswordLoginResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PasswordLoginResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PasswordLoginResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'mfa_token',
    'mfa',
  };
}
