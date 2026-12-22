//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MfaTokenRequest {
  /// Returns a new [MfaTokenRequest] instance.
  MfaTokenRequest({
    required this.mfaToken,
  });

  String? mfaToken;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MfaTokenRequest && other.mfaToken == mfaToken;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (mfaToken == null ? 0 : mfaToken!.hashCode);

  @override
  String toString() => 'MfaTokenRequest[mfaToken=$mfaToken]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.mfaToken != null) {
      json[r'mfa_token'] = this.mfaToken;
    } else {
      json[r'mfa_token'] = null;
    }
    return json;
  }

  /// Returns a new [MfaTokenRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MfaTokenRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'mfa_token'),
            'Required key "MfaTokenRequest[mfa_token]" is missing from JSON.');
        return true;
      }());

      return MfaTokenRequest(
        mfaToken: mapValueOfType<String>(json, r'mfa_token'),
      );
    }
    return null;
  }

  static List<MfaTokenRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <MfaTokenRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MfaTokenRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MfaTokenRequest> mapFromJson(dynamic json) {
    final map = <String, MfaTokenRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MfaTokenRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MfaTokenRequest-objects as value to a dart map
  static Map<String, List<MfaTokenRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<MfaTokenRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MfaTokenRequest.listFromJson(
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
  };
}
