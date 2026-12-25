//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SignupStarted {
  /// Returns a new [SignupStarted] instance.
  SignupStarted({
    required this.token,
    required this.state,
  });

  String token;

  SignupState state;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SignupStarted && other.token == token && other.state == state;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (token.hashCode) + (state.hashCode);

  @override
  String toString() => 'SignupStarted[token=$token, state=$state]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'token'] = this.token;
    json[r'state'] = this.state;
    return json;
  }

  /// Returns a new [SignupStarted] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SignupStarted? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'token'),
            'Required key "SignupStarted[token]" is missing from JSON.');
        assert(json[r'token'] != null,
            'Required key "SignupStarted[token]" has a null value in JSON.');
        assert(json.containsKey(r'state'),
            'Required key "SignupStarted[state]" is missing from JSON.');
        assert(json[r'state'] != null,
            'Required key "SignupStarted[state]" has a null value in JSON.');
        return true;
      }());

      return SignupStarted(
        token: mapValueOfType<String>(json, r'token')!,
        state: SignupState.fromJson(json[r'state'])!,
      );
    }
    return null;
  }

  static List<SignupStarted> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SignupStarted>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SignupStarted.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SignupStarted> mapFromJson(dynamic json) {
    final map = <String, SignupStarted>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SignupStarted.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SignupStarted-objects as value to a dart map
  static Map<String, List<SignupStarted>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SignupStarted>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SignupStarted.listFromJson(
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
    'state',
  };
}
